-- G16-A Phase 0: read-only diagnosis queries for rawaea-staging.
-- No writes, no fixtures, no DDL. Run as an authorized read-only investigator.

-- 1. Pending intake total and unresolved/resolved counts.
SELECT
  (SELECT count(*) FROM public.count_pending_intakes) AS pending_total,
  (SELECT count(*) FROM public.count_pending_intakes i
    WHERE NOT EXISTS (
      SELECT 1 FROM public.count_pending_intake_resolutions r WHERE r.intake_id=i.id
    )) AS pending_unresolved,
  (SELECT count(*) FROM public.count_pending_intakes i
    WHERE EXISTS (
      SELECT 1 FROM public.count_pending_intake_resolutions r WHERE r.intake_id=i.id
    )) AS pending_resolved;

-- 2. Unassigned operations grouped by project with recent samples.
SELECT p.id AS project_id,p.name AS project_name,p.code AS project_code,
       count(s.id) AS null_supervisor_operations,
       jsonb_agg(jsonb_build_object(
         'session_id',sample.id,'name',sample.name,'status',sample.status,'created_at',sample.created_at
       ) ORDER BY sample.created_at DESC) FILTER (WHERE sample.id IS NOT NULL) AS sample
FROM public.count_projects p
LEFT JOIN public.count_sessions s
  ON s.project_id=p.id AND s.supervisor_member_id IS NULL
LEFT JOIN LATERAL (
  SELECT s2.id,s2.name,s2.status,s2.created_at
  FROM public.count_sessions s2
  WHERE s2.project_id=p.id AND s2.supervisor_member_id IS NULL
  ORDER BY s2.created_at DESC LIMIT 5
) sample ON true
GROUP BY p.id,p.name,p.code
HAVING count(s.id)>0
ORDER BY p.name;

-- 3. Active platform counters and availability from the current C2 contract.
SELECT count(DISTINCT m.user_id) AS active_counter_people,
       count(DISTINCT m.id) AS active_counter_memberships,
       count(DISTINCT m.user_id) FILTER (WHERE NOT EXISTS (
         SELECT 1
         FROM public.count_assignments a
         JOIN public.count_sessions s ON s.id=a.session_id
         WHERE a.member_id=m.id
           AND a.status IN ('assigned','active')
           AND s.status IN ('planned','active','paused','review')
       ) AND NOT EXISTS (
         SELECT 1 FROM public.count_sessions s
         JOIN public.count_members sm ON sm.id=s.supervisor_member_id
         WHERE sm.user_id=m.user_id AND s.status IN ('planned','active','paused','review')
       ) AND NOT EXISTS (
         SELECT 1 FROM public.count_recount_tasks rt
         JOIN public.count_sessions s ON s.id=rt.session_id
         JOIN public.count_members rm ON rm.id=rt.assigned_member_id
         WHERE rm.user_id=m.user_id AND s.status IN ('planned','active','paused','review')
           AND rt.status IN ('assigned','in_progress','escalated')
       )) AS active_counter_users_available
FROM public.count_members m
JOIN public.count_user_accounts ua ON ua.user_id=m.user_id AND ua.status='active'
JOIN public.count_roles r ON r.id=m.role_id AND r.role_key='counter' AND r.is_active
WHERE m.status='active';

-- 4. Supervisor system role and device.manage assignment.
SELECT r.id,r.role_key,r.name,r.scope,r.is_system,r.is_active,rp.permission_code
FROM public.count_roles r
LEFT JOIN public.count_role_permissions rp ON rp.role_id=r.id
WHERE r.role_key='supervisor'
ORDER BY rp.permission_code;

-- 5. Effective permission helper and device approve/waive RPC contracts.
SELECT p.oid::regprocedure::text AS signature,p.prosecdef AS security_definer,
       pg_get_functiondef(p.oid) AS definition
FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace
WHERE n.nspname IN ('public','counting_private')
  AND p.prokind='f'
  AND p.proname IN ('has_project_permission','set_device_status','count_set_device_status','count_waive_device_queue',
                    'count_mission_team_candidates_impl','count_mission_team_add_impl',
                    'count_ensure_membership_and_assign_member','guard_count_assignment_no_overlap')
ORDER BY signature;

-- 6. Effective policies for Supervisor-visible operational tables.
SELECT tablename,policyname,cmd,roles,qual,with_check
FROM pg_policies
WHERE schemaname='public'
  AND tablename IN ('count_sessions','count_entries','count_assignments','count_expected_balances',
                    'count_recount_tasks','count_devices','count_presence','count_locations',
                    'count_products','count_alerts','count_shelf_images','count_entry_images')
ORDER BY tablename,policyname;

-- 7. Today source contract: the old filter and jump-away markers should be absent
-- after G16-A; the replacement contract is checked by source/unit tests.
