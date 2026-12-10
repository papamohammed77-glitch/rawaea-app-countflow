-- The id-based count-entry helper was superseded by the row-field predicate.
-- Keep its definition for migration compatibility, but make it unavailable to API roles.
REVOKE ALL ON FUNCTION counting_private.can_read_count_entry(uuid)
  FROM PUBLIC,anon,authenticated,service_role;
