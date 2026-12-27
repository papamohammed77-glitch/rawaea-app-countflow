# Supervisor and session state — live Staging SQL
Project: `hfzznsiprnwkpayskzhu`.

## public.count_set_session_supervisor(p_session_id uuid, p_supervisor_member_id uuid)
Live Staging definition. Line numbers are relative to `pg_get_functiondef` output.

```sql
-- 42:   IF v_session_status NOT IN ('planned','active','paused','review') THEN
-- 43:     RAISE EXCEPTION 'SESSION_NOT_ASSIGNABLE';
-- 44:   END IF;
-- 45: 
-- 46:   IF p_supervisor_member_id IS NOT NULL THEN
-- 47:     SELECT m.user_id
-- 48:     INTO v_supervisor_user_id
-- 49:     FROM public.count_members m
-- 50:     JOIN public.count_roles r ON r.id=m.role_id
-- 51:     JOIN public.count_projects p ON p.id=m.project_id
-- 52:     WHERE m.id=p_supervisor_member_id
-- 53:       AND m.project_id=v_project_id
-- 54:       AND m.status='active'
-- 55:       AND r.role_key='supervisor'
-- 56:       AND r.scope='project'
-- 57:       AND r.is_active IS TRUE
-- 58:       AND (r.client_id IS NULL OR r.client_id=p.client_id)
-- 59:       AND EXISTS (
-- 60:         SELECT 1 FROM public.count_role_permissions rp
-- 61:         WHERE rp.role_id=r.id AND rp.permission_code='app.supervisor.access'
-- 62:       )
-- 63:       AND EXISTS (
-- 64:         SELECT 1 FROM public.count_role_permissions rp
-- 65:         WHERE rp.role_id=r.id AND rp.permission_code='team.manage'
-- 66:       )
-- 67:       AND EXISTS (
-- 68:         SELECT 1 FROM public.count_role_permissions rp
-- 69:         WHERE rp.role_id=r.id AND rp.permission_code='operation.read'
-- 70:       )
-- 71:     FOR UPDATE OF m;
-- 72: 
-- 73:     IF v_supervisor_user_id IS NULL
-- 74:        OR NOT counting_private.is_countflow_account_active(v_supervisor_user_id)
-- 75:        OR counting_private.is_platform_owner_actor(v_supervisor_user_id) THEN
-- 76:       RAISE EXCEPTION 'TARGET_MEMBER_IS_NOT_AN_ACTIVE_SUPERVISOR';
-- 77:     END IF;
-- 78: 
-- 79:     PERFORM 1 FROM auth.users u WHERE u.id=v_supervisor_user_id FOR UPDATE;
-- 80:     IF EXISTS (
-- 81:       SELECT 1 FROM public.count_sessions s
-- 82:       JOIN public.count_members sm ON sm.id=s.supervisor_member_id
-- 83:       WHERE sm.user_id=v_supervisor_user_id AND s.id<>p_session_id
-- 84:         AND s.status IN ('planned','active','paused','review')
-- 85:     ) OR EXISTS (
-- 86:       SELECT 1 FROM public.count_assignments a
-- 87:       JOIN public.count_sessions s ON s.id=a.session_id
-- 88:       JOIN public.count_members m ON m.id=a.member_id
-- 89:       WHERE m.user_id=v_supervisor_user_id AND s.id<>p_session_id
-- 90:         AND s.status IN ('planned','active','paused','review')
-- 91:         AND a.status IN ('assigned','active')
-- 92:     ) OR EXISTS (
-- 93:       SELECT 1 FROM public.count_recount_tasks rt
-- 94:       JOIN public.count_sessions recount_session ON recount_session.id=rt.session_id
-- 95:       JOIN public.count_members recount_member ON recount_member.id=rt.assigned_member_id
-- 96:       WHERE recount_member.user_id=v_supervisor_user_id AND rt.session_id<>p_session_id
-- 97:         AND recount_session.status IN ('planned','active','paused','review')
-- 98:         AND rt.status IN ('assigned','in_progress','escalated')
-- 99:     ) THEN RAISE EXCEPTION 'TARGET_SUPERVISOR_ALREADY_ASSIGNED_TO_ANOTHER_OPERATION'; END IF;
-- 100:     IF EXISTS (
-- 101:       SELECT 1 FROM public.count_assignments a
-- 102:       JOIN public.count_members m ON m.id=a.member_id
-- 103:       WHERE a.session_id=p_session_id AND m.user_id=v_supervisor_user_id
-- 104:         AND a.status IN ('assigned','active')
-- 105:     ) THEN RAISE EXCEPTION 'TARGET_SUPERVISOR_ALREADY_ASSIGNED_AS_COUNTER_IN_SESSION'; END IF;
-- 106:   END IF;
-- 107: 
-- 108:   UPDATE public.count_sessions s
-- 109:   SET supervisor_member_id=p_supervisor_member_id
-- 110:   WHERE s.id=p_session_id
```

## public.count_transition_session(p_session_id uuid, p_target_status text)
Live Staging definition. Line numbers are relative to `pg_get_functiondef` output.

```sql
-- 22:   IF v_session.status=p_target_status THEN
-- 23:     IF p_target_status='completed' THEN
-- 24:       UPDATE public.count_assignments
-- 25:       SET status='done'
-- 26:       WHERE session_id=p_session_id
-- 27:         AND status IN ('assigned','active','paused');
-- 28:     END IF;
-- 29:     RETURN jsonb_build_object(
-- 30:       'session_id',v_session.id,
-- 31:       'status',v_session.status,
-- 32:       'idempotent',true,
-- 33:       'started_at',v_session.started_at,
-- 34:       'closed_at',v_session.closed_at
-- 35:     );
-- 36:   END IF;
-- 37: 
-- 38:   UPDATE public.count_sessions
-- 39:   SET status=p_target_status
-- 40:   WHERE id=p_session_id
-- 41:   RETURNING * INTO v_session;
-- 42: 
-- 43:   IF p_target_status='completed' THEN
-- 44:     UPDATE public.count_assignments
-- 45:     SET status='done'
-- 46:     WHERE session_id=p_session_id
-- 47:       AND status IN ('assigned','active','paused');
-- 48:   END IF;
```

## counting_private.guard_session_lifecycle()
Live Staging definition. Line numbers are relative to `pg_get_functiondef` output.

```sql
-- 65:   IF OLD.status='planned' AND NEW.status='active' THEN
-- 66:     NEW.started_at:=coalesce(OLD.started_at,now());
-- 67:     NEW.closed_at:=NULL;
-- 68:     RETURN NEW;
-- 69:   ELSIF OLD.status='active' AND NEW.status='paused' THEN
-- 70:     NEW.started_at:=OLD.started_at;
-- 71:     NEW.closed_at:=NULL;
-- 72:     RETURN NEW;
-- 73:   ELSIF OLD.status='paused' AND NEW.status='active' THEN
-- 74:     NEW.started_at:=OLD.started_at;
-- 75:     NEW.closed_at:=NULL;
-- 76:     RETURN NEW;
-- 77:   ELSIF OLD.status IN ('active','paused') AND NEW.status='review' THEN
-- 78:     SELECT count(*) INTO v_unresolved_intakes
-- 79:     FROM public.count_pending_intakes i
-- 80:     WHERE i.session_id=OLD.id
-- 81:       AND NOT EXISTS (SELECT 1 FROM public.count_pending_intake_resolutions r WHERE r.intake_id=i.id);
-- 82:     IF v_unresolved_intakes>0 THEN
-- 83:       RAISE EXCEPTION 'SESSION_HAS_UNRESOLVED_PENDING_INTAKES:%',v_unresolved_intakes;
-- 84:     END IF;
-- 85:     IF NOT EXISTS (
-- 86:       SELECT 1
-- 87:       FROM public.count_reconciliation_runs r
-- 88:       WHERE r.session_id=OLD.id
-- 89:         AND r.status='approved'
-- 90:         AND r.approved_at IS NOT NULL
-- 91:         AND r.run_number=(SELECT max(x.run_number) FROM public.count_reconciliation_runs x WHERE x.session_id=OLD.id)
-- 92:     ) THEN
-- 93:       RAISE EXCEPTION 'SESSION_REVIEW_REQUIRES_LATEST_APPROVED_RECONCILIATION';
-- 94:     END IF;
-- 95:     NEW.started_at:=OLD.started_at;
-- 96:     NEW.closed_at:=NULL;
-- 97:     RETURN NEW;
```

