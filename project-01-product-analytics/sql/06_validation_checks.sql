-- =====================================================================
-- PROJECT 1 · STEP 06 — Validation checks
-- Rule: every headline number must be reproduced a SECOND, independent way.
-- If two methods disagree, STOP and investigate before building visuals.
-- =====================================================================

-- 6a. Total users two ways: from raw events vs from summing new users per day (02b)
--     These MUST match (each user is "new" on exactly one day).
WITH user_days AS (
  SELECT DISTINCT user_pseudo_id, PARSE_DATE('%Y%m%d', event_date) AS event_dt
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20201101' AND '20210131'
),
first_seen AS (
  SELECT user_pseudo_id, MIN(event_dt) AS first_dt FROM user_days GROUP BY 1
)
SELECT
  (SELECT COUNT(DISTINCT user_pseudo_id) FROM user_days)  AS users_method_1,
  (SELECT COUNT(*) FROM first_seen)                       AS users_method_2;


-- 6b. Purchases: count events vs distinct transaction IDs vs transactions with valid revenue
SELECT
  COUNT(*)                                                         AS purchase_events,
  COUNT(DISTINCT ecommerce.transaction_id)                         AS distinct_transaction_ids,
  COUNTIF(ecommerce.transaction_id IS NULL
          OR ecommerce.transaction_id = '(not set)')               AS missing_transaction_id,
  COUNTIF(ecommerce.purchase_revenue_in_usd IS NULL)               AS null_revenue,
  COUNTIF(ecommerce.purchase_revenue_in_usd < 0)                   AS negative_revenue,
  ROUND(SUM(ecommerce.purchase_revenue_in_usd), 2)                 AS total_revenue_usd
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
WHERE _TABLE_SUFFIX BETWEEN '20201101' AND '20210131'
  AND event_name = 'purchase';


-- 6c. Revenue two ways: event-level purchase_revenue vs sum of item revenue
--     (Differences can come from tax/shipping/refunds/obfuscation — document what you find.)
SELECT
  ROUND(SUM(ecommerce.purchase_revenue_in_usd), 2) AS event_level_revenue,
  ROUND((SELECT SUM(item.item_revenue_in_usd)
         FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`, UNNEST(items) AS item
         WHERE _TABLE_SUFFIX BETWEEN '20201101' AND '20210131' AND event_name = 'purchase'), 2) AS item_level_revenue
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
WHERE _TABLE_SUFFIX BETWEEN '20201101' AND '20210131'
  AND event_name = 'purchase';


-- 6d. Logical sanity: purchasers can never exceed active users on any day
WITH d AS (
  SELECT PARSE_DATE('%Y%m%d', event_date) AS dt,
         COUNT(DISTINCT user_pseudo_id) AS active_users,
         COUNT(DISTINCT IF(event_name = 'purchase', user_pseudo_id, NULL)) AS purchasers
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20201101' AND '20210131'
  GROUP BY dt
)
SELECT COUNTIF(purchasers > active_users) AS impossible_days,   -- expect 0
       COUNT(*)                            AS days_checked     -- expect 92
FROM d;



-- 6e. TRACKING-GAP CHECK — lists days where ecommerce tracking is broken.
--     This query decided the clean window (2020-11-26 → 2021-01-25) used in files 03, 04, 07.
WITH daily AS (
  SELECT
    PARSE_DATE('%Y%m%d', event_date) AS event_dt,
    COUNT(DISTINCT IF(event_name = 'add_to_cart',    user_pseudo_id, NULL)) AS cart_users,
    COUNT(DISTINCT IF(event_name = 'begin_checkout', user_pseudo_id, NULL)) AS checkout_users,
    COUNTIF(event_name = 'purchase') AS purchase_events,
    COUNT(DISTINCT IF(event_name = 'purchase',
          NULLIF(ecommerce.transaction_id, '(not set)'), NULL)) AS distinct_transactions
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20201101' AND '20210131'
  GROUP BY event_dt
)
SELECT *
FROM daily
WHERE cart_users < checkout_users                    -- impossible: fewer carts than checkouts
   OR distinct_transactions < 0.8 * purchase_events  -- many purchases without an ID
ORDER BY event_dt;

-- RESULT: 30 problem days.
--   1–25 Nov (23 days): add_to_cart missing (0 carts vs 100+ checkouts) and/or transaction IDs missing.
--   30 Dec (1 day): partial transaction IDs (21 of 37) — kept, noted.
--   26–31 Jan (6 days): transaction IDs collapse (22 → 0).
--   26 Nov – 29 Dec: no problems. → Clean ecommerce window = 2020-11-26 → 2021-01-25.
--   Saved as docs/tracking_gaps.csv.


-- 6f. ga_session_id coverage (one day checked) — RESULT: 22,096 of 22,096 events (100%)
SELECT
  COUNT(*) AS total_events,
  COUNTIF((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') IS NOT NULL)
    AS events_with_session_id
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_20210101`;

-- ✍️ Record results in docs/findings_and_recommendations.md → "Validation log" table.
