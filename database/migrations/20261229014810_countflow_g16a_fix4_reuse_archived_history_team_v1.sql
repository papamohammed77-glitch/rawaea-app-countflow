-- G16-A-FIX-4 follow-up: reuse one synthetic archived history container per project.
-- Function-only migration; no tables/columns/constraints/indexes/RLS policies changed.
CREATE OR REPLACE FUNCTION counting_private.ensure_session_member_removal_snapshot(p_session_id uuid, p_member_id uuid, p_assignment_id uuid)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
 v_project_id uuid; v_team_id uuid; v_session_team_id uuid; v_snapshot_id uuid;
 v_assignment_id uuid; v_code text; v_salt integer := 0;
BEGIN
 IF (SELECT auth.uid()) IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED' USING ERRCODE='42501'; END IF;
 SELECT s.project_id INTO v_project_id FROM public.count_sessions s WHERE s.id=p_session_id FOR UPDATE;
 IF v_project_id IS NULL OR NOT EXISTS(SELECT 1 FROM public.count_members m WHERE m.id=p_member_id AND m.project_id=v_project_id)
 THEN RAISE EXCEPTION 'REMOVAL_SNAPSHOT_SCOPE_NOT_FOUND'; END IF;
 v_assignment_id:=p_assignment_id;
 IF v_assignment_id IS NOT NULL AND NOT EXISTS(
   SELECT 1 FROM public.count_assignments a WHERE a.id=v_assignment_id AND a.session_id=p_session_id AND a.project_id=v_project_id AND a.member_id=p_member_id
 ) THEN RAISE EXCEPTION 'REMOVAL_SNAPSHOT_ASSIGNMENT_MISMATCH'; END IF;
 IF v_assignment_id IS NULL THEN
   SELECT a.id INTO v_assignment_id FROM public.count_assignments a
   WHERE a.session_id=p_session_id AND a.project_id=v_project_id AND a.member_id=p_member_id
   ORDER BY a.assigned_at,a.id LIMIT 1;
 END IF;
 SELECT t.id INTO v_team_id FROM public.count_teams t
 WHERE t.project_id=v_project_id AND t.description LIKE '[countflow:auto-assignment-history]%'
 ORDER BY t.created_at,t.id LIMIT 1 FOR UPDATE;
 IF v_team_id IS NULL THEN
   LOOP
     v_code:='TEAM-'||upper(substr(md5(v_project_id::text||':countflow-auto-assignment-history:'||v_salt::text),1,10));
     EXIT WHEN NOT EXISTS(SELECT 1 FROM public.count_teams t WHERE t.project_id=v_project_id AND t.code=v_code);
     v_salt:=v_salt+1;
   END LOOP;
   INSERT INTO public.count_teams(project_id,code,name,description,status,created_by)
   VALUES(v_project_id,v_code,'سجل إسنادات العمليات (آلي)',
     '[countflow:auto-assignment-history] — archived history container; not an assignable team.','archived',NULL)
   RETURNING id INTO v_team_id;
 END IF;
 SELECT st.id INTO v_session_team_id FROM public.count_session_teams st
 WHERE st.project_id=v_project_id AND st.session_id=p_session_id AND st.team_id=v_team_id FOR UPDATE;
 IF v_session_team_id IS NULL THEN
   INSERT INTO public.count_session_teams(project_id,session_id,team_id,status,assigned_by)
   VALUES(v_project_id,p_session_id,v_team_id,'active',NULL) RETURNING id INTO v_session_team_id;
 ELSE
   UPDATE public.count_session_teams SET status='active',removed_at=NULL,updated_at=now()
   WHERE id=v_session_team_id AND status='removed';
 END IF;
 INSERT INTO public.count_session_team_members(project_id,session_team_id,member_id,assignment_id,assignment_origin,status,removed_at)
 VALUES(v_project_id,v_session_team_id,p_member_id,v_assignment_id,'preexisting','removed',now())
 ON CONFLICT(session_team_id,member_id) DO UPDATE SET
   assignment_id=COALESCE(EXCLUDED.assignment_id,public.count_session_team_members.assignment_id),
   assignment_origin=CASE WHEN public.count_session_team_members.assignment_origin='team_created' THEN 'team_created' ELSE 'preexisting' END,
   status='removed',removed_at=now()
 RETURNING id INTO v_snapshot_id;
 RETURN v_snapshot_id;
END;
$function$;
