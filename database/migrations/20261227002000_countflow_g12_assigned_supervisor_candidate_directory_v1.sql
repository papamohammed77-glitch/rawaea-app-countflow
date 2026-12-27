-- Give an assigned Supervisor a project-scoped eligible-account directory
-- for the operation they supervise. Project admins and Owner retain their scopes.
-- No table, column, index, trigger, or RLS policy changes.
-- Patch only the existing visible-project authorization clause so the remainder
-- of the reviewed directory contract stays byte-for-byte unchanged.

DO $migration$
DECLARE
  v_definition text;
  v_old text := $old$
AND (
        counting_private.is_platform_owner()
        OR (
          counting_private.has_project_permission(p.id,'team.manage')
          AND counting_private.has_project_permission(p.id,'operation.manage')
        )
      )
$old$;
  v_new text := $new$
AND (
        counting_private.is_platform_owner()
        OR (
          counting_private.has_project_permission(p.id,'team.manage')
          AND counting_private.has_project_permission(p.id,'operation.manage')
        )
        OR (
          counting_private.has_project_permission(p.id,'team.manage')
          AND EXISTS (
            SELECT 1
            FROM public.count_sessions s
            JOIN public.count_members supervisor_member ON supervisor_member.id=s.supervisor_member_id
            WHERE s.project_id=p.id
              AND s.status IN ('planned','active','paused','review')
              AND supervisor_member.user_id=(SELECT auth.uid())
              AND supervisor_member.status='active'
          )
        )
      )
$new$;
BEGIN
  SELECT pg_get_functiondef('public.count_project_assignable_account_directory(uuid[])'::regprocedure)
    INTO v_definition;
  IF position(v_old in v_definition)=0 THEN
    RAISE EXCEPTION 'EXPECTED_DIRECTORY_PERMISSION_CLAUSE_NOT_FOUND';
  END IF;
  v_definition := replace(v_definition,v_old,v_new);
  EXECUTE v_definition;
END;
$migration$;

REVOKE ALL ON FUNCTION public.count_project_assignable_account_directory(uuid[]) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.count_project_assignable_account_directory(uuid[]) TO authenticated, service_role;
