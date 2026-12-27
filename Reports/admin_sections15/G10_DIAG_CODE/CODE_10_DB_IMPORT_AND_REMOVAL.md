# Import checksum creation and legacy team removal — live Staging SQL
Project: `hfzznsiprnwkpayskzhu`.

## counting_private.count_create_import_batch_impl(p_project_id uuid, p_session_id uuid, p_source_name text, p_source_format text, p_source_checksum text)
Live Staging definition. Line numbers are relative to `pg_get_functiondef` output.

```sql
-- 1: CREATE OR REPLACE FUNCTION counting_private.count_create_import_batch_impl(p_project_id uuid, p_session_id uuid, p_source_name text, p_source_format text DEFAULT 'csv'::text, p_source_checksum text DEFAULT NULL::text)
-- 2:  RETURNS uuid
-- 3:  LANGUAGE plpgsql
-- 4:  SECURITY DEFINER
-- 5:  SET search_path TO ''
-- 6: AS $function$
-- 7: DECLARE v_id uuid;
-- 8: BEGIN
-- 9:  IF NOT counting_private.is_platform_owner() THEN
-- 10:   RAISE EXCEPTION 'SUPERVISOR_REQUIRED';
-- 11:  END IF;
-- 12:  IF nullif(btrim(p_source_name),'') IS NULL OR p_source_format NOT IN ('csv','xlsx','json') THEN
-- 13:   RAISE EXCEPTION 'INVALID_IMPORT_METADATA';
-- 14:  END IF;
-- 15:  IF p_session_id IS NOT NULL AND NOT EXISTS(
-- 16:   SELECT 1 FROM public.count_sessions s
-- 17:   WHERE s.id=p_session_id AND s.project_id=p_project_id
-- 18:     AND s.status IN ('planned','active','paused','review')
-- 19:  ) THEN
-- 20:   RAISE EXCEPTION 'INVALID_IMPORT_SESSION';
-- 21:  END IF;
-- 22:  INSERT INTO public.count_import_batches(
-- 23:   project_id,imported_by,source_name,row_count,accepted_count,rejected_count,
-- 24:   status,error_report,session_id,source_format,source_checksum
-- 25:  ) VALUES(
-- 26:   p_project_id,(SELECT auth.uid()),btrim(p_source_name),0,0,0,
-- 27:   'uploading','{}'::jsonb,p_session_id,p_source_format,p_source_checksum
-- 28:  ) RETURNING id INTO v_id;
-- 29:  INSERT INTO public.count_audit_log(project_id,actor_id,action,entity_type,entity_id,details)
-- 30:  VALUES(p_project_id,(SELECT auth.uid()),'import.created','import_batch',v_id,
-- 31:   jsonb_build_object('source_name',p_source_name,'source_format',p_source_format,'session_id',p_session_id));
-- 32:  RETURN v_id;
-- 33: END;
-- 34: $function$
-- 35: 
```

## counting_private.count_mission_team_remove_impl(p_session_id uuid, p_member_id uuid)
Live Staging definition. Line numbers are relative to `pg_get_functiondef` output.

```sql
-- 33:   SELECT r.role_key
-- 34:     INTO v_member_role
-- 35:   FROM public.count_members m
-- 36:   JOIN public.count_roles r ON r.id=m.role_id
-- 37:   WHERE m.id=p_member_id
-- 38:     AND m.project_id=v_project_id
-- 39:   FOR UPDATE OF m;
-- 40: 
-- 41:   IF v_member_role IS DISTINCT FROM 'counter' THEN
-- 42:     RAISE EXCEPTION 'MISSION_MEMBER_NOT_A_COUNTER';
-- 43:   END IF;
-- 44: 
-- 45:   UPDATE public.count_session_team_members stm
-- 46:   SET status='removed',removed_at=now()
-- 47:   FROM public.count_assignments a
-- 48:   WHERE a.id=stm.assignment_id
-- 49:     AND a.session_id=p_session_id
-- 50:     AND a.project_id=v_project_id
-- 51:     AND a.member_id=p_member_id
-- 52:     AND stm.status IN ('assigned','active','paused');
-- 53: 
-- 54:   DELETE FROM public.count_assignments a
-- 55:   WHERE a.session_id=p_session_id
-- 56:     AND a.project_id=v_project_id
-- 57:     AND a.member_id=p_member_id;
-- 58:   GET DIAGNOSTICS v_removed_count=ROW_COUNT;
-- 59: 
-- 60:   IF v_removed_count=0 THEN
-- 61:     RAISE EXCEPTION 'MISSION_MEMBER_ASSIGNMENT_NOT_FOUND';
-- 62:   END IF;
-- 63: 
-- 64:   RETURN jsonb_build_object(
-- 65:     'session_id',p_session_id,
-- 66:     'project_id',v_project_id,
-- 67:     'member_id',p_member_id,
-- 68:     'removed_assignments',v_removed_count,
-- 69:     'member_project_membership_preserved',true,
-- 70:     'count_entries_preserved',true,
-- 71:     'audit_log_written_by_existing_triggers',true
-- 72:   );
-- 73: END;
```

## public.count_remove_member_from_session(p_session_id uuid, p_member_id uuid)
Live Staging definition. Line numbers are relative to `pg_get_functiondef` output.

```sql
-- 25:   SELECT a.id,a.status INTO v_assignment_id,v_assignment_status
-- 26:   FROM public.count_assignments a
-- 27:   WHERE a.session_id=p_session_id AND a.member_id=p_member_id AND a.location_id IS NULL
-- 28:   FOR UPDATE;
-- 29:   IF v_assignment_id IS NULL THEN RAISE EXCEPTION 'SESSION_MEMBER_ASSIGNMENT_NOT_FOUND'; END IF;
-- 30:   IF v_assignment_status='done' THEN RAISE EXCEPTION 'COMPLETED_ASSIGNMENT_CANNOT_BE_REMOVED'; END IF;
-- 31:   IF EXISTS (
-- 32:     SELECT 1 FROM public.count_session_team_members stm
-- 33:     JOIN public.count_session_teams st ON st.id=stm.session_team_id
-- 34:     WHERE st.session_id=p_session_id AND st.project_id=v_project_id
-- 35:       AND st.status='active' AND stm.assignment_id=v_assignment_id
-- 36:       AND stm.status IN ('assigned','active','paused')
-- 37:   ) THEN
-- 38:     RAISE EXCEPTION 'MEMBER_ASSIGNED_VIA_TEAM_USE_TEAM_UNASSIGN';
-- 39:   END IF;
-- 40: 
-- 41:   UPDATE public.count_assignments SET status='paused' WHERE id=v_assignment_id;
-- 42:   RETURN jsonb_build_object(
-- 43:     'assignment_id',v_assignment_id,
-- 44:     'status','paused',
-- 45:     'assignment_preserved',true,
-- 46:     'count_history_preserved',true
-- 47:   );
```

