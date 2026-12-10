-- =====================================================================
-- PROJECT 3 · STEP 04 — Daily assignment & conversion trends
-- Purpose: spot instrumentation problems (a day with zero treatment users, sudden split change)
-- and novelty effects (treatment advantage fading over time).
-- =====================================================================

-- 4a. Daily users per variant and daily split
SELECT
  assignment_date,
  COUNT(*) FILTER (WHERE variant_group = 'control')    AS control_users,
  COUNT(*) FILTER (WHERE variant_group = 'treatment')  AS treatment_users,
  ROUND(100.0 * COUNT(*) FILTER (WHERE variant_group = 'treatment') / COUNT(*), 2) AS treatment_share_pct
FROM analytics.ab_users
GROUP BY assignment_date
ORDER BY assignment_date;

-- 4b. Daily conversion rate per variant + cumulative conversion (window SUM)
WITH daily AS (
  SELECT assignment_date, variant_group, COUNT(*) AS users, SUM(converted) AS conversions
  FROM analytics.ab_users
  GROUP BY assignment_date, variant_group
)
SELECT
  assignment_date,
  variant_group,
  users,
  conversions,
  ROUND(100.0 * conversions / users, 3)                                         AS daily_conversion_pct,
  ROUND(100.0 * SUM(conversions) OVER w / SUM(users) OVER w, 3)                 AS cumulative_conversion_pct
FROM daily
WINDOW w AS (PARTITION BY variant_group ORDER BY assignment_date)
ORDER BY assignment_date, variant_group;
-- ✍️ Plot cumulative_conversion_pct for both variants. Lines crossing back and forth = no stable difference.
