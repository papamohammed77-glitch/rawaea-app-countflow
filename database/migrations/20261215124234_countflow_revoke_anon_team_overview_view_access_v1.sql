-- Defense in depth: this CountFlow view is authenticated-only.
-- SECURITY INVOKER already blocks anonymous access through underlying tables,
-- but the prior explicit anon grant was unnecessary and misleading to API scanners.
BEGIN;
REVOKE ALL ON TABLE public.count_team_overview FROM anon;
COMMIT;
