# Count-entry insert and auto-link — live Staging SQL
Project: `hfzznsiprnwkpayskzhu`.

## public.count_record_entry(p_session_id uuid, p_product_id uuid, p_location_id uuid, p_quantity numeric, p_unit text, p_client_event_id uuid, p_scan_code text, p_device_id text, p_note text)
Live Staging definition. Line numbers are relative to `pg_get_functiondef` output.

```sql
-- 18:   SELECT * INTO v_member
-- 19:   FROM public.count_members
-- 20:   WHERE project_id=v_session.project_id
-- 21:     AND user_id=(SELECT auth.uid())
-- 22:     AND status='active'
-- 23:     AND counting_private.is_my_countflow_account_active()
-- 24:     AND counting_private.has_project_permission(project_id,'count.entry.create')
-- 25:   ORDER BY created_at,id
-- 26:   LIMIT 1;
-- 27:   IF NOT FOUND THEN RAISE EXCEPTION 'COUNTER_NOT_ACTIVE'; END IF;
-- [omitted range]
-- 97:   IF NOT counting_private.member_has_location_assignment(
-- 98:     p_session_id,v_member.id,p_location_id
-- 99:   ) THEN RAISE EXCEPTION 'LOCATION_NOT_ASSIGNED'; END IF;
-- 100: 
-- 101:   INSERT INTO public.count_entries(
-- 102:     session_id,project_id,product_id,location_id,member_id,client_event_id,
-- 103:     quantity,unit,scan_code,device_id,note
-- 104:   )
-- 105:   VALUES(
-- 106:     p_session_id,v_session.project_id,p_product_id,p_location_id,v_member.id,p_client_event_id,
-- 107:     p_quantity,v_unit,p_scan_code,p_device_id,p_note
-- 108:   )
-- 109:   ON CONFLICT(session_id,client_event_id) DO NOTHING
-- 110:   RETURNING * INTO v_entry;
-- 111: 
-- 112:   IF v_entry.id IS NULL THEN
-- 113:     SELECT * INTO v_entry
-- 114:     FROM public.count_entries
-- 115:     WHERE session_id=p_session_id
-- 116:       AND client_event_id=p_client_event_id;
-- 117:     IF NOT FOUND THEN RAISE EXCEPTION 'IDEMPOTENCY_CONFLICT_NOT_VISIBLE'; END IF;
-- 118: 
-- 119:     IF v_entry.member_id IS DISTINCT FROM v_member.id
-- 120:       OR v_entry.product_id IS DISTINCT FROM p_product_id
-- 121:       OR v_entry.location_id IS DISTINCT FROM p_location_id
-- 122:       OR v_entry.quantity IS DISTINCT FROM p_quantity
-- 123:       OR v_entry.unit IS DISTINCT FROM v_unit
-- 124:       OR v_entry.scan_code IS DISTINCT FROM p_scan_code
-- 125:       OR v_entry.device_id IS DISTINCT FROM p_device_id
-- 126:       OR v_entry.note IS DISTINCT FROM p_note THEN
-- 127:       RAISE EXCEPTION 'IDEMPOTENCY_KEY_REUSED_WITH_DIFFERENT_PAYLOAD';
-- 128:     END IF;
-- 129:   END IF;
-- 130:   RETURN v_entry;
```

## counting_private.resolve_count_entry_identifiers(p_entry_id uuid)
Live Staging definition. Line numbers are relative to `pg_get_functiondef` output.

```sql
-- 16:   IF v_entry.product_id IS NULL AND nullif(btrim(v_entry.raw_barcode),'') IS NOT NULL THEN
-- 17:     SELECT p.id INTO v_product_id
-- 18:     FROM public.count_products p
-- 19:     WHERE p.project_id=v_entry.project_id AND p.is_active
-- 20:       AND lower(btrim(p.barcode))=lower(btrim(v_entry.raw_barcode))
-- 21:     ORDER BY p.created_at,p.id
-- 22:     LIMIT 1;
-- 23:     IF v_product_id IS NOT NULL THEN
-- 24:       BEGIN
-- 25:         UPDATE public.count_entries SET product_id=v_product_id
-- 26:         WHERE id=v_entry.id AND project_id=v_entry.project_id AND product_id IS NULL;
-- 27:       EXCEPTION WHEN raise_exception THEN
-- 28:         IF SQLERRM NOT LIKE 'UNIT_CONVERSION_REQUIRED:%'
-- 29:            AND SQLERRM NOT LIKE 'QUANTITY_PRECISION_EXCEEDED:%' THEN RAISE; END IF;
-- 30:       END;
-- 31:     END IF;
-- 32:   END IF;
-- [omitted range]
-- 64:     IF v_branch_id IS NOT NULL THEN
-- 65:       UPDATE public.count_entries SET branch_location_id=v_branch_id
-- 66:       WHERE id=v_entry.id AND branch_location_id IS NULL;
-- 67:     END IF;
-- [omitted range]
-- 91:     IF v_branch_id IS NOT NULL
-- 92:       AND counting_private.session_location_in_scope(v_entry.session_id,v_branch_id) THEN
-- 93:       UPDATE public.count_entries SET branch_location_id=v_branch_id
-- 94:       WHERE id=v_entry.id AND branch_location_id IS NULL;
-- 95:     END IF;
-- 96:   END IF;
-- 97: 
-- 98:   SELECT * INTO v_entry FROM public.count_entries WHERE id=p_entry_id;
-- 99: 
-- 100:   IF v_entry.location_id IS NULL AND nullif(btrim(v_entry.raw_shelf_barcode),'') IS NOT NULL
-- 101:     AND (nullif(btrim(v_entry.raw_branch_barcode),'') IS NULL OR v_entry.branch_location_id IS NOT NULL) THEN
-- 102:     SELECT (array_agg(l.id ORDER BY l.id))[1] INTO v_location_id
-- 103:     FROM public.count_locations l
-- 104:     WHERE l.project_id=v_entry.project_id
-- 105:       AND l.location_type IN ('shelf','bin','rack')
-- 106:       AND lower(btrim(l.code))=lower(btrim(v_entry.raw_shelf_barcode))
-- 107:       AND NOT EXISTS (
-- 108:         SELECT 1 FROM public.count_locations child
-- 109:         WHERE child.project_id=l.project_id AND child.parent_id=l.id
-- 110:       )
-- 111:       AND counting_private.member_has_location_assignment(v_entry.session_id,v_entry.member_id,l.id)
-- 112:       AND (
-- 113:         v_entry.branch_location_id IS NULL
-- 114:         OR counting_private.is_location_descendant_or_self(
-- 115:           l.id,v_entry.branch_location_id,v_entry.project_id
-- 116:         )
-- 117:       )
-- 118:       AND (
-- 119:         SELECT count(*) FROM public.count_locations m
-- 120:         WHERE m.project_id=v_entry.project_id
-- 121:           AND m.location_type IN ('shelf','bin','rack')
-- 122:           AND lower(btrim(m.code))=lower(btrim(v_entry.raw_shelf_barcode))
-- 123:       )=1;
-- 124: 
-- 125:     IF v_location_id IS NOT NULL THEN
-- 126:       UPDATE public.count_entries SET location_id=v_location_id
-- 127:       WHERE id=v_entry.id AND location_id IS NULL;
```

