-- G16-A-FIX-2 Phase 0 diagnostic queries. READ ONLY.
-- Staging project rawaea-staging: hfzznsiprnwkpayskzhu
-- CF-CLIENT-000002 is the owner-supplied client code; project code is CF-CLIENT-CLIENT-000002.

select id,code,name,status from public.count_clients
where code='CLIENT-000002';

select p.id,p.code,p.name,p.status,p.client_id,
       c.code as client_code,c.name as client_name
from public.count_projects p
left join public.count_clients c on c.id=p.client_id
where p.code='CF-CLIENT-CLIENT-000002';

select s.id,s.name,s.status,s.supervisor_member_id,
       s.planned_start_at,s.planned_end_at,s.started_at,s.closed_at,s.created_at,s.schedule_timezone,
       (select count(*) from public.count_assignments a where a.session_id=s.id) assignment_rows,
       (select count(*) from public.count_entries e where e.session_id=s.id) entry_rows,
       (select count(*) from public.count_expected_balances b where b.session_id=s.id) expected_rows
from public.count_sessions s
where s.id='53f08400-4f28-4b46-b767-ebf04eeeb58d';

select a.id assignment_id,a.member_id,a.location_id,a.status assignment_status,
       m.user_id,m.display_name,m.username,m.role,r.role_key,m.status membership_status
from public.count_assignments a
join public.count_members m on m.id=a.member_id and m.project_id=a.project_id
left join public.count_roles r on r.id=m.role_id
where a.session_id='53f08400-4f28-4b46-b767-ebf04eeeb58d';

select n.nspname,p.proname,pg_get_function_identity_arguments(p.oid) arguments,
       p.prosecdef security_definer,
       has_function_privilege('authenticated',p.oid,'EXECUTE') authenticated_execute
from pg_proc p join pg_namespace n on n.oid=p.pronamespace
where n.nspname in ('public','counting_private')
and p.proname in ('can_read_count_session','can_read_supervisor_session','is_assigned_session_supervisor',
 'count_session_kpis','count_session_heatmap','count_operation_live_variance',
 'count_mission_team_remove','count_rotate_session_member','count_ensure_membership_and_replace_counter')
order by n.nspname,p.proname;

select schemaname,tablename,policyname,cmd,roles,qual,with_check
from pg_policies
where schemaname='public'
and tablename in ('count_sessions','count_assignments','count_entries','count_expected_balances',
 'count_products','count_locations','count_entry_images')
order by tablename,policyname;
