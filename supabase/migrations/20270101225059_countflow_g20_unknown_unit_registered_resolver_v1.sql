-- G20: link a raw unknown product only after the requested Admin unit exists.
CREATE OR REPLACE FUNCTION counting_private.resolve_count_entry_identifiers(p_entry_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_entry public.count_entries;
  v_location_id uuid;
  v_branch_id uuid;
  v_product_id uuid;
  v_requested_unit text;
  v_link_unit text;
BEGIN
  SELECT * INTO v_entry FROM public.count_entries WHERE id=p_entry_id;
  IF NOT FOUND THEN RETURN; END IF;

  IF v_entry.product_id IS NULL AND nullif(btrim(v_entry.raw_barcode),'') IS NOT NULL THEN
    SELECT p.id INTO v_product_id
    FROM public.count_products p
    WHERE p.project_id=v_entry.project_id AND p.is_active
      AND lower(btrim(p.barcode))=lower(btrim(v_entry.raw_barcode))
    ORDER BY p.created_at,p.id
    LIMIT 1;
    IF v_product_id IS NOT NULL THEN
      -- Do not infer an unknown unit as the product base unit. A later catalog
      -- registration can resolve it only when the exact requested unit is defined.
      v_link_unit := v_entry.unit;
      IF v_entry.unit='وحدة' THEN
        v_requested_unit := nullif(
          btrim(split_part(split_part(coalesce(v_entry.note,''),'الوحدة المطلوبة: ',2),chr(10),1)),
          ''
        );
        IF v_requested_unit IS NOT NULL
           AND v_requested_unit<>'وحدة'
           AND counting_private.unit_factor_to_base(v_product_id,v_requested_unit) IS NOT NULL THEN
          v_link_unit := v_requested_unit;
        ELSE
          v_link_unit := NULL;
        END IF;
      END IF;

      IF v_link_unit IS NOT NULL THEN
        BEGIN
          UPDATE public.count_entries SET product_id=v_product_id,unit=v_link_unit
          WHERE id=v_entry.id AND project_id=v_entry.project_id AND product_id IS NULL;
        EXCEPTION WHEN raise_exception THEN
          IF SQLERRM NOT LIKE 'UNIT_CONVERSION_REQUIRED:%'
             AND SQLERRM NOT LIKE 'QUANTITY_PRECISION_EXCEEDED:%' THEN RAISE; END IF;
        END;
      END IF;
    END IF;
  END IF;

  IF v_entry.branch_location_id IS NULL AND nullif(btrim(v_entry.raw_branch_barcode),'') IS NOT NULL THEN
    SELECT (array_agg(l.id ORDER BY l.id))[1] INTO v_branch_id
    FROM public.count_locations l
    WHERE l.project_id=v_entry.project_id
      AND l.location_type IN ('site','branch','store','warehouse','market','hypermarket')
      AND lower(btrim(l.code))=lower(btrim(v_entry.raw_branch_barcode))
      AND counting_private.session_location_in_scope(v_entry.session_id,l.id)
      AND EXISTS (
        SELECT 1 FROM public.count_assignments a
        WHERE a.project_id=v_entry.project_id
          AND a.session_id=v_entry.session_id
          AND a.member_id=v_entry.member_id
          AND a.status IN ('assigned','active','done')
          AND (a.location_id IS NULL OR counting_private.is_location_descendant_or_self(
            l.id,a.location_id,v_entry.project_id
          ))
      )
      AND (
        v_entry.location_id IS NULL
        OR counting_private.is_location_descendant_or_self(
          v_entry.location_id,l.id,v_entry.project_id
        )
      )
      AND (
        SELECT count(*) FROM public.count_locations m
        WHERE m.project_id=v_entry.project_id
          AND m.location_type IN ('site','branch','store','warehouse','market','hypermarket')
          AND lower(btrim(m.code))=lower(btrim(v_entry.raw_branch_barcode))
      )=1;

    IF v_branch_id IS NOT NULL THEN
      UPDATE public.count_entries SET branch_location_id=v_branch_id
      WHERE id=v_entry.id AND branch_location_id IS NULL;
    END IF;
  END IF;

  SELECT * INTO v_entry FROM public.count_entries WHERE id=p_entry_id;

  -- Never infer a different branch when the counter captured an explicit raw branch barcode.
  IF v_entry.branch_location_id IS NULL
    AND v_entry.location_id IS NOT NULL
    AND nullif(btrim(v_entry.raw_branch_barcode),'') IS NULL THEN
    WITH RECURSIVE ancestors AS (
      SELECT l.id,l.parent_id,l.location_type,0 AS depth
      FROM public.count_locations l
      WHERE l.id=v_entry.location_id AND l.project_id=v_entry.project_id
      UNION ALL
      SELECT p.id,p.parent_id,p.location_type,a.depth+1
      FROM ancestors a
      JOIN public.count_locations p ON p.id=a.parent_id AND p.project_id=v_entry.project_id
      WHERE a.depth<24
    )
    SELECT a.id INTO v_branch_id
    FROM ancestors a
    WHERE a.location_type IN ('site','branch','store','warehouse','market','hypermarket')
    ORDER BY a.depth
    LIMIT 1;
    IF v_branch_id IS NOT NULL
      AND counting_private.session_location_in_scope(v_entry.session_id,v_branch_id) THEN
      UPDATE public.count_entries SET branch_location_id=v_branch_id
      WHERE id=v_entry.id AND branch_location_id IS NULL;
    END IF;
  END IF;

  SELECT * INTO v_entry FROM public.count_entries WHERE id=p_entry_id;

  IF v_entry.location_id IS NULL AND nullif(btrim(v_entry.raw_shelf_barcode),'') IS NOT NULL
    AND (nullif(btrim(v_entry.raw_branch_barcode),'') IS NULL OR v_entry.branch_location_id IS NOT NULL) THEN
    SELECT (array_agg(l.id ORDER BY l.id))[1] INTO v_location_id
    FROM public.count_locations l
    WHERE l.project_id=v_entry.project_id
      AND l.location_type IN ('shelf','bin','rack')
      AND lower(btrim(l.code))=lower(btrim(v_entry.raw_shelf_barcode))
      AND NOT EXISTS (
        SELECT 1 FROM public.count_locations child
        WHERE child.project_id=l.project_id AND child.parent_id=l.id
      )
      AND counting_private.member_has_location_assignment(v_entry.session_id,v_entry.member_id,l.id)
      AND (
        v_entry.branch_location_id IS NULL
        OR counting_private.is_location_descendant_or_self(
          l.id,v_entry.branch_location_id,v_entry.project_id
        )
      )
      AND (
        SELECT count(*) FROM public.count_locations m
        WHERE m.project_id=v_entry.project_id
          AND m.location_type IN ('shelf','bin','rack')
          AND lower(btrim(m.code))=lower(btrim(v_entry.raw_shelf_barcode))
      )=1;

    IF v_location_id IS NOT NULL THEN
      UPDATE public.count_entries SET location_id=v_location_id
      WHERE id=v_entry.id AND location_id IS NULL;
    END IF;
  END IF;
END;
$function$

