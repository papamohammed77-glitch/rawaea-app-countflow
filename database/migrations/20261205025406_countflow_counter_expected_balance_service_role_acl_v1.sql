-- The public Counter expected-balance RPC is authenticated-only.
-- Service-role workflows do not use this RPC and retain no execute grant.
REVOKE ALL ON FUNCTION public.count_get_counter_expected_balance(uuid, uuid, uuid, text)
  FROM service_role;
