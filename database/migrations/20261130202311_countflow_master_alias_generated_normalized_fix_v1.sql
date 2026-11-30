
CREATE OR REPLACE FUNCTION counting_private.sync_item_identity_aliases()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_code text;
BEGIN
  IF TG_TABLE_NAME<>'count_catalog_products' THEN RETURN NEW; END IF;

  FOR v_code IN
    SELECT DISTINCT btrim(code)
    FROM (
      SELECT nullif(NEW.barcode,'') AS code
      UNION ALL
      SELECT nullif(value->>'barcode','')
      FROM jsonb_array_elements(coalesce(NEW.units,'[]'::jsonb)) AS x(value)
      WHERE jsonb_typeof(value)='object'
    ) s
    WHERE code IS NOT NULL AND length(btrim(code)) BETWEEN 1 AND 100
  LOOP
    INSERT INTO public.count_catalog_product_identifiers(
      catalog_product_id,identifier_type,identifier_value,source
    )
    VALUES(NEW.id,'barcode',v_code,'platform')
    ON CONFLICT DO NOTHING;
  END LOOP;
  RETURN NEW;
END;
$function$;

REVOKE ALL ON FUNCTION counting_private.sync_item_identity_aliases() FROM PUBLIC,anon,authenticated;
