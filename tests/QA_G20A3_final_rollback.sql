-- G20-A3-FINAL — Staging Counter test-data cleanup
-- Scope: project 5086b36c-ee5d-44ae-83e0-50b76c26029a / session
-- 53f08400-4f28-4b46-b767-ebf04eeeb58d / counter member
-- 4b13d8a1-2f12-4d62-ac8a-d94ff524561a.
-- Live setup: Store assignment d8bdfcc7-d364-49cd-a486-fbb0ee805e98;
-- temporary Warehouse assignment 3cd4cc2d-624e-4bd7-9321-71c6f684526d;
-- TEST-RACK-A3 c342be46-30c2-447f-b226-4816110f3d1b;
-- TEST-WH-RACK-A3 eb8dc8ca-b8d0-40c3-8294-a6a7e63f76ad.
-- Sample products were NOT inserted: the live catalog trigger returned
-- PLATFORM_OWNER_REQUIRED_TO_CREATE_ITEM_MASTER. Use the authorized Owner
-- Catalog workflow; do not bypass ensure_project_item_master().
--
-- ROLLBACK PREVIEW. Run as one transaction, inspect residual counts, ROLLBACK.
BEGIN;
DELETE FROM public.count_entries
WHERE project_id='5086b36c-ee5d-44ae-83e0-50b76c26029a'
  AND session_id='53f08400-4f28-4b46-b767-ebf04eeeb58d'
  AND (
    scan_code IN ('7290000000017','7290000000024')
    OR product_id IN (
      SELECT id FROM public.count_products
      WHERE project_id='5086b36c-ee5d-44ae-83e0-50b76c26029a'
        AND name IN ('TEST-PROD-1','TEST-PROD-2')
        AND barcode IN ('7290000000017','7290000000024')
    )
  );
DELETE FROM public.count_products
WHERE project_id='5086b36c-ee5d-44ae-83e0-50b76c26029a'
  AND name IN ('TEST-PROD-1','TEST-PROD-2')
  AND barcode IN ('7290000000017','7290000000024')
  AND sku IN ('TEST-SKU-1','TEST-SKU-2');
DELETE FROM public.count_locations
WHERE project_id='5086b36c-ee5d-44ae-83e0-50b76c26029a'
  AND (
    (id='c342be46-30c2-447f-b226-4816110f3d1b'
      AND parent_id='f48e83e1-27ff-485b-a903-16a7529c4e60'
      AND code='TEST-RACK-A3')
    OR
    (id='eb8dc8ca-b8d0-40c3-8294-a6a7e63f76ad'
      AND parent_id='07855f8b-2307-4a37-9375-616282585ad9'
      AND code='TEST-WH-RACK-A3')
  );
DELETE FROM public.count_assignments
WHERE id='3cd4cc2d-624e-4bd7-9321-71c6f684526d'
  AND project_id='5086b36c-ee5d-44ae-83e0-50b76c26029a'
  AND session_id='53f08400-4f28-4b46-b767-ebf04eeeb58d'
  AND member_id='4b13d8a1-2f12-4d62-ac8a-d94ff524561a'
  AND location_id='07855f8b-2307-4a37-9375-616282585ad9';
SELECT
 (SELECT count(*) FROM public.count_entries WHERE project_id='5086b36c-ee5d-44ae-83e0-50b76c26029a' AND session_id='53f08400-4f28-4b46-b767-ebf04eeeb58d' AND scan_code IN ('7290000000017','7290000000024')) AS qa_entries_remaining,
 (SELECT count(*) FROM public.count_products WHERE project_id='5086b36c-ee5d-44ae-83e0-50b76c26029a' AND name IN ('TEST-PROD-1','TEST-PROD-2') AND barcode IN ('7290000000017','7290000000024')) AS qa_products_remaining,
 (SELECT count(*) FROM public.count_locations WHERE id IN ('c342be46-30c2-447f-b226-4816110f3d1b','eb8dc8ca-b8d0-40c3-8294-a6a7e63f76ad')) AS qa_racks_remaining,
 (SELECT count(*) FROM public.count_assignments WHERE id='3cd4cc2d-624e-4bd7-9321-71c6f684526d') AS temporary_warehouse_assignment_remaining,
 (SELECT count(*) FROM public.count_assignments WHERE id='d8bdfcc7-d364-49cd-a486-fbb0ee805e98' AND location_id='f48e83e1-27ff-485b-a903-16a7529c4e60') AS permanent_store_assignment_preserved;
ROLLBACK;
-- To clean live data after test: run the same DELETE statements in a separate
-- transaction ending COMMIT, then rerun the residual SELECTs without rollback.
-- Keep Store assignment d8bdfcc7... assigned to f48e83e1...
