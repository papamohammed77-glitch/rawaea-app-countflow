-- G16A4-HOTFIX-2: secure server-side search over the canonical eligible platform candidate set.
-- Search matches display name, the target-project username, or Auth email.
-- Only user_id and display_name are returned to the Supervisor client; email/username stay private.

CREATE OR REPLACE FUNCTION counting_private.count_mission_team_candidate_search_impl(
  p_session_id uuid,
  p_search text
)
RETURNS TABLE(user_id uuid, display_name text)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_project_id uuid;
  v_term text := lower(btrim(coalesce(p_search,'')));
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN
    RAISE EXCEPTION 'AUTHENTICATION_REQUIRED' USING ERRCODE='42501';
  END IF;

  IF length(v_term)>120 THEN
    RAISE EXCEPTION 'TEAM_CANDIDATE_SEARCH_TERM_TOO_LONG' USING ERRCODE='22023';
  END IF;

  SELECT s.project_id
    INTO v_project_id
  FROM public.count_sessions s
  WHERE s.id=p_session_id;

  IF v_project_id IS NULL THEN
    RAISE EXCEPTION 'SESSION_NOT_FOUND';
  END IF;

  -- Reuse the exact platform-wide availability, session-authority and D2/C2
  -- candidate contract. Do not introduce a parallel or project-only source.
  RETURN QUERY
  SELECT candidate.user_id,candidate.display_name
  FROM counting_private.count_mission_team_candidates_impl(p_session_id) candidate
  LEFT JOIN auth.users account_auth
    ON account_auth.id=candidate.user_id
  WHERE v_term=''
     OR strpos(lower(coalesce(candidate.display_name,'')),v_term)>0
     OR strpos(lower(coalesce(account_auth.email,'')),v_term)>0
     OR EXISTS (
       SELECT 1
       FROM public.count_members target_membership
       WHERE target_membership.user_id=candidate.user_id
         AND target_membership.project_id=v_project_id
         AND strpos(lower(coalesce(target_membership.username,'')),v_term)>0
     )
  ORDER BY candidate.display_name,candidate.user_id;
END;
$function$;

REVOKE ALL ON FUNCTION counting_private.count_mission_team_candidate_search_impl(uuid,text) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION counting_private.count_mission_team_candidate_search_impl(uuid,text) TO authenticated;

CREATE OR REPLACE FUNCTION public.count_mission_team_candidate_search(
  p_session_id uuid,
  p_search text
)
RETURNS TABLE(user_id uuid, display_name text)
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path TO ''
AS $function$
  SELECT *
  FROM counting_private.count_mission_team_candidate_search_impl(p_session_id,p_search);
$function$;

REVOKE ALL ON FUNCTION public.count_mission_team_candidate_search(uuid,text) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.count_mission_team_candidate_search(uuid,text) TO authenticated;
