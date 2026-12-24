-- Enforce one unambiguous branch name per client workspace.
-- Task creation currently resolves the selected branch by its name; the UI submits
-- the branch ID only to preserve selection, then sends its exact name to the RPC.
DO $migration$
BEGIN
  IF EXISTS (
    SELECT 1
    FROM public.count_locations
    WHERE location_type='branch'
    GROUP BY project_id,lower(btrim(name))
    HAVING count(*)>1
  ) THEN
    RAISE EXCEPTION 'DUPLICATE_BRANCH_NAMES_MUST_BE_RESOLVED';
  END IF;
END;
$migration$;

CREATE UNIQUE INDEX IF NOT EXISTS count_locations_project_branch_name_uq
  ON public.count_locations(project_id,lower(btrim(name)))
  WHERE location_type='branch';

COMMENT ON INDEX public.count_locations_project_branch_name_uq IS
  'A client workspace cannot contain duplicate branch names; task creation resolves branch names unambiguously.';
