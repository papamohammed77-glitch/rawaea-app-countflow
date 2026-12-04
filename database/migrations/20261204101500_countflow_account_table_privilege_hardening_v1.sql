-- LVE-818 follow-up: remove default broad privileges from new account tables.
-- Authenticated users may read through RLS; only SECURITY DEFINER RPCs and the service-role Edge Function write.
BEGIN;
REVOKE ALL ON TABLE public.count_user_accounts FROM PUBLIC, anon, authenticated;
REVOKE ALL ON TABLE public.count_user_audit_log FROM PUBLIC, anon, authenticated;
GRANT SELECT ON TABLE public.count_user_accounts TO authenticated;
GRANT SELECT ON TABLE public.count_user_audit_log TO authenticated;
COMMIT;