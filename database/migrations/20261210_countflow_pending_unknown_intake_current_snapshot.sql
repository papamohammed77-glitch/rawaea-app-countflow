-- CountFlow pending / unknown intake — cumulative live-schema reference.
-- Reconciled against rawaea-staging on 2026-12-10 (Africa/Cairo).
-- This file is a reconstruction/reference snapshot, NOT a numbered migration.
-- Do not apply it to an initialized project; use the exact migration ledger below.
-- It records the final contract after:
-- 20261210193935, 20261210194645, 20261210195856, 20261210200006,
-- 20261210200037, 20261210200310, 20261210200645, 20261210200754,
-- 20261210201029, 20261210201607, 20261210202239.

CREATE TABLE IF NOT EXISTS public.count_pending_intakes (
  id uuid PRIMARY KEY,
  project_id uuid NOT NULL REFERENCES public.count_projects(id) ON DELETE CASCADE,
  session_id uuid NOT NULL,
  member_id uuid NOT NULL,
  device_id text NOT NULL CHECK (length(btrim(device_id)) BETWEEN 1 AND 160),
  client_event_id uuid NOT NULL,
  scan_kind text NOT NULL CHECK (scan_kind IN ('site','shelf','product')),
  scan_code text NOT NULL CHECK (length(btrim(scan_code)) BETWEEN 1 AND 100),
  site_parent_location_id uuid,
  site_location_id uuid,
  site_intake_id uuid,
  shelf_location_id uuid,
  shelf_intake_id uuid,
  product_id uuid,
  quantity numeric,
  unit text,
  note text,
  counted_at timestamptz NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT count_pending_intakes_id_project_uq UNIQUE (id,project_id),
  CONSTRAINT count_pending_intakes_session_event_uq UNIQUE (session_id,client_event_id),
  CONSTRAINT count_pending_intakes_session_project_fk
    FOREIGN KEY (session_id,project_id) REFERENCES public.count_sessions(id,project_id) ON DELETE CASCADE,
  CONSTRAINT count_pending_intakes_member_project_fk
    FOREIGN KEY (member_id,project_id) REFERENCES public.count_members(id,project_id) ON DELETE CASCADE,
  CONSTRAINT count_pending_intakes_site_parent_project_fk
    FOREIGN KEY (site_parent_location_id,project_id) REFERENCES public.count_locations(id,project_id) ON DELETE RESTRICT,
  CONSTRAINT count_pending_intakes_site_project_fk
    FOREIGN KEY (site_location_id,project_id) REFERENCES public.count_locations(id,project_id) ON DELETE RESTRICT,
  CONSTRAINT count_pending_intakes_shelf_project_fk
    FOREIGN KEY (shelf_location_id,project_id) REFERENCES public.count_locations(id,project_id) ON DELETE RESTRICT,
  CONSTRAINT count_pending_intakes_product_project_fk
    FOREIGN KEY (product_id,project_id) REFERENCES public.count_products(id,project_id) ON DELETE RESTRICT,
  CONSTRAINT count_pending_intakes_site_intake_project_fk
    FOREIGN KEY (site_intake_id,project_id) REFERENCES public.count_pending_intakes(id,project_id) ON DELETE RESTRICT,
  CONSTRAINT count_pending_intakes_shelf_intake_project_fk
    FOREIGN KEY (shelf_intake_id,project_id) REFERENCES public.count_pending_intakes(id,project_id) ON DELETE RESTRICT,
  CONSTRAINT count_pending_intakes_shape_check CHECK (
    (scan_kind='site'
      AND site_location_id IS NULL AND site_intake_id IS NULL
      AND shelf_location_id IS NULL AND shelf_intake_id IS NULL
      AND product_id IS NULL AND quantity IS NULL AND unit IS NULL)
    OR
    (scan_kind='shelf'
      AND ((site_location_id IS NOT NULL)::integer + (site_intake_id IS NOT NULL)::integer = 1)
      AND shelf_location_id IS NULL AND shelf_intake_id IS NULL
      AND product_id IS NULL AND quantity IS NULL AND unit IS NULL)
    OR
    (scan_kind='product'
      AND ((site_location_id IS NOT NULL)::integer + (site_intake_id IS NOT NULL)::integer = 1)
      AND ((shelf_location_id IS NOT NULL)::integer + (shelf_intake_id IS NOT NULL)::integer = 1)
      AND quantity IS NOT NULL AND quantity BETWEEN 0 AND 999999999
      AND unit IS NOT NULL AND length(btrim(unit)) BETWEEN 1 AND 40)
  )
);
CREATE INDEX IF NOT EXISTS count_pending_intakes_session_created_idx
  ON public.count_pending_intakes(session_id,created_at DESC,id);
CREATE INDEX IF NOT EXISTS count_pending_intakes_project_kind_created_idx
  ON public.count_pending_intakes(project_id,scan_kind,created_at DESC);
CREATE INDEX IF NOT EXISTS count_pending_intakes_product_pending_idx
  ON public.count_pending_intakes(project_id,product_id)
  WHERE scan_kind='product' AND product_id IS NULL;

CREATE TABLE IF NOT EXISTS public.count_pending_intake_resolutions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  intake_id uuid NOT NULL,
  project_id uuid NOT NULL REFERENCES public.count_projects(id) ON DELETE CASCADE,
  session_id uuid NOT NULL,
  resolved_location_id uuid,
  resolved_product_id uuid,
  count_entry_id uuid,
  resolved_by uuid NOT NULL REFERENCES auth.users(id) ON DELETE RESTRICT,
  resolution_note text,
  approved_unit text CHECK(approved_unit IS NULL OR length(btrim(approved_unit)) BETWEEN 1 AND 40),
  resolved_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT count_pending_intake_resolutions_one_per_intake UNIQUE(intake_id),
  CONSTRAINT count_pending_intake_resolutions_intake_project_uq UNIQUE(intake_id,project_id),
  CONSTRAINT count_pending_intake_resolutions_intake_project_fk
    FOREIGN KEY(intake_id,project_id) REFERENCES public.count_pending_intakes(id,project_id) ON DELETE RESTRICT,
  CONSTRAINT count_pending_intake_resolutions_session_project_fk
    FOREIGN KEY(session_id,project_id) REFERENCES public.count_sessions(id,project_id) ON DELETE CASCADE,
  CONSTRAINT count_pending_intake_resolutions_location_project_fk
    FOREIGN KEY(resolved_location_id,project_id) REFERENCES public.count_locations(id,project_id) ON DELETE RESTRICT,
  CONSTRAINT count_pending_intake_resolutions_product_project_fk
    FOREIGN KEY(resolved_product_id,project_id) REFERENCES public.count_products(id,project_id) ON DELETE RESTRICT,
  CONSTRAINT count_pending_intake_resolutions_entry_project_fk
    FOREIGN KEY(count_entry_id,project_id) REFERENCES public.count_entries(id,project_id) ON DELETE RESTRICT
);
CREATE INDEX IF NOT EXISTS count_pending_intake_resolutions_project_session_idx
  ON public.count_pending_intake_resolutions(project_id,session_id,resolved_at DESC);

CREATE TABLE IF NOT EXISTS public.count_location_barcode_aliases (
  project_id uuid NOT NULL REFERENCES public.count_projects(id) ON DELETE CASCADE,
  normalized_barcode text NOT NULL CHECK(length(btrim(normalized_barcode)) BETWEEN 1 AND 100),
  barcode text NOT NULL CHECK(length(btrim(barcode)) BETWEEN 1 AND 100),
  location_id uuid NOT NULL,
  created_by uuid NOT NULL REFERENCES auth.users(id) ON DELETE RESTRICT,
  created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY(project_id,normalized_barcode),
  CONSTRAINT count_location_barcode_aliases_location_project_fk
    FOREIGN KEY(location_id,project_id) REFERENCES public.count_locations(id,project_id) ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS count_location_barcode_aliases_location_idx
  ON public.count_location_barcode_aliases(project_id,location_id);

CREATE TABLE IF NOT EXISTS public.count_product_barcode_aliases (
  project_id uuid NOT NULL REFERENCES public.count_projects(id) ON DELETE CASCADE,
  normalized_barcode text NOT NULL CHECK(length(btrim(normalized_barcode)) BETWEEN 1 AND 100),
  barcode text NOT NULL CHECK(length(btrim(barcode)) BETWEEN 1 AND 100),
  product_id uuid NOT NULL,
  created_by uuid NOT NULL REFERENCES auth.users(id) ON DELETE RESTRICT,
  created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY(project_id,normalized_barcode),
  CONSTRAINT count_product_barcode_aliases_product_project_fk
    FOREIGN KEY(product_id,project_id) REFERENCES public.count_products(id,project_id) ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS count_product_barcode_aliases_product_idx
  ON public.count_product_barcode_aliases(project_id,product_id);

ALTER TABLE public.count_pending_intakes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.count_pending_intake_resolutions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.count_location_barcode_aliases ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.count_product_barcode_aliases ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS count_pending_intakes_read ON public.count_pending_intakes;
CREATE POLICY count_pending_intakes_read ON public.count_pending_intakes
FOR SELECT TO authenticated USING (
  counting_private.is_platform_owner()
  OR counting_private.has_project_permission(project_id,'control.read')
  OR counting_private.has_project_permission(project_id,'count.pending.resolve')
  OR counting_private.has_project_permission(project_id,'operation.manage')
  OR counting_private.has_project_permission(project_id,'team.manage')
  OR EXISTS (
    SELECT 1 FROM public.count_members m
    WHERE m.id=count_pending_intakes.member_id
      AND m.project_id=count_pending_intakes.project_id
      AND m.user_id=(SELECT auth.uid()) AND m.status='active'
  )
);
DROP POLICY IF EXISTS count_pending_intake_resolutions_read ON public.count_pending_intake_resolutions;
CREATE POLICY count_pending_intake_resolutions_read ON public.count_pending_intake_resolutions
FOR SELECT TO authenticated USING (
  counting_private.is_platform_owner()
  OR counting_private.has_project_permission(project_id,'control.read')
  OR counting_private.has_project_permission(project_id,'count.pending.resolve')
  OR counting_private.has_project_permission(project_id,'operation.manage')
  OR counting_private.has_project_permission(project_id,'team.manage')
  OR EXISTS (
    SELECT 1 FROM public.count_pending_intakes i
    JOIN public.count_members m ON m.id=i.member_id AND m.project_id=i.project_id
    WHERE i.id=count_pending_intake_resolutions.intake_id
      AND i.project_id=count_pending_intake_resolutions.project_id
      AND m.user_id=(SELECT auth.uid()) AND m.status='active'
  )
);
DROP POLICY IF EXISTS count_location_barcode_aliases_deny_direct ON public.count_location_barcode_aliases;
CREATE POLICY count_location_barcode_aliases_deny_direct ON public.count_location_barcode_aliases
FOR ALL TO authenticated USING(false) WITH CHECK(false);
DROP POLICY IF EXISTS count_product_barcode_aliases_deny_direct ON public.count_product_barcode_aliases;
CREATE POLICY count_product_barcode_aliases_deny_direct ON public.count_product_barcode_aliases
FOR ALL TO authenticated USING(false) WITH CHECK(false);

GRANT SELECT ON public.count_pending_intakes TO authenticated;
GRANT SELECT ON public.count_pending_intake_resolutions TO authenticated;
REVOKE ALL ON public.count_pending_intakes FROM anon;
REVOKE ALL ON public.count_pending_intake_resolutions FROM anon;
REVOKE ALL ON public.count_location_barcode_aliases FROM PUBLIC,anon,authenticated;
REVOKE ALL ON public.count_product_barcode_aliases FROM PUBLIC,anon,authenticated;

CREATE OR REPLACE FUNCTION counting_private.reject_pending_intake_mutation()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
BEGIN
  RAISE EXCEPTION 'PENDING_INTAKE_LEDGER_IS_APPEND_ONLY';
END;
$function$


DROP TRIGGER IF EXISTS count_pending_intakes_append_only ON public.count_pending_intakes;
CREATE TRIGGER count_pending_intakes_append_only
BEFORE UPDATE OR DELETE ON public.count_pending_intakes
FOR EACH ROW EXECUTE FUNCTION counting_private.reject_pending_intake_mutation();
DROP TRIGGER IF EXISTS count_pending_intake_resolutions_append_only ON public.count_pending_intake_resolutions;
CREATE TRIGGER count_pending_intake_resolutions_append_only
BEFORE UPDATE OR DELETE ON public.count_pending_intake_resolutions
FOR EACH ROW EXECUTE FUNCTION counting_private.reject_pending_intake_mutation();
DROP TRIGGER IF EXISTS count_location_barcode_aliases_append_only ON public.count_location_barcode_aliases;
CREATE TRIGGER count_location_barcode_aliases_append_only
BEFORE UPDATE OR DELETE ON public.count_location_barcode_aliases
FOR EACH ROW EXECUTE FUNCTION counting_private.reject_pending_intake_mutation();
DROP TRIGGER IF EXISTS count_product_barcode_aliases_append_only ON public.count_product_barcode_aliases;
CREATE TRIGGER count_product_barcode_aliases_append_only
BEFORE UPDATE OR DELETE ON public.count_product_barcode_aliases
FOR EACH ROW EXECUTE FUNCTION counting_private.reject_pending_intake_mutation();

DROP TRIGGER IF EXISTS count_pending_intakes_broadcast ON public.count_pending_intakes;
CREATE TRIGGER count_pending_intakes_broadcast AFTER INSERT ON public.count_pending_intakes
FOR EACH ROW EXECUTE FUNCTION public.countflow_broadcast_changes();
DROP TRIGGER IF EXISTS count_pending_intake_resolutions_broadcast ON public.count_pending_intake_resolutions;
CREATE TRIGGER count_pending_intake_resolutions_broadcast AFTER INSERT ON public.count_pending_intake_resolutions
FOR EACH ROW EXECUTE FUNCTION public.countflow_broadcast_changes();

INSERT INTO public.count_permissions(code,name,permission_group,scope,description,is_sensitive)
VALUES(
  'count.pending.resolve','اعتماد السجلات المجهولة','control','project',
  'ربط سجلات المسح الميداني المجهولة بفرع أو رف أو صنف معتمد وإدخال الكمية إلى دفتر العد مرة واحدة.',true
)
ON CONFLICT(code) DO UPDATE SET name=EXCLUDED.name,permission_group=EXCLUDED.permission_group,
  scope=EXCLUDED.scope,description=EXCLUDED.description,is_sensitive=EXCLUDED.is_sensitive;
INSERT INTO public.count_role_permissions(role_id,permission_code)
SELECT r.id,'count.pending.resolve' FROM public.count_roles r
WHERE r.role_key='auditor' AND r.scope='project' AND r.is_system=true
ON CONFLICT(role_id,permission_code) DO NOTHING;

CREATE OR REPLACE FUNCTION public.count_submit_pending_intake(p_intake_id uuid, p_session_id uuid, p_device_id text, p_scan_kind text, p_scan_code text, p_site_parent_location_id uuid DEFAULT NULL::uuid, p_site_location_id uuid DEFAULT NULL::uuid, p_site_intake_id uuid DEFAULT NULL::uuid, p_shelf_location_id uuid DEFAULT NULL::uuid, p_shelf_intake_id uuid DEFAULT NULL::uuid, p_product_id uuid DEFAULT NULL::uuid, p_quantity numeric DEFAULT NULL::numeric, p_unit text DEFAULT NULL::text, p_note text DEFAULT NULL::text, p_counted_at timestamp with time zone DEFAULT NULL::timestamp with time zone)
 RETURNS count_pending_intakes
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_user uuid := (SELECT auth.uid());
  v_session public.count_sessions;
  v_member public.count_members;
  v_existing public.count_pending_intakes;
  v_row public.count_pending_intakes;
  v_counted_at timestamptz := coalesce(p_counted_at,now());
  v_parent_ok boolean := false;
BEGIN
  IF v_user IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED'; END IF;
  IF p_intake_id IS NULL OR p_session_id IS NULL THEN RAISE EXCEPTION 'PENDING_INTAKE_ID_REQUIRED'; END IF;
  IF nullif(btrim(p_device_id),'') IS NULL OR length(btrim(p_device_id))>160 THEN RAISE EXCEPTION 'DEVICE_NOT_REGISTERED_OR_REVOKED'; END IF;
  IF nullif(btrim(p_scan_code),'') IS NULL OR length(btrim(p_scan_code))>100 THEN RAISE EXCEPTION 'INVALID_SCAN_CODE'; END IF;
  IF p_scan_kind IS NULL OR p_scan_kind NOT IN ('site','shelf','product') THEN RAISE EXCEPTION 'INVALID_PENDING_SCAN_KIND'; END IF;
  SELECT * INTO v_session FROM public.count_sessions WHERE id=p_session_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'SESSION_NOT_FOUND'; END IF;
  SELECT * INTO v_member FROM public.count_members m
  WHERE m.project_id=v_session.project_id AND m.user_id=v_user AND m.status='active'
    AND counting_private.is_my_countflow_account_active()
    AND counting_private.has_project_permission(m.project_id,'count.entry.create')
  ORDER BY m.created_at,m.id LIMIT 1;
  IF NOT FOUND THEN RAISE EXCEPTION 'COUNTER_NOT_ACTIVE'; END IF;

  SELECT * INTO v_existing FROM public.count_pending_intakes i
  WHERE i.session_id=p_session_id AND i.client_event_id=p_intake_id;
  IF FOUND THEN
    IF v_existing.id IS DISTINCT FROM p_intake_id
      OR v_existing.member_id IS DISTINCT FROM v_member.id
      OR v_existing.device_id IS DISTINCT FROM p_device_id
      OR v_existing.scan_kind IS DISTINCT FROM p_scan_kind
      OR v_existing.scan_code IS DISTINCT FROM btrim(p_scan_code)
      OR v_existing.site_parent_location_id IS DISTINCT FROM p_site_parent_location_id
      OR v_existing.site_location_id IS DISTINCT FROM p_site_location_id
      OR v_existing.site_intake_id IS DISTINCT FROM p_site_intake_id
      OR v_existing.shelf_location_id IS DISTINCT FROM p_shelf_location_id
      OR v_existing.shelf_intake_id IS DISTINCT FROM p_shelf_intake_id
      OR v_existing.product_id IS DISTINCT FROM p_product_id
      OR v_existing.quantity IS DISTINCT FROM p_quantity
      OR v_existing.unit IS DISTINCT FROM nullif(btrim(p_unit),'')
      OR v_existing.note IS DISTINCT FROM nullif(btrim(p_note),'')
      OR v_existing.counted_at IS DISTINCT FROM v_counted_at THEN
      RAISE EXCEPTION 'IDEMPOTENCY_KEY_REUSED_WITH_DIFFERENT_PAYLOAD';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.count_devices d
      WHERE d.project_id=v_session.project_id AND d.member_id=v_member.id
        AND d.device_id=p_device_id AND d.status='active') THEN
      RAISE EXCEPTION 'DEVICE_NOT_REGISTERED_OR_REVOKED';
    END IF;
    RETURN v_existing;
  END IF;

  IF v_session.status<>'active' THEN RAISE EXCEPTION 'SESSION_NOT_ACTIVE'; END IF;
  IF v_counted_at>now()+interval '5 minutes'
    OR v_counted_at<coalesce(v_session.started_at,v_session.created_at)-interval '5 minutes' THEN
    RAISE EXCEPTION 'PENDING_INTAKE_CAPTURE_TIME_OUT_OF_RANGE';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.count_assignments a
    WHERE a.session_id=p_session_id AND a.project_id=v_session.project_id
      AND a.member_id=v_member.id AND a.status IN ('assigned','active')) THEN
    RAISE EXCEPTION 'ASSIGNMENT_REQUIRED';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.count_devices d
    WHERE d.project_id=v_session.project_id AND d.member_id=v_member.id
      AND d.device_id=p_device_id AND d.status='active') THEN
    RAISE EXCEPTION 'DEVICE_NOT_REGISTERED_OR_REVOKED';
  END IF;

  IF p_scan_kind='site' THEN
    IF p_site_parent_location_id IS NOT NULL THEN
      IF NOT counting_private.session_location_in_scope(p_session_id,p_site_parent_location_id)
        OR NOT EXISTS (
          SELECT 1 FROM public.count_assignments a
          WHERE a.session_id=p_session_id AND a.member_id=v_member.id
            AND a.status IN ('assigned','active')
            AND (a.location_id IS NULL OR counting_private.is_location_descendant_or_self(
              p_site_parent_location_id,a.location_id,v_session.project_id))
        ) THEN RAISE EXCEPTION 'SITE_PARENT_OUTSIDE_ASSIGNMENT'; END IF;
    ELSE
      SELECT EXISTS (SELECT 1 FROM public.count_assignments a
        WHERE a.session_id=p_session_id AND a.project_id=v_session.project_id
          AND a.member_id=v_member.id AND a.location_id IS NULL
          AND a.status IN ('assigned','active')) INTO v_parent_ok;
      IF NOT v_parent_ok THEN RAISE EXCEPTION 'SITE_PARENT_SCOPE_REQUIRED'; END IF;
    END IF;
    IF p_site_location_id IS NOT NULL OR p_site_intake_id IS NOT NULL
      OR p_shelf_location_id IS NOT NULL OR p_shelf_intake_id IS NOT NULL
      OR p_product_id IS NOT NULL OR p_quantity IS NOT NULL OR p_unit IS NOT NULL THEN
      RAISE EXCEPTION 'INVALID_SITE_INTAKE_CONTEXT';
    END IF;
  ELSIF p_scan_kind='shelf' THEN
    IF ((p_site_location_id IS NOT NULL)::integer + (p_site_intake_id IS NOT NULL)::integer)<>1 THEN
      RAISE EXCEPTION 'SHELF_SITE_CONTEXT_REQUIRED';
    END IF;
    IF p_site_location_id IS NOT NULL THEN
      IF NOT EXISTS (SELECT 1 FROM public.count_locations l
        WHERE l.id=p_site_location_id AND l.project_id=v_session.project_id
          AND l.location_type IN ('site','branch','store','warehouse'))
        OR NOT EXISTS (
          SELECT 1 FROM public.count_assignments a
          WHERE a.session_id=p_session_id AND a.member_id=v_member.id
            AND a.status IN ('assigned','active')
            AND (a.location_id IS NULL OR counting_private.is_location_descendant_or_self(
              a.location_id,p_site_location_id,v_session.project_id))
        ) THEN RAISE EXCEPTION 'SHELF_SITE_OUTSIDE_ASSIGNMENT'; END IF;
    ELSE
      IF NOT EXISTS (SELECT 1 FROM public.count_pending_intakes i
        WHERE i.id=p_site_intake_id AND i.project_id=v_session.project_id
          AND i.session_id=p_session_id AND i.member_id=v_member.id AND i.scan_kind='site') THEN
        RAISE EXCEPTION 'PENDING_SITE_CONTEXT_NOT_FOUND';
      END IF;
    END IF;
    IF p_site_parent_location_id IS NOT NULL OR p_shelf_location_id IS NOT NULL
      OR p_shelf_intake_id IS NOT NULL OR p_product_id IS NOT NULL
      OR p_quantity IS NOT NULL OR p_unit IS NOT NULL THEN
      RAISE EXCEPTION 'INVALID_SHELF_INTAKE_CONTEXT';
    END IF;
  ELSE
    IF ((p_site_location_id IS NOT NULL)::integer + (p_site_intake_id IS NOT NULL)::integer)<>1
      OR ((p_shelf_location_id IS NOT NULL)::integer + (p_shelf_intake_id IS NOT NULL)::integer)<>1 THEN
      RAISE EXCEPTION 'PRODUCT_SITE_AND_SHELF_CONTEXT_REQUIRED';
    END IF;
    IF p_quantity IS NULL OR p_quantity<0 OR p_quantity>999999999
      OR nullif(btrim(p_unit),'') IS NULL OR length(btrim(p_unit))>40 THEN
      RAISE EXCEPTION 'INVALID_PENDING_PRODUCT_QUANTITY_OR_UNIT';
    END IF;
    IF p_site_location_id IS NOT NULL THEN
      IF NOT counting_private.session_location_in_scope(p_session_id,p_site_location_id)
        OR NOT EXISTS (SELECT 1 FROM public.count_assignments a
          WHERE a.session_id=p_session_id AND a.member_id=v_member.id
            AND a.status IN ('assigned','active')
            AND (a.location_id IS NULL OR counting_private.is_location_descendant_or_self(
              a.location_id,p_site_location_id,v_session.project_id))) THEN
        RAISE EXCEPTION 'PRODUCT_SITE_OUTSIDE_ASSIGNMENT';
      END IF;
    ELSE
      IF NOT EXISTS (SELECT 1 FROM public.count_pending_intakes i
        WHERE i.id=p_site_intake_id AND i.project_id=v_session.project_id
          AND i.session_id=p_session_id AND i.member_id=v_member.id AND i.scan_kind='site') THEN
        RAISE EXCEPTION 'PENDING_SITE_CONTEXT_NOT_FOUND';
      END IF;
    END IF;
    IF p_shelf_location_id IS NOT NULL THEN
      IF NOT counting_private.member_has_location_assignment(p_session_id,v_member.id,p_shelf_location_id)
        OR NOT EXISTS (SELECT 1 FROM public.count_locations sh
          WHERE sh.id=p_shelf_location_id AND sh.project_id=v_session.project_id
            AND sh.location_type IN ('shelf','bin','rack')
            AND NOT EXISTS (SELECT 1 FROM public.count_locations ch
              WHERE ch.project_id=sh.project_id AND ch.parent_id=sh.id)) THEN
        RAISE EXCEPTION 'PRODUCT_SHELF_OUTSIDE_ASSIGNMENT_OR_NOT_LEAF';
      END IF;
      IF p_site_location_id IS NOT NULL
        AND NOT counting_private.is_location_descendant_or_self(p_shelf_location_id,p_site_location_id,v_session.project_id) THEN
        RAISE EXCEPTION 'PRODUCT_SHELF_NOT_UNDER_SITE';
      END IF;
      IF p_site_intake_id IS NOT NULL THEN RAISE EXCEPTION 'PENDING_SITE_SHELF_CONTEXT_MISMATCH'; END IF;
    ELSE
      IF NOT EXISTS (SELECT 1 FROM public.count_pending_intakes i
        WHERE i.id=p_shelf_intake_id AND i.project_id=v_session.project_id
          AND i.session_id=p_session_id AND i.member_id=v_member.id AND i.scan_kind='shelf'
          AND ((p_site_location_id IS NOT NULL AND i.site_location_id=p_site_location_id)
            OR (p_site_intake_id IS NOT NULL AND i.site_intake_id=p_site_intake_id))) THEN
        RAISE EXCEPTION 'PENDING_SHELF_CONTEXT_NOT_FOUND';
      END IF;
    END IF;
    IF p_product_id IS NOT NULL THEN
      IF NOT EXISTS (SELECT 1 FROM public.count_products p
        WHERE p.id=p_product_id AND p.project_id=v_session.project_id AND p.is_active) THEN
        RAISE EXCEPTION 'PRODUCT_NOT_ACTIVE_IN_PROJECT';
      END IF;
      IF counting_private.unit_factor_to_base(p_product_id,btrim(p_unit)) IS NULL THEN
        RAISE EXCEPTION 'UNIT_NOT_ALLOWED_FOR_PRODUCT';
      END IF;
    END IF;
    IF p_site_parent_location_id IS NOT NULL THEN RAISE EXCEPTION 'INVALID_PRODUCT_SITE_PARENT'; END IF;
  END IF;

  INSERT INTO public.count_pending_intakes(
    id,project_id,session_id,member_id,device_id,client_event_id,scan_kind,scan_code,
    site_parent_location_id,site_location_id,site_intake_id,shelf_location_id,shelf_intake_id,
    product_id,quantity,unit,note,counted_at
  ) VALUES (
    p_intake_id,v_session.project_id,p_session_id,v_member.id,btrim(p_device_id),p_intake_id,
    p_scan_kind,btrim(p_scan_code),p_site_parent_location_id,p_site_location_id,p_site_intake_id,
    p_shelf_location_id,p_shelf_intake_id,p_product_id,p_quantity,nullif(btrim(p_unit),''),
    nullif(btrim(p_note),''),v_counted_at
  )
  ON CONFLICT(session_id,client_event_id) DO NOTHING
  RETURNING * INTO v_row;
  IF v_row.id IS NULL THEN
    SELECT * INTO v_row FROM public.count_pending_intakes
    WHERE session_id=p_session_id AND client_event_id=p_intake_id;
    IF NOT FOUND OR v_row.id IS DISTINCT FROM p_intake_id OR v_row.member_id IS DISTINCT FROM v_member.id
      OR v_row.scan_code IS DISTINCT FROM btrim(p_scan_code) OR v_row.scan_kind IS DISTINCT FROM p_scan_kind THEN
      RAISE EXCEPTION 'IDEMPOTENCY_KEY_REUSED_WITH_DIFFERENT_PAYLOAD';
    END IF;
  END IF;
  RETURN v_row;
END;
$function$

CREATE OR REPLACE FUNCTION public.count_resolve_location_barcode_alias(p_session_id uuid, p_barcode text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_session public.count_sessions;
  v_member public.count_members;
  v_location public.count_locations;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED'; END IF;
  IF nullif(btrim(p_barcode),'') IS NULL THEN RETURN NULL; END IF;
  SELECT * INTO v_session FROM public.count_sessions WHERE id=p_session_id AND status='active';
  IF NOT FOUND THEN RAISE EXCEPTION 'SESSION_NOT_ACTIVE'; END IF;
  SELECT * INTO v_member FROM public.count_members m
  WHERE m.project_id=v_session.project_id AND m.user_id=(SELECT auth.uid())
    AND m.status='active' AND counting_private.is_my_countflow_account_active()
    AND counting_private.has_project_permission(m.project_id,'count.entry.create')
  ORDER BY m.created_at,m.id LIMIT 1;
  IF NOT FOUND THEN RAISE EXCEPTION 'COUNTER_NOT_ACTIVE'; END IF;
  SELECT l.* INTO v_location FROM public.count_location_barcode_aliases a
  JOIN public.count_locations l ON l.id=a.location_id AND l.project_id=a.project_id
  WHERE a.project_id=v_session.project_id AND a.normalized_barcode=lower(btrim(p_barcode))
    AND counting_private.session_location_in_scope(p_session_id,l.id)
    AND EXISTS (SELECT 1 FROM public.count_assignments x
      WHERE x.session_id=p_session_id AND x.member_id=v_member.id
        AND x.status IN ('assigned','active')
        AND (x.location_id IS NULL
          OR counting_private.is_location_descendant_or_self(l.id,x.location_id,v_session.project_id)
          OR counting_private.is_location_descendant_or_self(x.location_id,l.id,v_session.project_id)))
  LIMIT 1;
  IF NOT FOUND THEN RETURN NULL; END IF;
  RETURN jsonb_build_object('id',v_location.id,'name',v_location.name,'code',v_location.code,
    'location_type',v_location.location_type,'parent_id',v_location.parent_id);
END;
$function$

CREATE OR REPLACE FUNCTION public.count_resolve_product_barcode_alias(p_session_id uuid, p_barcode text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_session public.count_sessions;
  v_member public.count_members;
  v_product public.count_products;
BEGIN
  IF (SELECT auth.uid()) IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED'; END IF;
  IF nullif(btrim(p_barcode),'') IS NULL THEN RETURN NULL; END IF;
  SELECT * INTO v_session FROM public.count_sessions WHERE id=p_session_id AND status='active';
  IF NOT FOUND THEN RAISE EXCEPTION 'SESSION_NOT_ACTIVE'; END IF;
  SELECT * INTO v_member FROM public.count_members m
  WHERE m.project_id=v_session.project_id AND m.user_id=(SELECT auth.uid())
    AND m.status='active' AND counting_private.is_my_countflow_account_active()
    AND counting_private.has_project_permission(m.project_id,'count.entry.create')
  ORDER BY m.created_at,m.id LIMIT 1;
  IF NOT FOUND THEN RAISE EXCEPTION 'COUNTER_NOT_ACTIVE'; END IF;
  IF NOT EXISTS (SELECT 1 FROM public.count_assignments a
    WHERE a.session_id=p_session_id AND a.project_id=v_session.project_id
      AND a.member_id=v_member.id AND a.status IN ('assigned','active')) THEN
    RAISE EXCEPTION 'ASSIGNMENT_REQUIRED';
  END IF;
  SELECT p.* INTO v_product
  FROM public.count_product_barcode_aliases a
  JOIN public.count_products p ON p.id=a.product_id AND p.project_id=a.project_id
  WHERE a.project_id=v_session.project_id
    AND a.normalized_barcode=lower(btrim(p_barcode))
    AND p.is_active
  LIMIT 1;
  IF NOT FOUND THEN RETURN NULL; END IF;
  RETURN jsonb_build_object(
    'id',v_product.id,'sku',v_product.sku,'barcode',v_product.barcode,
    'name',v_product.name,'category',v_product.category,'base_unit',v_product.base_unit,
    'units',v_product.units,'image_url',v_product.image_url,
    'catalog_product_id',v_product.catalog_product_id
  );
END;
$function$

CREATE OR REPLACE FUNCTION public.count_resolve_pending_intake(p_intake_id uuid, p_resolved_location_id uuid DEFAULT NULL::uuid, p_resolved_product_id uuid DEFAULT NULL::uuid, p_new_location jsonb DEFAULT NULL::jsonb, p_new_product jsonb DEFAULT NULL::jsonb, p_resolution_note text DEFAULT NULL::text, p_approved_unit text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_user uuid := (SELECT auth.uid());
  v_intake public.count_pending_intakes;
  v_session public.count_sessions;
  v_project public.count_projects;
  v_prior public.count_pending_intake_resolutions;
  v_site_id uuid;
  v_shelf_id uuid;
  v_location_id uuid;
  v_location_parent_id uuid;
  v_location public.count_locations;
  v_product_id uuid;
  v_client_product_id uuid;
  v_product public.count_products;
  v_catalog public.count_catalog_products;
  v_entry public.count_entries;
  v_new_name text;
  v_new_unit text;
  v_new_category text;
  v_location_name text;
  v_location_type text;
  v_identity jsonb;
  v_note text;
  v_approved_unit text;
BEGIN
  IF v_user IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED'; END IF;
  SELECT * INTO v_intake FROM public.count_pending_intakes WHERE id=p_intake_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'PENDING_INTAKE_NOT_FOUND'; END IF;
  IF NOT (
    counting_private.is_platform_owner()
    OR counting_private.has_project_permission(v_intake.project_id,'count.pending.resolve')
    OR counting_private.has_project_permission(v_intake.project_id,'operation.manage')
    OR counting_private.has_project_permission(v_intake.project_id,'team.manage')
  ) THEN RAISE EXCEPTION 'PENDING_INTAKE_RESOLVE_PERMISSION_REQUIRED'; END IF;

  SELECT * INTO v_prior FROM public.count_pending_intake_resolutions WHERE intake_id=v_intake.id;
  IF FOUND THEN
    RETURN jsonb_build_object('status','already_resolved','intake_id',v_intake.id,
      'resolved_location_id',v_prior.resolved_location_id,'resolved_product_id',v_prior.resolved_product_id,
      'count_entry_id',v_prior.count_entry_id,'approved_unit',v_prior.approved_unit,'resolved_at',v_prior.resolved_at);
  END IF;
  SELECT * INTO v_session FROM public.count_sessions
  WHERE id=v_intake.session_id AND project_id=v_intake.project_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'SESSION_NOT_FOUND'; END IF;
  SELECT * INTO v_project FROM public.count_projects WHERE id=v_intake.project_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'PROJECT_NOT_FOUND'; END IF;

  IF v_intake.scan_kind IN ('site','shelf') THEN
    IF p_resolved_product_id IS NOT NULL OR p_new_product IS NOT NULL THEN
      RAISE EXCEPTION 'LOCATION_INTAKE_CANNOT_RESOLVE_TO_PRODUCT';
    END IF;
    IF v_intake.scan_kind='site' THEN
      IF v_intake.site_parent_location_id IS NOT NULL
        AND NOT counting_private.session_location_in_scope(v_intake.session_id,v_intake.site_parent_location_id) THEN
        RAISE EXCEPTION 'SITE_PARENT_OUTSIDE_SESSION_SCOPE';
      END IF;
      IF p_resolved_location_id IS NOT NULL THEN
        SELECT * INTO v_location FROM public.count_locations l
        WHERE l.id=p_resolved_location_id AND l.project_id=v_intake.project_id
          AND l.location_type IN ('site','branch','store','warehouse');
        IF NOT FOUND THEN RAISE EXCEPTION 'RESOLVED_SITE_NOT_FOUND_OR_INVALID_TYPE'; END IF;
        IF v_intake.site_parent_location_id IS NOT NULL
          AND NOT counting_private.is_location_descendant_or_self(v_location.id,v_intake.site_parent_location_id,v_intake.project_id) THEN
          RAISE EXCEPTION 'RESOLVED_SITE_OUTSIDE_CAPTURED_PARENT';
        END IF;
        v_location_id:=v_location.id;
      ELSE
        v_location_name:=nullif(btrim(p_new_location->>'name'),'');
        v_location_type:=coalesce(nullif(btrim(p_new_location->>'location_type'),''),'store');
        IF jsonb_typeof(p_new_location)<>'object' OR v_location_name IS NULL OR length(v_location_name)>240
          OR v_location_type NOT IN ('site','branch','store','warehouse') THEN
          RAISE EXCEPTION 'NEW_SITE_NAME_AND_VALID_TYPE_REQUIRED';
        END IF;
        INSERT INTO public.count_locations(project_id,parent_id,location_type,code,name)
        VALUES(v_intake.project_id,v_intake.site_parent_location_id,v_location_type,v_intake.scan_code,v_location_name)
        RETURNING id INTO v_location_id;
      END IF;
    ELSE
      IF v_intake.site_location_id IS NOT NULL THEN
        v_site_id:=v_intake.site_location_id;
      ELSE
        SELECT r.resolved_location_id INTO v_site_id FROM public.count_pending_intake_resolutions r
        WHERE r.intake_id=v_intake.site_intake_id AND r.project_id=v_intake.project_id;
      END IF;
      IF v_site_id IS NULL OR NOT EXISTS (SELECT 1 FROM public.count_locations l
        WHERE l.id=v_site_id AND l.project_id=v_intake.project_id
          AND l.location_type IN ('site','branch','store','warehouse')) THEN
        RAISE EXCEPTION 'PENDING_SITE_MUST_BE_RESOLVED_FIRST';
      END IF;
      IF p_resolved_location_id IS NOT NULL THEN
        SELECT * INTO v_location FROM public.count_locations l
        WHERE l.id=p_resolved_location_id AND l.project_id=v_intake.project_id
          AND l.location_type IN ('shelf','bin','rack');
        IF NOT FOUND OR NOT counting_private.is_location_descendant_or_self(v_location.id,v_site_id,v_intake.project_id) THEN
          RAISE EXCEPTION 'RESOLVED_SHELF_NOT_FOUND_OR_NOT_UNDER_SITE';
        END IF;
        IF EXISTS (SELECT 1 FROM public.count_locations ch
          WHERE ch.project_id=v_intake.project_id AND ch.parent_id=v_location.id) THEN
          RAISE EXCEPTION 'RESOLVED_SHELF_MUST_BE_LEAF';
        END IF;
        v_location_id:=v_location.id;
      ELSE
        v_location_name:=nullif(btrim(p_new_location->>'name'),'');
        v_location_type:=coalesce(nullif(btrim(p_new_location->>'location_type'),''),'shelf');
        IF jsonb_typeof(p_new_location)<>'object' OR v_location_name IS NULL OR length(v_location_name)>240
          OR v_location_type NOT IN ('shelf','bin','rack') THEN
          RAISE EXCEPTION 'NEW_SHELF_NAME_AND_VALID_TYPE_REQUIRED';
        END IF;
        v_location_parent_id:=coalesce(
          nullif(btrim(p_new_location->>'parent_location_id'),'')::uuid,
          v_site_id
        );
        IF NOT EXISTS (SELECT 1 FROM public.count_locations parent
          WHERE parent.id=v_location_parent_id AND parent.project_id=v_intake.project_id
            AND counting_private.is_location_descendant_or_self(
              parent.id,v_site_id,v_intake.project_id)) THEN
          RAISE EXCEPTION 'NEW_SHELF_PARENT_OUTSIDE_RESOLVED_SITE';
        END IF;
        INSERT INTO public.count_locations(project_id,parent_id,location_type,code,name)
        VALUES(v_intake.project_id,v_location_parent_id,v_location_type,v_intake.scan_code,v_location_name)
        RETURNING id INTO v_location_id;
      END IF;
    END IF;
    IF NOT counting_private.member_has_location_assignment(v_intake.session_id,v_intake.member_id,v_location_id) THEN
      RAISE EXCEPTION 'PENDING_SHELF_RESOLVED_OUTSIDE_COUNTER_ASSIGNMENT';
    END IF;
    IF EXISTS (SELECT 1 FROM public.count_locations l
      WHERE l.project_id=v_intake.project_id AND lower(l.code)=lower(v_intake.scan_code)
        AND l.id<>v_location_id) THEN RAISE EXCEPTION 'LOCATION_BARCODE_ALREADY_USED'; END IF;
    IF EXISTS (SELECT 1 FROM public.count_location_barcode_aliases a
      WHERE a.project_id=v_intake.project_id AND a.normalized_barcode=lower(v_intake.scan_code)
        AND a.location_id<>v_location_id) THEN RAISE EXCEPTION 'LOCATION_BARCODE_ALIAS_CONFLICT'; END IF;
    INSERT INTO public.count_location_barcode_aliases(project_id,normalized_barcode,barcode,location_id,created_by)
    VALUES(v_intake.project_id,lower(v_intake.scan_code),v_intake.scan_code,v_location_id,v_user)
    ON CONFLICT(project_id,normalized_barcode) DO NOTHING;
    INSERT INTO public.count_pending_intake_resolutions(
      intake_id,project_id,session_id,resolved_location_id,resolved_by,resolution_note
    ) VALUES(v_intake.id,v_intake.project_id,v_intake.session_id,v_location_id,v_user,nullif(btrim(p_resolution_note),'')); 
    RETURN jsonb_build_object('status','resolved','intake_id',v_intake.id,'resolved_location_id',v_location_id);
  END IF;

  IF p_resolved_location_id IS NOT NULL OR p_new_location IS NOT NULL THEN
    RAISE EXCEPTION 'PRODUCT_INTAKE_CANNOT_RESOLVE_TO_LOCATION';
  END IF;
  IF v_intake.site_location_id IS NOT NULL THEN
    v_site_id:=v_intake.site_location_id;
  ELSE
    SELECT r.resolved_location_id INTO v_site_id FROM public.count_pending_intake_resolutions r
    WHERE r.intake_id=v_intake.site_intake_id AND r.project_id=v_intake.project_id;
  END IF;
  IF v_intake.shelf_location_id IS NOT NULL THEN
    v_shelf_id:=v_intake.shelf_location_id;
  ELSE
    SELECT r.resolved_location_id INTO v_shelf_id FROM public.count_pending_intake_resolutions r
    WHERE r.intake_id=v_intake.shelf_intake_id AND r.project_id=v_intake.project_id;
  END IF;
  IF v_site_id IS NULL OR v_shelf_id IS NULL THEN RAISE EXCEPTION 'PENDING_SITE_AND_SHELF_MUST_BE_RESOLVED_FIRST'; END IF;
  IF NOT counting_private.member_has_location_assignment(v_intake.session_id,v_intake.member_id,v_shelf_id) THEN
    RAISE EXCEPTION 'PENDING_PRODUCT_SHELF_OUTSIDE_COUNTER_ASSIGNMENT';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.count_locations sh
    WHERE sh.id=v_shelf_id AND sh.project_id=v_intake.project_id
      AND sh.location_type IN ('shelf','bin','rack')
      AND NOT EXISTS(SELECT 1 FROM public.count_locations ch
        WHERE ch.project_id=sh.project_id AND ch.parent_id=sh.id))
    OR NOT counting_private.is_location_descendant_or_self(v_shelf_id,v_site_id,v_intake.project_id) THEN
    RAISE EXCEPTION 'RESOLVED_PRODUCT_LOCATION_INVALID';
  END IF;
  IF v_session.status<>'active' THEN RAISE EXCEPTION 'SESSION_NOT_ACTIVE_REOPEN_BEFORE_PROMOTION'; END IF;

  IF p_new_product IS NOT NULL THEN
    IF v_intake.product_id IS NOT NULL OR p_resolved_product_id IS NOT NULL THEN RAISE EXCEPTION 'PRODUCT_ALREADY_SELECTED'; END IF;
    v_new_name:=nullif(btrim(p_new_product->>'name'),'');
    v_new_unit:=nullif(btrim(p_new_product->>'base_unit'),'');
    v_new_category:=nullif(btrim(p_new_product->>'category'),'');
    IF jsonb_typeof(p_new_product)<>'object' OR v_new_name IS NULL OR length(v_new_name)>240
      OR v_new_unit IS NULL OR length(v_new_unit)>40 THEN RAISE EXCEPTION 'NEW_PRODUCT_NAME_AND_BASE_UNIT_REQUIRED'; END IF;
    v_identity:=counting_private.resolve_item_identity(v_intake.scan_code,NULL,v_project.client_id,v_project.id,NULL,NULL);
    IF coalesce(v_identity->>'status','NOT_FOUND')<>'NOT_FOUND' THEN RAISE EXCEPTION 'BARCODE_ALREADY_EXISTS_LINK_EXISTING_PRODUCT'; END IF;
    INSERT INTO public.count_catalog_products(
      canonical_sku,barcode,name,category,base_unit,units,source_type,is_active,created_by,updated_by
    ) VALUES(NULL,v_intake.scan_code,v_new_name,v_new_category,v_new_unit,
      CASE WHEN jsonb_typeof(p_new_product->'units')='array' THEN p_new_product->'units' ELSE '[]'::jsonb END,
      'curated',true,v_user,v_user) RETURNING * INTO v_catalog;
    IF v_project.client_id IS NOT NULL THEN
      INSERT INTO public.count_client_products(client_id,catalog_product_id,is_active,created_by,updated_by)
      VALUES(v_project.client_id,v_catalog.id,true,v_user,v_user)
      ON CONFLICT(client_id,catalog_product_id) DO UPDATE
        SET is_active=true,updated_by=v_user,updated_at=now()
      RETURNING id INTO v_client_product_id;
    END IF;
    INSERT INTO public.count_products(
      project_id,catalog_product_id,client_product_id,sku,barcode,name,category,base_unit,units,is_active
    ) VALUES(v_project.id,v_catalog.id,v_client_product_id,v_catalog.canonical_sku,v_catalog.barcode,
      v_catalog.name,v_catalog.category,v_catalog.base_unit,v_catalog.units,true)
    RETURNING * INTO v_product;
    v_product_id:=v_product.id;
  ELSE
    IF p_resolved_product_id IS NOT NULL AND v_intake.product_id IS NOT NULL
      AND p_resolved_product_id<>v_intake.product_id THEN RAISE EXCEPTION 'CAPTURED_PRODUCT_CANNOT_BE_REPLACED'; END IF;
    v_product_id:=coalesce(p_resolved_product_id,v_intake.product_id);
    IF v_product_id IS NULL THEN RAISE EXCEPTION 'RESOLVED_PRODUCT_REQUIRED'; END IF;
    SELECT * INTO v_product FROM public.count_products p
    WHERE p.id=v_product_id AND p.project_id=v_intake.project_id AND p.is_active;
    IF NOT FOUND THEN RAISE EXCEPTION 'RESOLVED_PRODUCT_NOT_ACTIVE_IN_PROJECT'; END IF;
    IF v_product.catalog_product_id IS NOT NULL THEN
      SELECT * INTO v_catalog FROM public.count_catalog_products c WHERE c.id=v_product.catalog_product_id AND c.is_active;
      IF NOT FOUND THEN RAISE EXCEPTION 'PRODUCT_CATALOG_MASTER_NOT_FOUND'; END IF;
      v_identity:=counting_private.resolve_item_identity(v_intake.scan_code,NULL,v_project.client_id,v_project.id,NULL,NULL);
      IF v_identity->>'status' NOT IN ('NOT_FOUND','EXISTS') THEN RAISE EXCEPTION 'BARCODE_IDENTITY_CONFLICT'; END IF;
      IF v_identity->>'status'='EXISTS'
        AND (v_identity->>'catalog_product_id')::uuid IS DISTINCT FROM v_catalog.id THEN
        RAISE EXCEPTION 'BARCODE_ALREADY_LINKED_TO_ANOTHER_PRODUCT';
      END IF;
      IF NOT EXISTS (SELECT 1 FROM public.count_catalog_product_identifiers i
        WHERE i.catalog_product_id=v_catalog.id AND i.identifier_type IN ('barcode','gtin','ean','upc')
          AND lower(coalesce(i.normalized_value,i.identifier_value))=lower(v_intake.scan_code)) THEN
        INSERT INTO public.count_catalog_product_identifiers(
          catalog_product_id,identifier_type,identifier_value,normalized_value,source
        ) VALUES(v_catalog.id,'barcode',v_intake.scan_code,lower(v_intake.scan_code),'platform')
        ON CONFLICT DO NOTHING;
      END IF;
    ELSE
      IF EXISTS (SELECT 1 FROM public.count_products other
        WHERE other.project_id=v_intake.project_id AND other.id<>v_product.id
          AND lower(btrim(other.barcode))=lower(v_intake.scan_code)) THEN
        RAISE EXCEPTION 'BARCODE_ALREADY_LINKED_TO_ANOTHER_PROJECT_PRODUCT';
      END IF;
    END IF;
  END IF;

  IF EXISTS (SELECT 1 FROM public.count_products other
    WHERE other.project_id=v_intake.project_id AND other.id<>v_product.id
      AND lower(btrim(other.barcode))=lower(v_intake.scan_code)) THEN
    RAISE EXCEPTION 'BARCODE_ALREADY_LINKED_TO_ANOTHER_PROJECT_PRODUCT';
  END IF;
  IF EXISTS (SELECT 1 FROM public.count_product_barcode_aliases a
    WHERE a.project_id=v_intake.project_id AND a.normalized_barcode=lower(v_intake.scan_code)
      AND a.product_id<>v_product.id) THEN
    RAISE EXCEPTION 'PROJECT_PRODUCT_BARCODE_ALIAS_CONFLICT';
  END IF;
  INSERT INTO public.count_product_barcode_aliases(
    project_id,normalized_barcode,barcode,product_id,created_by
  ) VALUES(v_intake.project_id,lower(v_intake.scan_code),v_intake.scan_code,v_product.id,v_user)
  ON CONFLICT(project_id,normalized_barcode) DO NOTHING;

  v_approved_unit:=coalesce(nullif(btrim(p_approved_unit),''),v_intake.unit);
  IF v_approved_unit IS NULL OR length(v_approved_unit)>40 THEN
    RAISE EXCEPTION 'APPROVED_UNIT_REQUIRED';
  END IF;
  IF NOT (v_product.base_unit=v_approved_unit OR EXISTS (
    SELECT 1 FROM jsonb_array_elements(CASE WHEN jsonb_typeof(v_product.units)='array'
      THEN v_product.units ELSE '[]'::jsonb END) u(value)
    WHERE coalesce(u.value->>'name',u.value#>>'{}')=v_approved_unit
  )) THEN RAISE EXCEPTION 'UNIT_NOT_ALLOWED_FOR_RESOLVED_PRODUCT'; END IF;
  v_note:=concat_ws(' · ',nullif(v_intake.note,''),'اعتماد سجل ميداني مجهول: '||v_intake.id::text);
  SELECT * INTO v_entry FROM public.count_entries e
  WHERE e.session_id=v_intake.session_id AND e.client_event_id=v_intake.client_event_id;
  IF FOUND THEN
    IF v_entry.project_id IS DISTINCT FROM v_intake.project_id
      OR v_entry.member_id IS DISTINCT FROM v_intake.member_id
      OR v_entry.product_id IS DISTINCT FROM v_product_id
      OR v_entry.location_id IS DISTINCT FROM v_shelf_id
      OR v_entry.quantity IS DISTINCT FROM v_intake.quantity
      OR v_entry.unit IS DISTINCT FROM v_intake.unit
      OR v_entry.scan_code IS DISTINCT FROM v_intake.scan_code
      OR v_entry.device_id IS DISTINCT FROM v_intake.device_id THEN
      RAISE EXCEPTION 'PENDING_INTAKE_APPROVAL_IDEMPOTENCY_CONFLICT';
    END IF;
  ELSE
    INSERT INTO public.count_entries(
      session_id,project_id,product_id,location_id,member_id,client_event_id,
      quantity,unit,scan_code,device_id,note,counted_at
    ) VALUES (
      v_intake.session_id,v_intake.project_id,v_product_id,v_shelf_id,v_intake.member_id,
      v_intake.client_event_id,v_intake.quantity,v_approved_unit,v_intake.scan_code,
      v_intake.device_id,v_note,v_intake.counted_at
    ) RETURNING * INTO v_entry;
  END IF;
  INSERT INTO public.count_pending_intake_resolutions(
    intake_id,project_id,session_id,resolved_location_id,resolved_product_id,count_entry_id,
    resolved_by,resolution_note,approved_unit
  ) VALUES(v_intake.id,v_intake.project_id,v_intake.session_id,v_shelf_id,v_product_id,v_entry.id,
    v_user,nullif(btrim(p_resolution_note),''),v_approved_unit);
  RETURN jsonb_build_object('status','resolved','intake_id',v_intake.id,
    'resolved_product_id',v_product_id,'resolved_location_id',v_shelf_id,'count_entry_id',v_entry.id);
END;
$function$

CREATE OR REPLACE FUNCTION counting_private.guard_session_lifecycle()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_latest public.count_reconciliation_runs;
  v_current_entries bigint;
  v_open_tasks bigint;
  v_critical_alerts bigint;
  v_uncovered_products bigint;
  v_unresolved_intakes bigint;
  v_internal boolean:=coalesce(current_setting('countflow.queue_barrier_internal',true),'')='on';
BEGIN
  IF TG_OP='INSERT' THEN
    IF NEW.status<>'planned' OR NEW.started_at IS NOT NULL OR NEW.closed_at IS NOT NULL THEN
      RAISE EXCEPTION 'SESSION_MUST_BE_CREATED_AS_PLANNED';
    END IF;
    NEW.sync_barrier_version:=1;
    NEW.queue_barrier_action:=NULL;
    NEW.queue_barrier_run_id:=NULL;
    NEW.queue_barrier_requested_at:=NULL;
    RETURN NEW;
  END IF;

  IF NEW.started_at IS DISTINCT FROM OLD.started_at
     OR NEW.closed_at IS DISTINCT FROM OLD.closed_at THEN
    IF NEW.status IS NOT DISTINCT FROM OLD.status THEN
      RAISE EXCEPTION 'SESSION_LIFECYCLE_TIMESTAMPS_ARE_SERVER_MANAGED';
    END IF;
  END IF;

  IF NOT v_internal AND (
    NEW.queue_barrier_action IS DISTINCT FROM OLD.queue_barrier_action
    OR NEW.queue_barrier_run_id IS DISTINCT FROM OLD.queue_barrier_run_id
    OR NEW.queue_barrier_requested_at IS DISTINCT FROM OLD.queue_barrier_requested_at
  ) THEN
    RAISE EXCEPTION 'SESSION_QUEUE_BARRIER_FIELDS_ARE_SERVER_MANAGED';
  END IF;

  IF NEW.status IS NOT DISTINCT FROM OLD.status THEN
    IF NEW.sync_barrier_version IS DISTINCT FROM OLD.sync_barrier_version
       AND NOT (v_internal AND NEW.sync_barrier_version=OLD.sync_barrier_version+1) THEN
      RAISE EXCEPTION 'SESSION_SYNC_BARRIER_VERSION_IS_SERVER_MANAGED';
    END IF;
    RETURN NEW;
  END IF;

  IF OLD.queue_barrier_action='approve'
     AND NEW.status IS DISTINCT FROM OLD.status
     AND NOT (NEW.status='review'
       AND OLD.queue_barrier_run_id IS NOT NULL
       AND NEW.queue_barrier_action IS NULL
       AND NEW.queue_barrier_run_id IS NULL
       AND NEW.queue_barrier_requested_at IS NULL) THEN
    RAISE EXCEPTION 'SESSION_QUEUE_BARRIER_IN_PROGRESS';
  END IF;

  IF NEW.status<>'completed'
     AND NOT (NEW.status='review' AND OLD.queue_barrier_action='approve') THEN
    NEW.sync_barrier_version:=coalesce(OLD.sync_barrier_version,0)+1;
  END IF;

  IF OLD.status='planned' AND NEW.status='active' THEN
    NEW.started_at:=coalesce(OLD.started_at,now());
    NEW.closed_at:=NULL;
    RETURN NEW;
  ELSIF OLD.status='active' AND NEW.status='paused' THEN
    NEW.started_at:=OLD.started_at;
    NEW.closed_at:=NULL;
    RETURN NEW;
  ELSIF OLD.status='paused' AND NEW.status='active' THEN
    NEW.started_at:=OLD.started_at;
    NEW.closed_at:=NULL;
    RETURN NEW;
  ELSIF OLD.status IN ('active','paused') AND NEW.status='review' THEN
    SELECT count(*) INTO v_unresolved_intakes
    FROM public.count_pending_intakes i
    WHERE i.session_id=OLD.id
      AND NOT EXISTS (SELECT 1 FROM public.count_pending_intake_resolutions r WHERE r.intake_id=i.id);
    IF v_unresolved_intakes>0 THEN
      RAISE EXCEPTION 'SESSION_HAS_UNRESOLVED_PENDING_INTAKES:%',v_unresolved_intakes;
    END IF;
    IF NOT EXISTS (
      SELECT 1
      FROM public.count_reconciliation_runs r
      WHERE r.session_id=OLD.id
        AND r.status='approved'
        AND r.approved_at IS NOT NULL
        AND r.run_number=(SELECT max(x.run_number) FROM public.count_reconciliation_runs x WHERE x.session_id=OLD.id)
    ) THEN
      RAISE EXCEPTION 'SESSION_REVIEW_REQUIRES_LATEST_APPROVED_RECONCILIATION';
    END IF;
    NEW.started_at:=OLD.started_at;
    NEW.closed_at:=NULL;
    RETURN NEW;
  ELSIF OLD.status IN ('active','paused','review') AND NEW.status='completed' THEN
    SELECT count(*) INTO v_unresolved_intakes
    FROM public.count_pending_intakes i
    WHERE i.session_id=OLD.id
      AND NOT EXISTS (SELECT 1 FROM public.count_pending_intake_resolutions r WHERE r.intake_id=i.id);
    IF v_unresolved_intakes>0 THEN
      RAISE EXCEPTION 'SESSION_HAS_UNRESOLVED_PENDING_INTAKES:%',v_unresolved_intakes;
    END IF;
    SELECT * INTO v_latest
    FROM public.count_reconciliation_runs r
    WHERE r.session_id=OLD.id
    ORDER BY r.run_number DESC
    LIMIT 1;

    IF NOT FOUND OR v_latest.status<>'approved' OR v_latest.approved_at IS NULL THEN
      RAISE EXCEPTION 'SESSION_CLOSE_REQUIRES_LATEST_APPROVED_RECONCILIATION';
    END IF;
    SELECT count(*) INTO v_current_entries FROM public.count_entries e WHERE e.session_id=OLD.id;
    IF v_current_entries<>v_latest.entry_count_snapshot THEN
      RAISE EXCEPTION 'COUNT_DATA_CHANGED_AFTER_APPROVED_RECONCILIATION';
    END IF;
    IF v_latest.uncounted_rows>0 THEN RAISE EXCEPTION 'SESSION_HAS_UNCOUNTED_POSITIONS:%',v_latest.uncounted_rows; END IF;

    SELECT count(*) INTO v_open_tasks
    FROM public.count_recount_tasks t
    WHERE t.session_id=OLD.id AND t.status NOT IN ('reviewed','cancelled');
    IF v_open_tasks>0 THEN RAISE EXCEPTION 'SESSION_HAS_OPEN_RECOUNT_TASKS:%',v_open_tasks; END IF;

    SELECT count(*) INTO v_critical_alerts
    FROM public.count_alerts a
    WHERE a.session_id=OLD.id AND a.severity='critical' AND a.status IN ('open','acknowledged');
    IF v_critical_alerts>0 THEN RAISE EXCEPTION 'SESSION_HAS_UNRESOLVED_CRITICAL_ALERTS:%',v_critical_alerts; END IF;

    SELECT count(*) INTO v_uncovered_products
    FROM (
      SELECT DISTINCT r.product_id
      FROM public.count_import_rows r
      JOIN public.count_import_batches b ON b.id=r.batch_id
      WHERE b.session_id=OLD.id AND r.row_status='committed' AND r.product_id IS NOT NULL
    ) imported
    WHERE NOT EXISTS (
      SELECT 1
      FROM public.count_reconciliation_lines l
      WHERE l.run_id=v_latest.id AND l.product_id=imported.product_id AND l.counted_quantity IS NOT NULL
    );
    IF v_uncovered_products>0 THEN
      RAISE EXCEPTION 'SESSION_HAS_IMPORTED_PRODUCTS_WITHOUT_ANY_COUNT:%',v_uncovered_products;
    END IF;

    PERFORM counting_private.assert_session_device_queues_clear(OLD.id);
    NEW.started_at:=OLD.started_at;
    NEW.closed_at:=now();
    RETURN NEW;
  ELSE
    RAISE EXCEPTION 'INVALID_SESSION_STATUS_TRANSITION:%->%',OLD.status,NEW.status;
  END IF;
END;
$function$


GRANT EXECUTE ON FUNCTION public.count_submit_pending_intake(uuid,uuid,text,text,text,uuid,uuid,uuid,uuid,uuid,uuid,numeric,text,text,timestamptz) TO authenticated;
GRANT EXECUTE ON FUNCTION public.count_resolve_location_barcode_alias(uuid,text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.count_resolve_product_barcode_alias(uuid,text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.count_resolve_pending_intake(uuid,uuid,uuid,jsonb,jsonb,text,text) TO authenticated;
REVOKE ALL ON FUNCTION public.count_submit_pending_intake(uuid,uuid,text,text,text,uuid,uuid,uuid,uuid,uuid,uuid,numeric,text,text,timestamptz) FROM PUBLIC,anon;
REVOKE ALL ON FUNCTION public.count_resolve_location_barcode_alias(uuid,text) FROM PUBLIC,anon;
REVOKE ALL ON FUNCTION public.count_resolve_product_barcode_alias(uuid,text) FROM PUBLIC,anon;
REVOKE ALL ON FUNCTION public.count_resolve_pending_intake(uuid,uuid,uuid,jsonb,jsonb,text,text) FROM PUBLIC,anon;

-- The existing count_sessions lifecycle trigger continues to call the updated
-- counting_private.guard_session_lifecycle(). This snapshot does not create a second trigger.
