-- Owner-only editor for operation-scoped purchase-cost snapshots.
-- Direct table DML remains revoked; all writes pass through this validated RPC.

CREATE OR REPLACE FUNCTION counting_private.upsert_session_product_cost_v1(
  p_session_id uuid,p_product_id uuid,p_purchase_unit_cost numeric,p_currency_code text,
  p_purchase_unit text,p_unit_factor_to_base numeric,p_source_type text,p_source_reference text,
  p_source_date date,p_clear boolean DEFAULT false
)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path TO ''
AS $function$
DECLARE
  v_actor uuid := (SELECT auth.uid());
  v_session public.count_sessions%ROWTYPE;
  v_product_project_id uuid;
  v_expected_factor numeric;
  v_cost_id uuid;
  v_currency text;
  v_purchase_unit text;
  v_source_type text;
  v_source_reference text;
BEGIN
  IF v_actor IS NULL OR NOT counting_private.is_platform_owner() THEN RAISE EXCEPTION 'PLATFORM_OWNER_REQUIRED'; END IF;
  IF p_session_id IS NULL OR p_product_id IS NULL THEN RAISE EXCEPTION 'COST_SESSION_AND_PRODUCT_REQUIRED'; END IF;
  SELECT s.* INTO v_session FROM public.count_sessions s WHERE s.id=p_session_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'COST_SESSION_NOT_FOUND'; END IF;
  IF v_session.status <> 'planned' THEN RAISE EXCEPTION 'COST_SNAPSHOT_LOCKED_AFTER_COUNTING_STARTS'; END IF;
  SELECT p.project_id INTO v_product_project_id FROM public.count_products p WHERE p.id=p_product_id FOR UPDATE;
  IF NOT FOUND OR v_product_project_id IS DISTINCT FROM v_session.project_id THEN RAISE EXCEPTION 'COST_PRODUCT_OUTSIDE_SESSION_PROJECT'; END IF;

  IF coalesce(p_clear,false) THEN
    UPDATE public.count_session_product_costs c
       SET purchase_unit_cost=NULL,currency_code=NULL,purchase_unit=NULL,unit_factor_to_base=NULL,
           source_type=NULL,source_reference=NULL,source_date=NULL,source_batch_id=NULL,
           warning_codes=ARRAY[]::text[],updated_by=v_actor,updated_at=now()
     WHERE c.session_id=p_session_id AND c.product_id=p_product_id AND c.project_id=v_session.project_id
    RETURNING c.id INTO v_cost_id;
    RETURN jsonb_build_object('status','CLEARED','cost_id',v_cost_id,'changed',v_cost_id IS NOT NULL);
  END IF;

  IF p_purchase_unit_cost IS NULL OR p_purchase_unit_cost<0 OR p_purchase_unit_cost>1000000000000000
     OR p_purchase_unit_cost='NaN'::numeric OR p_purchase_unit_cost='Infinity'::numeric OR p_purchase_unit_cost='-Infinity'::numeric
    THEN RAISE EXCEPTION 'INVALID_PURCHASE_UNIT_COST'; END IF;
  v_currency:=upper(nullif(btrim(p_currency_code),''));
  IF v_currency IS NULL OR v_currency !~ '^[A-Z]{3,8}$' THEN RAISE EXCEPTION 'INVALID_COST_CURRENCY'; END IF;
  v_purchase_unit:=nullif(btrim(p_purchase_unit),'');
  IF v_purchase_unit IS NULL OR length(v_purchase_unit)>40 THEN RAISE EXCEPTION 'INVALID_PURCHASE_UNIT'; END IF;
  IF p_unit_factor_to_base IS NULL OR p_unit_factor_to_base<=0 OR p_unit_factor_to_base>1000000000 THEN RAISE EXCEPTION 'INVALID_PURCHASE_UNIT_FACTOR'; END IF;
  v_expected_factor:=counting_private.unit_factor_to_base(p_product_id,v_purchase_unit);
  IF v_expected_factor IS NULL OR round(v_expected_factor,6)<>round(p_unit_factor_to_base,6) THEN RAISE EXCEPTION 'PURCHASE_UNIT_FACTOR_MISMATCH'; END IF;
  v_source_type:=nullif(btrim(p_source_type),'');
  IF v_source_type IS NULL OR length(v_source_type)>80 THEN RAISE EXCEPTION 'COST_SOURCE_TYPE_REQUIRED'; END IF;
  v_source_reference:=nullif(btrim(p_source_reference),'');
  IF v_source_reference IS NOT NULL AND length(v_source_reference)>240 THEN RAISE EXCEPTION 'COST_SOURCE_REFERENCE_TOO_LONG'; END IF;

  INSERT INTO public.count_session_product_costs(
    project_id,session_id,product_id,purchase_unit_cost,currency_code,purchase_unit,
    unit_factor_to_base,source_type,source_reference,source_date,source_batch_id,warning_codes,created_by,updated_by
  ) VALUES(
    v_session.project_id,p_session_id,p_product_id,p_purchase_unit_cost,v_currency,v_purchase_unit,
    p_unit_factor_to_base,v_source_type,v_source_reference,p_source_date,NULL,ARRAY[]::text[],v_actor,v_actor
  )
  ON CONFLICT(session_id,product_id) DO UPDATE SET
    purchase_unit_cost=EXCLUDED.purchase_unit_cost,currency_code=EXCLUDED.currency_code,purchase_unit=EXCLUDED.purchase_unit,
    unit_factor_to_base=EXCLUDED.unit_factor_to_base,source_type=EXCLUDED.source_type,source_reference=EXCLUDED.source_reference,
    source_date=EXCLUDED.source_date,source_batch_id=NULL,warning_codes=ARRAY[]::text[],updated_by=v_actor,updated_at=now()
  RETURNING id INTO v_cost_id;
  RETURN jsonb_build_object('status','SAVED','cost_id',v_cost_id,'session_id',p_session_id,'product_id',p_product_id);
END;
$function$;

REVOKE ALL ON FUNCTION counting_private.upsert_session_product_cost_v1(uuid,uuid,numeric,text,text,numeric,text,text,date,boolean) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION counting_private.upsert_session_product_cost_v1(uuid,uuid,numeric,text,text,numeric,text,text,date,boolean) TO authenticated;

CREATE OR REPLACE FUNCTION public.count_upsert_session_product_cost_v1(
  p_session_id uuid,p_product_id uuid,p_purchase_unit_cost numeric,p_currency_code text,
  p_purchase_unit text,p_unit_factor_to_base numeric,p_source_type text,p_source_reference text,
  p_source_date date,p_clear boolean DEFAULT false
)
RETURNS jsonb LANGUAGE sql SECURITY INVOKER SET search_path TO ''
AS $function$
  SELECT counting_private.upsert_session_product_cost_v1(
    p_session_id,p_product_id,p_purchase_unit_cost,p_currency_code,p_purchase_unit,
    p_unit_factor_to_base,p_source_type,p_source_reference,p_source_date,p_clear
  );
$function$;

REVOKE ALL ON FUNCTION public.count_upsert_session_product_cost_v1(uuid,uuid,numeric,text,text,numeric,text,text,date,boolean) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.count_upsert_session_product_cost_v1(uuid,uuid,numeric,text,text,numeric,text,text,date,boolean) TO authenticated;
COMMENT ON FUNCTION public.count_upsert_session_product_cost_v1(uuid,uuid,numeric,text,text,numeric,text,text,date,boolean)
IS 'Owner-only audited cost snapshot editor for a planned CountFlow operation; preserves the private table write boundary.';
