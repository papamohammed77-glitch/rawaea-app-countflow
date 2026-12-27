
-- LVE-849 Phase 2B: strict private Realtime routing and session-bound Storage reads.

CREATE OR REPLACE FUNCTION counting_private.can_access_countflow_topic(p_topic text)
RETURNS boolean
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_id uuid;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN
    RETURN false;
  END IF;

  IF p_topic ~ '^countflow:project:[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$' THEN
    v_id:=split_part(p_topic,':',3)::uuid;

    -- Project-wide channels are never a Supervisor channel.
    RETURN counting_private.is_platform_owner()
      OR (
        NOT counting_private.has_project_permission(v_id,'app.supervisor.access')
        AND (
          counting_private.is_supervisor(v_id)
          OR counting_private.is_auditor(v_id)
        )
      );

  ELSIF p_topic ~ '^countflow:session:[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$' THEN
    v_id:=split_part(p_topic,':',3)::uuid;

    RETURN EXISTS (
      SELECT 1
      FROM public.count_sessions s
      WHERE s.id=v_id
        AND (
          counting_private.is_platform_owner()
          OR counting_private.is_assigned_session_supervisor(s.id)
          OR (
            NOT counting_private.has_project_permission(s.project_id,'app.supervisor.access')
            AND (
              counting_private.is_supervisor(s.project_id)
              OR counting_private.is_auditor(s.project_id)
            )
          )
        )
    );

  ELSIF p_topic ~ '^countflow:member:[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$' THEN
    v_id:=split_part(p_topic,':',3)::uuid;

    RETURN EXISTS (
      SELECT 1
      FROM public.count_members m
      WHERE m.id=v_id
        AND (
          counting_private.is_platform_owner()
          OR (
            NOT counting_private.is_platform_owner_actor(m.user_id)
            AND (
              -- Every user may receive events on their own membership topic.
              (m.user_id=(SELECT auth.uid()) AND m.status IN ('active','paused'))
              OR (
                NOT counting_private.has_project_permission(m.project_id,'app.supervisor.access')
                AND (
                  counting_private.is_supervisor(m.project_id)
                  OR counting_private.is_auditor(m.project_id)
                )
              )
            )
          )
        )
    );
  END IF;

  RETURN false;
END;
$function$;

REVOKE ALL ON FUNCTION counting_private.can_access_countflow_topic(text)
  FROM PUBLIC,anon,service_role;
GRANT EXECUTE ON FUNCTION counting_private.can_access_countflow_topic(text)
  TO authenticated;

-- Broadcast session changes only to:
-- 1) the assigned Supervisor's own member topic;
-- 2) Counter members actually assigned to this session;
-- 3) the session topic (which has its own strict authorization policy).
CREATE OR REPLACE FUNCTION public.countflow_broadcast_changes()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_project_id uuid;
  v_session_id uuid;
  v_member_id uuid;
  v_actor_id uuid;
  v_old_supervisor_member_id uuid;
  v_new_supervisor_member_id uuid;
  m record;
  v_session_new public.count_sessions%ROWTYPE;
  v_session_old public.count_sessions%ROWTYPE;
  v_alert_new public.count_alerts%ROWTYPE;
  v_alert_old public.count_alerts%ROWTYPE;
  v_recount_new public.count_recount_tasks%ROWTYPE;
  v_recount_old public.count_recount_tasks%ROWTYPE;
  v_run_new public.count_reconciliation_runs%ROWTYPE;
  v_run_old public.count_reconciliation_runs%ROWTYPE;
  v_presence_new public.count_presence%ROWTYPE;
  v_presence_old public.count_presence%ROWTYPE;
BEGIN
  IF TG_TABLE_NAME='count_sessions' THEN
    IF TG_OP<>'DELETE' THEN
      v_session_new:=NEW;
      IF counting_private.is_platform_owner_actor(v_session_new.created_by) THEN
        v_session_new.created_by:=NULL;
      END IF;
      v_project_id:=NEW.project_id;
      v_session_id:=NEW.id;
      v_new_supervisor_member_id:=NEW.supervisor_member_id;
    END IF;

    IF TG_OP<>'INSERT' THEN
      v_session_old:=OLD;
      IF counting_private.is_platform_owner_actor(v_session_old.created_by) THEN
        v_session_old.created_by:=NULL;
      END IF;
      v_project_id:=coalesce(v_project_id,OLD.project_id);
      v_session_id:=coalesce(v_session_id,OLD.id);
      v_old_supervisor_member_id:=OLD.supervisor_member_id;
    END IF;

    -- Non-Supervisor Admin/Monitor channels keep the project overview stream.
    PERFORM realtime.broadcast_changes(
      'countflow:project:'||v_project_id::text,
      TG_OP,TG_OP,TG_TABLE_NAME,TG_TABLE_SCHEMA,
      v_session_new,v_session_old
    );

    PERFORM realtime.broadcast_changes(
      'countflow:session:'||v_session_id::text,
      TG_OP,TG_OP,TG_TABLE_NAME,TG_TABLE_SCHEMA,
      v_session_new,v_session_old
    );

    -- Notify the previous/new Supervisor's private membership channel so their
    -- operation list refreshes when a link is created, changed, or removed.
    FOR v_member_id IN
      SELECT DISTINCT x.member_id
      FROM unnest(ARRAY[
        v_old_supervisor_member_id,
        v_new_supervisor_member_id
      ]) AS x(member_id)
      WHERE x.member_id IS NOT NULL
    LOOP
      PERFORM realtime.broadcast_changes(
        'countflow:member:'||v_member_id::text,
        TG_OP,TG_OP,TG_TABLE_NAME,TG_TABLE_SCHEMA,
        v_session_new,v_session_old
      );
    END LOOP;

    -- Notify Counter member topics only for Count-capable memberships assigned to this session.
    FOR m IN
      SELECT DISTINCT a.member_id
      FROM public.count_assignments a
      JOIN public.count_members cm
        ON cm.id=a.member_id
       AND cm.project_id=a.project_id
      JOIN public.count_roles r ON r.id=cm.role_id
      JOIN public.count_role_permissions rp ON rp.role_id=r.id
      WHERE a.project_id=v_project_id
        AND a.session_id=v_session_id
        AND a.status IN ('assigned','active','paused','done')
        AND cm.status IN ('active','paused')
        AND r.role_key IS DISTINCT FROM 'supervisor'
        AND rp.permission_code='count.entry.create'
    LOOP
      PERFORM realtime.broadcast_changes(
        'countflow:member:'||m.member_id::text,
        TG_OP,TG_OP,TG_TABLE_NAME,TG_TABLE_SCHEMA,
        v_session_new,v_session_old
      );
    END LOOP;

  ELSIF TG_TABLE_NAME='count_members' THEN
    v_project_id:=coalesce(NEW.project_id,OLD.project_id);
    v_member_id:=coalesce(NEW.id,OLD.id);

    IF NOT counting_private.is_platform_owner_actor(coalesce(NEW.user_id,OLD.user_id)) THEN
      PERFORM realtime.broadcast_changes(
        'countflow:project:'||v_project_id::text,
        TG_OP,TG_OP,TG_TABLE_NAME,TG_TABLE_SCHEMA,NEW,OLD
      );
    END IF;

    PERFORM realtime.broadcast_changes(
      'countflow:member:'||v_member_id::text,
      TG_OP,TG_OP,TG_TABLE_NAME,TG_TABLE_SCHEMA,NEW,OLD
    );

  ELSIF TG_TABLE_NAME='count_assignments' THEN
    v_session_id:=coalesce(NEW.session_id,OLD.session_id);
    v_member_id:=coalesce(NEW.member_id,OLD.member_id);

    SELECT s.project_id INTO v_project_id
    FROM public.count_sessions s
    WHERE s.id=v_session_id;

    SELECT m.user_id INTO v_actor_id
    FROM public.count_members m WHERE m.id=v_member_id;

    IF NOT counting_private.is_platform_owner_actor(v_actor_id) THEN
      PERFORM realtime.broadcast_changes(
        'countflow:project:'||v_project_id::text,
        TG_OP,TG_OP,TG_TABLE_NAME,TG_TABLE_SCHEMA,NEW,OLD
      );
      PERFORM realtime.broadcast_changes(
        'countflow:member:'||v_member_id::text,
        TG_OP,TG_OP,TG_TABLE_NAME,TG_TABLE_SCHEMA,NEW,OLD
      );
    END IF;

    IF v_session_id IS NOT NULL THEN
      PERFORM realtime.broadcast_changes(
        'countflow:session:'||v_session_id::text,
        TG_OP,TG_OP,TG_TABLE_NAME,TG_TABLE_SCHEMA,NEW,OLD
      );
    END IF;

  ELSIF TG_TABLE_NAME='count_entry_images' THEN
    IF NOT counting_private.is_platform_owner_actor(coalesce(NEW.uploaded_by,OLD.uploaded_by)) THEN
      SELECT e.session_id INTO v_session_id
      FROM public.count_entries e
      WHERE e.id=coalesce(NEW.entry_id,OLD.entry_id);

      IF v_session_id IS NOT NULL THEN
        PERFORM realtime.broadcast_changes(
          'countflow:session:'||v_session_id::text,
          TG_OP,TG_OP,TG_TABLE_NAME,TG_TABLE_SCHEMA,NEW,OLD
        );
      END IF;
    END IF;

  ELSIF TG_TABLE_NAME='count_locations' THEN
    -- Never send a project-wide location event to Supervisor membership topics.
    -- The Supervisor polls the selected session's location scope.
    v_project_id:=coalesce(NEW.project_id,OLD.project_id);
    PERFORM realtime.broadcast_changes(
      'countflow:project:'||v_project_id::text,
      TG_OP,TG_OP,TG_TABLE_NAME,TG_TABLE_SCHEMA,NEW,OLD
    );

  ELSIF TG_TABLE_NAME='count_devices' THEN
    v_member_id:=coalesce(NEW.member_id,OLD.member_id);
    v_project_id:=coalesce(NEW.project_id,OLD.project_id);

    SELECT m.user_id INTO v_actor_id
    FROM public.count_members m WHERE m.id=v_member_id;

    IF NOT counting_private.is_platform_owner_actor(v_actor_id) THEN
      PERFORM realtime.broadcast_changes(
        'countflow:project:'||v_project_id::text,
        TG_OP,TG_OP,TG_TABLE_NAME,TG_TABLE_SCHEMA,NEW,OLD
      );
      PERFORM realtime.broadcast_changes(
        'countflow:member:'||v_member_id::text,
        TG_OP,TG_OP,TG_TABLE_NAME,TG_TABLE_SCHEMA,NEW,OLD
      );
    END IF;

    -- Device state becomes visible to a Supervisor only through each assigned
    -- session channel where this Counter is a live/done member of the roster.
    FOR m IN
      SELECT DISTINCT a.session_id
      FROM public.count_assignments a
      JOIN public.count_members cm
        ON cm.id=a.member_id AND cm.project_id=a.project_id
      JOIN public.count_roles r ON r.id=cm.role_id
      JOIN public.count_role_permissions rp ON rp.role_id=r.id
      WHERE a.project_id=v_project_id
        AND a.member_id=v_member_id
        AND a.status IN ('assigned','active','paused','done')
        AND r.role_key IS DISTINCT FROM 'supervisor'
        AND rp.permission_code='count.entry.create'
    LOOP
      PERFORM realtime.broadcast_changes(
        'countflow:session:'||m.session_id::text,
        TG_OP,TG_OP,TG_TABLE_NAME,TG_TABLE_SCHEMA,NEW,OLD
      );
    END LOOP;

  ELSIF TG_TABLE_NAME='count_import_batches' THEN
    IF NOT counting_private.is_platform_owner_actor(coalesce(NEW.imported_by,OLD.imported_by)) THEN
      v_project_id:=coalesce(NEW.project_id,OLD.project_id);
      PERFORM realtime.broadcast_changes(
        'countflow:project:'||v_project_id::text,
        TG_OP,TG_OP,TG_TABLE_NAME,TG_TABLE_SCHEMA,NEW,OLD
      );
    END IF;

  ELSE
    v_session_id:=coalesce(NEW.session_id,OLD.session_id);

    IF TG_TABLE_NAME='count_alerts' THEN
      v_alert_new:=NEW;
      v_alert_old:=OLD;
      IF counting_private.is_platform_owner_actor(v_alert_new.acknowledged_by) THEN v_alert_new.acknowledged_by:=NULL; END IF;
      IF counting_private.is_platform_owner_actor(v_alert_new.resolved_by) THEN v_alert_new.resolved_by:=NULL; END IF;
      IF counting_private.is_platform_owner_actor(v_alert_old.acknowledged_by) THEN v_alert_old.acknowledged_by:=NULL; END IF;
      IF counting_private.is_platform_owner_actor(v_alert_old.resolved_by) THEN v_alert_old.resolved_by:=NULL; END IF;

      IF v_session_id IS NOT NULL THEN
        PERFORM realtime.broadcast_changes(
          'countflow:session:'||v_session_id::text,
          TG_OP,TG_OP,TG_TABLE_NAME,TG_TABLE_SCHEMA,v_alert_new,v_alert_old
        );
      END IF;

    ELSIF TG_TABLE_NAME='count_recount_tasks' THEN
      v_recount_new:=NEW;
      v_recount_old:=OLD;
      IF counting_private.is_platform_owner_actor(v_recount_new.created_by) THEN v_recount_new.created_by:=NULL; END IF;
      IF counting_private.is_platform_owner_actor(v_recount_new.reviewed_by) THEN v_recount_new.reviewed_by:=NULL; END IF;
      IF counting_private.is_platform_owner_actor(v_recount_old.created_by) THEN v_recount_old.created_by:=NULL; END IF;
      IF counting_private.is_platform_owner_actor(v_recount_old.reviewed_by) THEN v_recount_old.reviewed_by:=NULL; END IF;

      IF v_recount_new.assigned_member_id IS NOT NULL
         AND EXISTS (
           SELECT 1 FROM public.count_members x
           WHERE x.id=v_recount_new.assigned_member_id
             AND counting_private.is_platform_owner_actor(x.user_id)
         ) THEN v_recount_new.assigned_member_id:=NULL; END IF;
      IF v_recount_old.assigned_member_id IS NOT NULL
         AND EXISTS (
           SELECT 1 FROM public.count_members x
           WHERE x.id=v_recount_old.assigned_member_id
             AND counting_private.is_platform_owner_actor(x.user_id)
         ) THEN v_recount_old.assigned_member_id:=NULL; END IF;

      IF v_session_id IS NOT NULL THEN
        PERFORM realtime.broadcast_changes(
          'countflow:session:'||v_session_id::text,
          TG_OP,TG_OP,TG_TABLE_NAME,TG_TABLE_SCHEMA,v_recount_new,v_recount_old
        );
      END IF;

      v_member_id:=coalesce(NEW.assigned_member_id,OLD.assigned_member_id);
      SELECT user_id INTO v_actor_id FROM public.count_members WHERE id=v_member_id;
      IF v_member_id IS NOT NULL AND NOT counting_private.is_platform_owner_actor(v_actor_id) THEN
        PERFORM realtime.broadcast_changes(
          'countflow:member:'||v_member_id::text,
          TG_OP,TG_OP,TG_TABLE_NAME,TG_TABLE_SCHEMA,v_recount_new,v_recount_old
        );
      END IF;

    ELSIF TG_TABLE_NAME='count_reconciliation_runs' THEN
      v_run_new:=NEW;
      v_run_old:=OLD;
      IF counting_private.is_platform_owner_actor(v_run_new.created_by) THEN v_run_new.created_by:=NULL; END IF;
      IF counting_private.is_platform_owner_actor(v_run_new.approved_by) THEN v_run_new.approved_by:=NULL; END IF;
      IF counting_private.is_platform_owner_actor(v_run_old.created_by) THEN v_run_old.created_by:=NULL; END IF;
      IF counting_private.is_platform_owner_actor(v_run_old.approved_by) THEN v_run_old.approved_by:=NULL; END IF;
      v_run_new.metadata:='{}'::jsonb;
      v_run_old.metadata:='{}'::jsonb;

      IF v_session_id IS NOT NULL THEN
        PERFORM realtime.broadcast_changes(
          'countflow:session:'||v_session_id::text,
          TG_OP,TG_OP,TG_TABLE_NAME,TG_TABLE_SCHEMA,v_run_new,v_run_old
        );
      END IF;

    ELSIF TG_TABLE_NAME='count_presence' THEN
      v_presence_new:=NEW;
      v_presence_old:=OLD;
      v_member_id:=coalesce(NEW.member_id,OLD.member_id);

      SELECT user_id INTO v_actor_id
      FROM public.count_members WHERE id=v_member_id;

      IF NOT counting_private.is_platform_owner_actor(v_actor_id)
         AND v_session_id IS NOT NULL THEN
        PERFORM realtime.broadcast_changes(
          'countflow:session:'||v_session_id::text,
          TG_OP,TG_OP,TG_TABLE_NAME,TG_TABLE_SCHEMA,v_presence_new,v_presence_old
        );
      END IF;

    ELSE
      IF v_session_id IS NOT NULL THEN
        PERFORM realtime.broadcast_changes(
          'countflow:session:'||v_session_id::text,
          TG_OP,TG_OP,TG_TABLE_NAME,TG_TABLE_SCHEMA,NEW,OLD
        );
      END IF;
    END IF;
  END IF;

  RETURN NULL;
END;
$function$;

DROP POLICY IF EXISTS count_evidence_read ON storage.objects;
CREATE POLICY count_evidence_read ON storage.objects
FOR SELECT TO authenticated
USING (
  bucket_id='counting-evidence'
  AND cardinality(storage.foldername(name))=3
  AND CASE
    WHEN (storage.foldername(name))[1] ~* '^[0-9a-f-]{36}$'
     AND (storage.foldername(name))[2] ~* '^[0-9a-f-]{36}$'
     AND (storage.foldername(name))[3] ~* '^[0-9a-f-]{36}$'
    THEN
      counting_private.is_platform_owner()
      OR EXISTS (
        SELECT 1
        FROM public.count_entry_images i
        JOIN public.count_entries e
          ON e.id=i.entry_id
         AND e.project_id=i.project_id
        WHERE i.storage_path=objects.name
          AND i.project_id=((storage.foldername(name))[1])::uuid
          AND e.session_id=((storage.foldername(name))[2])::uuid
          AND e.id=((storage.foldername(name))[3])::uuid
          AND NOT counting_private.is_platform_owner_actor(i.uploaded_by)
          AND (
            (
              counting_private.has_project_permission(i.project_id,'app.supervisor.access')
              AND counting_private.is_assigned_session_supervisor(e.session_id)
            )
            OR counting_private.is_auditor(i.project_id)
            OR EXISTS (
              SELECT 1 FROM public.count_members m
              WHERE m.id=e.member_id
                AND m.project_id=e.project_id
                AND m.user_id=(SELECT auth.uid())
                AND m.status='active'
                AND counting_private.member_can_read_location_assignment(
                  e.session_id,m.id,e.location_id
                )
            )
          )
      )
    ELSE false
  END
);

DROP POLICY IF EXISTS shelf_images_counter_read ON storage.objects;
CREATE POLICY shelf_images_counter_read ON storage.objects
FOR SELECT TO authenticated
USING (
  bucket_id='shelf-images'
  AND cardinality(storage.foldername(name))=4
  AND split_part(name,'/',5) ~ '^shelf-[0-9]{13}-[0-9a-f-]{36}\.(jpg|png|webp)$'
  AND EXISTS (
    SELECT 1
    FROM public.count_shelf_images i
    WHERE i.storage_path=objects.name
      AND (
        counting_private.is_platform_owner()
        OR counting_private.is_auditor(i.project_id)
        OR (
          counting_private.has_project_permission(i.project_id,'app.supervisor.access')
          AND counting_private.is_assigned_session_supervisor(i.session_id)
        )
        OR EXISTS (
          SELECT 1 FROM public.count_members m
          WHERE m.id=i.member_id
            AND m.project_id=i.project_id
            AND m.user_id=(SELECT auth.uid())
            AND m.status='active'
            AND counting_private.is_my_countflow_account_active()
            AND counting_private.member_can_read_location_assignment(
              i.session_id,m.id,i.location_id
            )
        )
      )
  )
);

DROP POLICY IF EXISTS count_image_upload ON storage.objects;
CREATE POLICY count_image_upload ON storage.objects
FOR INSERT TO authenticated
WITH CHECK (
  bucket_id='counting-product-images'
  AND cardinality(storage.foldername(name))=2
  AND (storage.foldername(name))[2]='products'
  AND (
    counting_private.is_platform_owner()
    OR (
      NOT counting_private.has_project_permission(
        ((storage.foldername(name))[1])::uuid,'app.supervisor.access'
      )
      AND counting_private.has_project_permission(
        ((storage.foldername(name))[1])::uuid,'app.admin.access'
      )
      AND counting_private.has_project_permission(
        ((storage.foldername(name))[1])::uuid,'catalog.attach'
      )
    )
  )
);

DROP POLICY IF EXISTS count_image_update ON storage.objects;
CREATE POLICY count_image_update ON storage.objects
FOR UPDATE TO authenticated
USING (
  bucket_id='counting-product-images'
  AND cardinality(storage.foldername(name))=2
  AND (storage.foldername(name))[2]='products'
  AND (
    counting_private.is_platform_owner()
    OR (
      NOT counting_private.has_project_permission(
        ((storage.foldername(name))[1])::uuid,'app.supervisor.access'
      )
      AND counting_private.has_project_permission(
        ((storage.foldername(name))[1])::uuid,'app.admin.access'
      )
      AND counting_private.has_project_permission(
        ((storage.foldername(name))[1])::uuid,'catalog.attach'
      )
    )
  )
)
WITH CHECK (
  bucket_id='counting-product-images'
  AND cardinality(storage.foldername(name))=2
  AND (storage.foldername(name))[2]='products'
  AND (
    counting_private.is_platform_owner()
    OR (
      NOT counting_private.has_project_permission(
        ((storage.foldername(name))[1])::uuid,'app.supervisor.access'
      )
      AND counting_private.has_project_permission(
        ((storage.foldername(name))[1])::uuid,'app.admin.access'
      )
      AND counting_private.has_project_permission(
        ((storage.foldername(name))[1])::uuid,'catalog.attach'
      )
    )
  )
);

COMMIT;
