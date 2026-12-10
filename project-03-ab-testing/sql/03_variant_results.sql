-- =====================================================================
-- PROJECT 3 · STEP 03 — Variant-level results (the numbers the stats test needs)
-- Primary metric: user-level conversion = converted users ÷ assigned users
-- =====================================================================

-- 3a. Users, conversions and conversion rate per variant
SELECT
  variant_group,
  COUNT(*)                                     AS users,
  SUM(converted)                               AS conversions,
  ROUND(100.0 * AVG(converted), 3)             AS conversion_rate_pct,
  ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS share_of_users_pct   -- expect ~50% (SRM check)
FROM analytics.ab_users
GROUP BY variant_group
ORDER BY variant_group;

-- 3b. Absolute and relative lift in one row (pivot with FILTER)
WITH v AS (
  SELECT
    AVG(converted) FILTER (WHERE variant_group = 'control')   AS p_control,
    AVG(converted) FILTER (WHERE variant_group = 'treatment') AS p_treatment
  FROM analytics.ab_users
)
SELECT
  ROUND(100 * p_control, 3)                          AS control_pct,
  ROUND(100 * p_treatment, 3)                        AS treatment_pct,
  ROUND(100 * (p_treatment - p_control), 3)          AS absolute_lift_pp,
  ROUND(100 * (p_treatment - p_control) / p_control, 2) AS relative_lift_pct
FROM v;
-- p-value and confidence interval are calculated in Python (notebooks/01_ab_test_analysis.ipynb).
