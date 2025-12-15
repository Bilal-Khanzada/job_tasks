-- Task 1: Fill created_date_local from created_at
UPDATE opportunities
SET created_date_local = created_at AT TIME ZONE location_timezone
WHERE location_timezone IS NOT NULL 
  AND created_at IS NOT NULL
  AND created_date_local IS NULL;

-- Task 2: Remove duplicates, keep latest per opportunity_id
WITH duplicates AS (
  SELECT id,
    ROW_NUMBER() OVER (PARTITION BY opportunity_id ORDER BY updated_at DESC, id DESC) as rn
  FROM opportunities
  WHERE opportunity_id IS NOT NULL
)
DELETE FROM opportunities
WHERE id IN (SELECT id FROM duplicates WHERE rn > 1);

-- Explanation:
-- Using AT TIME ZONE directly on timestamptz converts UTC to local time once
-- Don't cast to timestamp first or it will convert twice and be wrong
-- If done wrong, times will be off by timezone offset

