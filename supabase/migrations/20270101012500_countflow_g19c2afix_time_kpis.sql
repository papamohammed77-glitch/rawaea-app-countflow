-- G19C-2A-FIX P4: derive per-member time KPIs from count_entries.counted_at.
-- No persisted clock, columns or tables. Gaps > 5 minutes are classified as idle.
CREATE OR REPLACE FUNCTION public.count_operation_member_time_kpis(p_session_id uuid)
RETURNS TABLE(
  member_id uuid,
  member_label text,
  entry_count bigint,
  first_counted_at timestamp with time zone,
  last_counted_at timestamp with time zone,
  active_duration_seconds numeric,
  entries_per_hour numeric,
  average_item_seconds numeric,
  median_item_seconds numeric,
  idle_gap_count bigint,
  idle_seconds numeric
)
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path TO ''
AS $function$
WITH scoped_members AS (
  SELECT DISTINCT
    m.member_id,
    COALESCE(
      to_jsonb(m)->>'display_name',
      to_jsonb(m)->>'member_name',
      to_jsonb(m)->>'full_name',
      to_jsonb(m)->>'username',
      to_jsonb(m)->>'name',
      m.member_id::text
    ) AS member_label
  FROM public.count_operation_member_kpis(p_session_id) AS m
  WHERE m.member_id IS NOT NULL
),
ordered_entries AS (
  SELECT
    e.member_id,
    e.id,
    e.counted_at,
    EXTRACT(EPOCH FROM (
      e.counted_at - LAG(e.counted_at) OVER (
        PARTITION BY e.member_id
        ORDER BY e.counted_at, e.id
      )
    ))::numeric AS gap_seconds
  FROM public.count_entries AS e
  JOIN scoped_members AS sm ON sm.member_id=e.member_id
  WHERE e.session_id=p_session_id
    AND e.entry_kind='count'
),
member_metrics AS (
  SELECT
    member_id,
    COUNT(*)::bigint AS entry_count,
    MIN(counted_at) AS first_counted_at,
    MAX(counted_at) AS last_counted_at,
    COALESCE(SUM(gap_seconds) FILTER (WHERE gap_seconds BETWEEN 0 AND 300),0)::numeric AS active_duration_seconds,
    AVG(gap_seconds) FILTER (WHERE gap_seconds BETWEEN 0 AND 300)::numeric AS average_item_seconds,
    (percentile_cont(0.5) WITHIN GROUP (ORDER BY gap_seconds)
      FILTER (WHERE gap_seconds BETWEEN 0 AND 300))::numeric AS median_item_seconds,
    COUNT(*) FILTER (WHERE gap_seconds>300)::bigint AS idle_gap_count,
    COALESCE(SUM(gap_seconds) FILTER (WHERE gap_seconds>300),0)::numeric AS idle_seconds
  FROM ordered_entries
  GROUP BY member_id
)
SELECT
  sm.member_id,
  sm.member_label,
  COALESCE(mm.entry_count,0)::bigint,
  mm.first_counted_at,
  mm.last_counted_at,
  COALESCE(mm.active_duration_seconds,0)::numeric,
  CASE WHEN COALESCE(mm.active_duration_seconds,0)>0
    THEN ROUND((mm.entry_count::numeric*3600)/mm.active_duration_seconds,2)
    ELSE NULL
  END,
  mm.average_item_seconds,
  mm.median_item_seconds,
  COALESCE(mm.idle_gap_count,0)::bigint,
  COALESCE(mm.idle_seconds,0)::numeric
FROM scoped_members AS sm
LEFT JOIN member_metrics AS mm USING(member_id)
ORDER BY sm.member_label,sm.member_id;
$function$;

REVOKE ALL ON FUNCTION public.count_operation_member_time_kpis(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.count_operation_member_time_kpis(uuid) TO authenticated;
COMMENT ON FUNCTION public.count_operation_member_time_kpis(uuid) IS
'Read-only per-member time derivation from count_entries.counted_at. Gaps <=300s count as active inter-entry time; gaps >300s count as idle. Offline entries are timestamped on sync.';
