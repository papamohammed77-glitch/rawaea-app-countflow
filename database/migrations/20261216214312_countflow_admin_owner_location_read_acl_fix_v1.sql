-- Phase 3 Part 2: Owner Admin location-read permission blocker.
-- Applied to rawaea-staging as migration 20261216214312.
-- Keep employee RLS logic and helper implementations unchanged.

-- These two private SECURITY DEFINER helpers are referenced by the existing
-- count_locations_read RLS policy. authenticated needs EXECUTE for policy
-- evaluation; anon and service_role remain explicitly revoked.
REVOKE ALL ON FUNCTION counting_private.session_location_in_scope(uuid, uuid)
  FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION counting_private.session_location_in_scope(uuid, uuid)
  TO authenticated;

REVOKE ALL ON FUNCTION counting_private.is_location_descendant_or_self(uuid, uuid, uuid)
  FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION counting_private.is_location_descendant_or_self(uuid, uuid, uuid)
  TO authenticated;

-- Explicit Owner SELECT policy, separate from the employee scope policy.
DROP POLICY IF EXISTS count_locations_owner_select ON public.count_locations;
CREATE POLICY count_locations_owner_select
  ON public.count_locations
  FOR SELECT
  TO authenticated
  USING (counting_private.is_platform_owner());

-- Invoker-secured view: its underlying base-table RLS policies remain the
-- data boundary. Reassert the existing authenticated read grant idempotently.
GRANT SELECT ON public.count_operation_overview TO authenticated;
