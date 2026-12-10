-- =====================================================================
-- PROJECT 3 · STEP 02 — Build the clean, user-level experiment table
--
-- Cleaning rule (decided BEFORE looking at conversion results, and documented):
--   Keep a user only if they have EXACTLY ONE row AND that row is correctly aligned
--   (control→old_page, treatment→new_page).
-- Why drop the whole user rather than "keep the first row"? A user who saw both pages
-- is contaminated — we can't say which experience drove their behaviour.
-- =====================================================================

CREATE SCHEMA IF NOT EXISTS analytics;

CREATE OR REPLACE VIEW analytics.ab_users AS
WITH per_user AS (
  SELECT
    user_id,
    COUNT(*)                                                     AS rows_for_user,
    BOOL_AND( (variant_group = 'control'   AND landing_page = 'old_page')
           OR (variant_group = 'treatment' AND landing_page = 'new_page') ) AS all_rows_aligned
  FROM raw.ab_data
  GROUP BY user_id
)
SELECT
  a.user_id,
  a.variant_group,
  a.landing_page,
  a.event_ts,
  a.event_ts::date AS assignment_date,
  a.converted
FROM raw.ab_data a
JOIN per_user p USING (user_id)
WHERE p.rows_for_user = 1
  AND p.all_rows_aligned;

-- 2a. Exclusion waterfall (put this table in your report)
SELECT 'Raw rows'                                     AS stage, COUNT(*)                AS n FROM raw.ab_data
UNION ALL
SELECT 'Raw distinct users',                                  COUNT(DISTINCT user_id)     FROM raw.ab_data
UNION ALL
SELECT 'Clean users (1 aligned row each)',                    COUNT(*)                    FROM analytics.ab_users;

-- 2b. Prove the clean table has one row per user
SELECT COUNT(*) AS rows, COUNT(DISTINCT user_id) AS users FROM analytics.ab_users;
