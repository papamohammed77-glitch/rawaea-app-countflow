# Assignment insert and direct-RLS guard — live Staging SQL
Project: `hfzznsiprnwkpayskzhu`.

## public.count_assign_member_to_session(p_session_id uuid, p_member_id uuid)
Live Staging definition. Line numbers are relative to `pg_get_functiondef` output.

```sql
-- 1: CREATE OR REPLACE FUNCTION public.count_assign_member_to_session(p_session_id uuid, p_member_id uuid)
-- 2:  RETURNS jsonb
-- 3:  LANGUAGE plpgsql
-- 4:  SECURITY DEFINER
-- 5:  SET search_path TO ''
-- 6: AS $function$
-- 7: DECLARE
-- 8:   v_project_id uuid; v_session_status text; v_member_status text; v_member_user_id uuid;
-- 9:   v_existing_id uuid; v_existing_status text;
-- 10: BEGIN
-- 11:   IF (SELECT auth.uid()) IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED'; END IF;
-- 12:   SELECT s.project_id,s.status INTO v_project_id,v_session_status
-- 13:   FROM public.count_sessions s WHERE s.id=p_session_id FOR UPDATE;
-- 14:   IF v_project_id IS NULL THEN RAISE EXCEPTION 'SESSION_NOT_FOUND'; END IF;
-- 15:   IF v_session_status NOT IN ('planned','active','paused','review') THEN RAISE EXCEPTION 'SESSION_NOT_ASSIGNABLE'; END IF;
-- 16:   IF NOT counting_private.has_project_permission(v_project_id,'team.manage')
-- 17:      OR NOT counting_private.has_project_permission(v_project_id,'operation.manage') THEN
-- 18:     RAISE EXCEPTION 'TEAM_AND_OPERATION_MANAGE_PERMISSION_REQUIRED';
-- 19:   END IF;
-- 20:   SELECT m.status,m.user_id INTO v_member_status,v_member_user_id
-- 21:   FROM public.count_members m
-- 22:   WHERE m.id=p_member_id AND m.project_id=v_project_id FOR UPDATE;
-- 23:   IF v_member_status IS DISTINCT FROM 'active' OR v_member_user_id IS NULL
-- 24:      OR NOT counting_private.is_countflow_account_active(v_member_user_id)
-- 25:      OR counting_private.is_platform_owner_actor(v_member_user_id)
-- 26:      OR NOT EXISTS (
-- 27:        SELECT 1 FROM public.count_members m
-- 28:        JOIN public.count_roles r ON r.id=m.role_id AND r.is_active AND r.scope='project' AND r.role_key='counter'
-- 29:        JOIN public.count_role_permissions rp ON rp.role_id=r.id AND rp.permission_code='count.entry.create'
-- 30:        JOIN public.count_role_permissions counter_app ON counter_app.role_id=r.id AND counter_app.permission_code='app.counter.access'
-- 31:        WHERE m.id=p_member_id AND m.project_id=v_project_id AND m.status='active'
-- 32:      ) THEN RAISE EXCEPTION 'SESSION_MEMBER_NOT_COUNT_CAPABLE'; END IF;
-- 33: 
-- 34:   PERFORM 1 FROM auth.users u WHERE u.id=v_member_user_id FOR UPDATE;
-- 35:   IF EXISTS (
-- 36:     SELECT 1 FROM public.count_assignments a
-- 37:     JOIN public.count_sessions s ON s.id=a.session_id
-- 38:     JOIN public.count_members m ON m.id=a.member_id
-- 39:     WHERE m.user_id=v_member_user_id AND s.id<>p_session_id
-- 40:       AND s.status IN ('planned','active','paused','review')
-- 41:       AND a.status IN ('assigned','active')
-- 42:   ) OR EXISTS (
-- 43:     SELECT 1 FROM public.count_sessions s
-- 44:     JOIN public.count_members sm ON sm.id=s.supervisor_member_id
-- 45:     WHERE sm.user_id=v_member_user_id AND s.id<>p_session_id
-- 46:       AND s.status IN ('planned','active','paused','review')
-- 47:   ) OR EXISTS (
-- 48:       SELECT 1 FROM public.count_recount_tasks rt
-- 49:       JOIN public.count_sessions recount_session ON recount_session.id=rt.session_id
-- 50:       JOIN public.count_members recount_member ON recount_member.id=rt.assigned_member_id
-- 51:       WHERE recount_member.user_id=v_member_user_id AND rt.session_id<>p_session_id
-- 52:         AND recount_session.status IN ('planned','active','paused','review')
-- 53:         AND rt.status IN ('assigned','in_progress','escalated')
-- 54:     ) THEN RAISE EXCEPTION 'SESSION_MEMBER_ALREADY_ASSIGNED_TO_ANOTHER_OPERATION'; END IF;
-- [omitted range]
-- 66:   SELECT a.id,a.status INTO v_existing_id,v_existing_status
-- 67:   FROM public.count_assignments a
-- 68:   WHERE a.session_id=p_session_id AND a.member_id=p_member_id AND a.location_id IS NULL FOR UPDATE;
-- 69:   IF v_existing_id IS NOT NULL THEN
-- 70:     IF v_existing_status IN ('assigned','active') THEN
-- 71:       RETURN jsonb_build_object('assignment_id',v_existing_id,'status',v_existing_status,'already_assigned',true);
-- 72:     END IF;
-- 73:     IF v_existing_status='done' THEN RAISE EXCEPTION 'SESSION_MEMBER_ASSIGNMENT_ALREADY_COMPLETED'; END IF;
-- 74:     IF EXISTS (SELECT 1 FROM public.count_session_team_members stm
-- 75:       WHERE stm.assignment_id=v_existing_id AND stm.assignment_origin='team_created') THEN
-- 76:       RAISE EXCEPTION 'TEAM_OWNED_ASSIGNMENT_MUST_BE_REASSIGNED_THROUGH_TEAM';
-- 77:     END IF;
-- 78:     UPDATE public.count_assignments SET status='assigned' WHERE id=v_existing_id;
-- 79:     UPDATE public.count_session_team_members SET status='assigned',removed_at=NULL
-- 80:     WHERE assignment_id=v_existing_id AND status IN ('paused','removed');
-- 81:     RETURN jsonb_build_object('assignment_id',v_existing_id,'status','assigned','reactivated',true,'operation_member_status','assigned');
-- 82:   END IF;
-- 83:   INSERT INTO public.count_assignments(session_id,member_id,location_id,status)
-- 84:   VALUES(p_session_id,p_member_id,NULL,'assigned') RETURNING id INTO v_existing_id;
-- 85:   RETURN jsonb_build_object('assignment_id',v_existing_id,'status','assigned','already_assigned',false);
```

## counting_private.can_write_counter_assignment(p_project_id uuid, p_session_id uuid, p_member_id uuid)
Live Staging definition. Line numbers are relative to `pg_get_functiondef` output.

```sql
-- 1: CREATE OR REPLACE FUNCTION counting_private.can_write_counter_assignment(p_project_id uuid, p_session_id uuid, p_member_id uuid)
-- 2:  RETURNS boolean
-- 3:  LANGUAGE sql
-- 4:  STABLE SECURITY DEFINER
-- 5:  SET search_path TO ''
-- 6: AS $function$
-- 7:   SELECT
-- 8:     counting_private.is_platform_owner()
-- 9:     OR (
-- 10:       NOT counting_private.has_project_permission(p_project_id,'app.supervisor.access')
-- 11:       AND counting_private.is_supervisor(p_project_id)
-- 12:     )
-- 13:     OR (
-- 14:       counting_private.has_project_permission(p_project_id,'app.supervisor.access')
-- 15:       AND counting_private.is_assigned_session_supervisor(p_session_id)
-- 16:       AND EXISTS (
-- 17:         SELECT 1
-- 18:         FROM public.count_members target_member
-- 19:         JOIN public.count_roles target_role ON target_role.id=target_member.role_id
-- 20:         JOIN public.count_role_permissions target_permission ON target_permission.role_id=target_role.id
-- 21:         WHERE target_member.id=p_member_id
-- 22:           AND target_member.project_id=p_project_id
-- 23:           AND target_member.status='active'
-- 24:           AND counting_private.is_countflow_account_active(target_member.user_id)
-- 25:           AND target_role.role_key='counter'
-- 26:           AND target_permission.permission_code='count.entry.create'
-- 27:           AND EXISTS (SELECT 1 FROM public.count_role_permissions counter_app WHERE counter_app.role_id=target_role.id AND counter_app.permission_code='app.counter.access')
-- 28:       )
-- 29:     );
-- 30: $function$
-- 31: 
```

## counting_private.guard_count_assignment_no_overlap()
Live Staging definition. Line numbers are relative to `pg_get_functiondef` output.

```sql
-- 1: CREATE OR REPLACE FUNCTION counting_private.guard_count_assignment_no_overlap()
-- 2:  RETURNS trigger
-- 3:  LANGUAGE plpgsql
-- 4:  SECURITY DEFINER
-- 5:  SET search_path TO ''
-- 6: AS $function$
-- 7: DECLARE
-- 8:   v_project_id uuid;
-- 9: BEGIN
-- 10:   IF NEW.status NOT IN ('assigned','active') THEN
-- 11:     RETURN NEW;
-- 12:   END IF;
-- 13: 
-- 14:   SELECT s.project_id
-- 15:     INTO v_project_id
-- 16:   FROM public.count_sessions s
-- 17:   WHERE s.id=NEW.session_id;
-- 18: 
-- 19:   IF v_project_id IS NULL THEN
-- 20:     RAISE EXCEPTION 'COUNT_ASSIGNMENT_SESSION_NOT_FOUND';
-- 21:   END IF;
-- 22: 
-- 23:   -- Serialize all scope changes for one member within one operation.
-- 24:   PERFORM pg_catalog.pg_advisory_xact_lock(
-- 25:     pg_catalog.hashtextextended(NEW.session_id::text||':'||NEW.member_id::text,0)
-- 26:   );
-- 27: 
-- 28:   IF EXISTS(
-- 29:     SELECT 1
-- 30:     FROM public.count_assignments existing
-- 31:     WHERE existing.session_id=NEW.session_id
-- 32:       AND existing.member_id=NEW.member_id
-- 33:       AND existing.id IS DISTINCT FROM NEW.id
-- 34:       AND existing.status IN ('assigned','active','paused','done')
-- 35:       AND (
-- 36:         NEW.location_id IS NULL
-- 37:         OR existing.location_id IS NULL
-- 38:         OR counting_private.is_location_descendant_or_self(
-- 39:           NEW.location_id,existing.location_id,v_project_id
-- 40:         )
-- 41:         OR counting_private.is_location_descendant_or_self(
-- 42:           existing.location_id,NEW.location_id,v_project_id
-- 43:         )
-- 44:       )
-- 45:   ) THEN
-- 46:     RAISE EXCEPTION 'COUNT_ASSIGNMENT_SCOPE_OVERLAP'
-- 47:       USING ERRCODE='23514';
-- 48:   END IF;
-- 49: 
-- 50:   RETURN NEW;
-- 51: END;
-- 52: $function$
-- 53: 
```

