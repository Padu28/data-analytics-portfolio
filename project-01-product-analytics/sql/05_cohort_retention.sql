-- =====================================================================
-- PROJECT 1 · STEP 05 — Weekly cohort retention (BigQuery)
-- Cohort  = the week of a user's FIRST observed activity (Monday-start weeks)
-- Week N  = weeks since cohort week (week 0 = first week, always 100%)
-- Retention(cohort, N) = users active in week N ÷ users in cohort
--
-- Why WEEKLY not monthly? The sample is only ~13 weeks, so monthly gives just 3 cohorts.
-- Long format output (cohort_week, week_number, retention) → easy to pivot in Python / Power BI matrix.
-- =====================================================================

WITH activity AS (
  SELECT DISTINCT
    user_pseudo_id,
    DATE_TRUNC(PARSE_DATE('%Y%m%d', event_date), WEEK(MONDAY)) AS activity_week
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20201101' AND '20210131'
),

cohorts AS (
  SELECT user_pseudo_id, MIN(activity_week) AS cohort_week
  FROM activity
  GROUP BY user_pseudo_id
),

cohort_sizes AS (
  SELECT cohort_week, COUNT(*) AS cohort_users
  FROM cohorts
  GROUP BY cohort_week
),

cohort_activity AS (
  SELECT
    c.cohort_week,
    DATE_DIFF(a.activity_week, c.cohort_week, WEEK(MONDAY)) AS week_number,
    COUNT(DISTINCT a.user_pseudo_id)                        AS active_users
  FROM activity a
  JOIN cohorts  c USING (user_pseudo_id)
  GROUP BY c.cohort_week, week_number
)

SELECT
  ca.cohort_week,
  cs.cohort_users,
  ca.week_number,
  ca.active_users,
  ROUND(SAFE_DIVIDE(ca.active_users, cs.cohort_users) * 100, 2) AS retention_pct
FROM cohort_activity ca
JOIN cohort_sizes    cs USING (cohort_week)
ORDER BY ca.cohort_week, ca.week_number;

-- ✍️ Caveats to write in your README:
--  1. The first cohort (week of 26 Oct 2020) is partial, AND it mixes truly new users with
--     long-time users who were simply first SEEN in the sample → its retention looks inflated.
--  2. Later cohorts have fewer weeks of follow-up (right-censoring) — compare same week_number only.
--  3. Holiday season (Nov–Dec) may change behaviour; don't generalise to the whole year.


-- =====================================================================
-- 05b. Purchaser retention: of users whose first PURCHASE was in week X,
--      how many purchased again in a later week? (stronger business signal than any activity)
-- =====================================================================
WITH purchases AS (
  SELECT DISTINCT
    user_pseudo_id,
    DATE_TRUNC(PARSE_DATE('%Y%m%d', event_date), WEEK(MONDAY)) AS purchase_week
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20201101' AND '20210131'
    AND event_name = 'purchase'
),
first_purchase AS (
  SELECT user_pseudo_id, MIN(purchase_week) AS first_purchase_week
  FROM purchases GROUP BY user_pseudo_id
)
SELECT
  COUNT(DISTINCT f.user_pseudo_id)                                                          AS purchasers,
  COUNT(DISTINCT IF(p.purchase_week > f.first_purchase_week, p.user_pseudo_id, NULL))       AS repeat_purchasers,
  ROUND(SAFE_DIVIDE(COUNT(DISTINCT IF(p.purchase_week > f.first_purchase_week, p.user_pseudo_id, NULL)),
                    COUNT(DISTINCT f.user_pseudo_id)) * 100, 2)                             AS repeat_purchase_rate_pct
FROM first_purchase f
JOIN purchases p USING (user_pseudo_id);
