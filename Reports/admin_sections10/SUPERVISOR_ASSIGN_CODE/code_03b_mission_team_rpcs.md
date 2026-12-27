# Public Supervisor mission-team RPC wrappers and candidates

Source: `rawaea-staging` `hfzznsiprnwkpayskzhu`, verbatim `pg_get_functiondef(oid)`.

## public.count_mission_team_candidates(p_session_id uuid)

**SECURITY:** INVOKER  
**ACL:** `{postgres=X/postgres,authenticated=X/postgres}`

```sql
CREATE OR REPLACE FUNCTION public.count_mission_team_candidates(p_session_id uuid)
 RETURNS TABLE(user_id uuid, display_name text)
 LANGUAGE sql
 STABLE
 SET search_path TO ''
AS $function$
  SELECT * FROM counting_private.count_mission_team_candidates_impl(p_session_id);
$function$

```

## public.count_mission_team_add(p_session_id uuid, p_user_id uuid)

**SECURITY:** INVOKER  
**ACL:** `{postgres=X/postgres,authenticated=X/postgres}`

```sql
CREATE OR REPLACE FUNCTION public.count_mission_team_add(p_session_id uuid, p_user_id uuid)
 RETURNS jsonb
 LANGUAGE sql
 SET search_path TO ''
AS $function$
  SELECT counting_private.count_mission_team_add_impl(p_session_id,p_user_id);
$function$

```

## public.count_mission_team_remove(p_session_id uuid, p_member_id uuid)

**SECURITY:** INVOKER  
**ACL:** `{postgres=X/postgres,authenticated=X/postgres}`

```sql
CREATE OR REPLACE FUNCTION public.count_mission_team_remove(p_session_id uuid, p_member_id uuid)
 RETURNS jsonb
 LANGUAGE sql
 SET search_path TO ''
AS $function$
  SELECT counting_private.count_mission_team_remove_impl(p_session_id,p_member_id);
$function$

```

## counting_private.count_mission_team_candidates_impl(p_session_id uuid)

**SECURITY:** DEFINER  
**ACL:** `{postgres=X/postgres,authenticated=X/postgres}`

```sql
CREATE OR REPLACE FUNCTION counting_private.count_mission_team_candidates_impl(p_session_id uuid)
 RETURNS TABLE(user_id uuid, display_name text)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_project_id uuid;
  v_session_status text;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN
    RAISE EXCEPTION 'AUTHENTICATION_REQUIRED';
  END IF;

  SELECT s.project_id,s.status
    INTO v_project_id,v_session_status
  FROM public.count_sessions s
  WHERE s.id=p_session_id;

  IF v_project_id IS NULL THEN
    RAISE EXCEPTION 'SESSION_NOT_FOUND';
  END IF;
  IF NOT counting_private.is_assigned_session_supervisor(p_session_id) THEN
    RAISE EXCEPTION 'SUPERVISOR_MISSION_ASSIGNMENT_REQUIRED';
  END IF;
  IF v_session_status NOT IN ('planned','active','paused','review') THEN
    RAISE EXCEPTION 'SESSION_NOT_ASSIGNABLE';
  END IF;

  RETURN QUERY
  SELECT ua.user_id,ua.display_name
  FROM public.count_user_accounts ua
  JOIN public.count_roles r
    ON r.id=ua.default_role_id
   AND r.role_key='counter'
   AND r.scope='project'
   AND r.client_id IS NULL
   AND r.is_system IS TRUE
   AND r.is_active IS TRUE
  JOIN public.count_role_permissions rp
    ON rp.role_id=r.id
   AND rp.permission_code='count.entry.create'
  LEFT JOIN public.count_members target_member
    ON target_member.user_id=ua.user_id
   AND target_member.project_id=v_project_id
  WHERE ua.status='active'
    AND counting_private.is_countflow_account_active(ua.user_id)
    AND NOT counting_private.is_platform_owner_actor(ua.user_id)
    AND (
      target_member.id IS NULL
      OR (
        target_member.status='active'
        AND target_member.role_id=r.id
      )
    )
    AND NOT EXISTS (
      SELECT 1
      FROM public.count_assignments a
      JOIN public.count_members assigned_member
        ON assigned_member.id=a.member_id
       AND assigned_member.project_id=a.project_id
      WHERE a.session_id=p_session_id
        AND a.project_id=v_project_id
        AND assigned_member.user_id=ua.user_id
    )
  ORDER BY ua.display_name,ua.user_id;
END;
$function$

```

