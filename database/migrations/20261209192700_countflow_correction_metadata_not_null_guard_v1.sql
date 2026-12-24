-- Tighten correction metadata: SQL CHECK treats NULL as UNKNOWN, so require an explicit action.
ALTER TABLE public.count_entries
  DROP CONSTRAINT IF EXISTS count_entries_correction_metadata_check;

ALTER TABLE public.count_entries
  ADD CONSTRAINT count_entries_correction_metadata_check
  CHECK (
    (entry_kind = 'count'
      AND correction_action IS NULL
      AND correction_target_quantity IS NULL)
    OR
    (entry_kind = 'correction'
      AND correction_action IS NOT NULL
      AND correction_action IN ('bulk_replace','delete_card')
      AND correction_target_quantity IS NOT NULL
      AND correction_target_quantity >= 0
      AND (correction_action <> 'delete_card' OR correction_target_quantity = 0))
  );