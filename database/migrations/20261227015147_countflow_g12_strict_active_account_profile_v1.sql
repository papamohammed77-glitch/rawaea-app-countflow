-- G12-FIX: fail closed when a non-owner Auth identity has no CountFlow account.
-- Account access is status-based: only an explicit active account profile is active.
-- The platform Owner remains a protected system identity even without a managed profile.
-- No tables, columns, indexes, triggers, or RLS policies are changed.

CREATE OR REPLACE FUNCTION counting_private.is_countflow_account_active(p_user_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
  SELECT CASE
    WHEN p_user_id IS NULL THEN false
    WHEN counting_private.is_platform_owner_actor(p_user_id) THEN true
    ELSE EXISTS (
      SELECT 1
      FROM public.count_user_accounts ua
      WHERE ua.user_id = p_user_id
        AND ua.status = 'active'
    )
  END;
$function$;
