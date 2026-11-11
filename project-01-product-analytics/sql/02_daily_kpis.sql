-- =====================================================================
-- PROJECT 1 · STEP 02 — Daily KPIs (BigQuery)
-- Output grain: ONE ROW PER DAY
-- Window: ALL 92 days (traffic/user metrics). NOTE: cart_users and transactions are unreliable
--         before 26 Nov 2020 and transactions after 25 Jan 2021 (see 06e tracking-gap check).
--
-- Techniques: CTEs, PARSE_DATE, COUNT(DISTINCT IF(...)), SAFE_DIVIDE, window LAG
-- Why COUNT(DISTINCT IF(cond, user, NULL))?
--   → counts each user once per day for that event; NULLs are ignored by COUNT.
-- =====================================================================

WITH base_events AS (
  SELECT
    PARSE_DATE('%Y%m%d', event_date)       AS event_dt,
    user_pseudo_id,
    event_name,
    NULLIF(ecommerce.transaction_id, '(not set)') AS transaction_id,   -- '(not set)' = missing ID (found in query 1f)
    ecommerce.purchase_revenue_in_usd      AS purchase_revenue_usd
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20201101' AND '20210131'
),

daily AS (
  SELECT
    event_dt,
    COUNT(DISTINCT user_pseudo_id)                                              AS active_users,
    COUNT(DISTINCT IF(event_name = 'view_item',      user_pseudo_id, NULL))     AS product_viewers,
    COUNT(DISTINCT IF(event_name = 'add_to_cart',    user_pseudo_id, NULL))     AS cart_users,
    COUNT(DISTINCT IF(event_name = 'begin_checkout', user_pseudo_id, NULL))     AS checkout_users,
    COUNT(DISTINCT IF(event_name = 'purchase',       user_pseudo_id, NULL))     AS purchasers,
    COUNTIF(event_name = 'purchase')                                            AS purchase_events,
    COUNT(DISTINCT IF(event_name = 'purchase', transaction_id, NULL))           AS distinct_transactions,
    SUM(IF(event_name = 'purchase', purchase_revenue_usd, 0))                   AS revenue_usd
  FROM base_events
  GROUP BY event_dt
)

SELECT
  event_dt,
  active_users,
  product_viewers,
  cart_users,
  checkout_users,
  purchasers,
  purchase_events,
  distinct_transactions,
  ROUND(revenue_usd, 2)                                                AS revenue_usd,
  ROUND(SAFE_DIVIDE(purchasers, active_users) * 100, 2)                AS user_purchase_rate_pct,
  ROUND(SAFE_DIVIDE(revenue_usd, purchasers), 2)                       AS revenue_per_purchaser_usd,
  -- Day-over-day change in active users (window function)
  active_users - LAG(active_users) OVER (ORDER BY event_dt)            AS dod_active_user_change,
  -- 7-day rolling average of active users (smooths weekday/weekend noise)
  ROUND(AVG(active_users) OVER (ORDER BY event_dt ROWS BETWEEN 6 PRECEDING AND CURRENT ROW), 0)
                                                                       AS active_users_7d_avg
FROM daily
ORDER BY event_dt;

-- ✍️ Check: are purchase_events and distinct_transactions equal? If not, why?
--    (Possible duplicate purchase events or missing transaction_id — document your decision.)


-- =====================================================================
-- 02b. New vs returning users per day
-- "New" = the day is the user's FIRST observed day IN THIS SAMPLE (not necessarily first ever).
-- =====================================================================
WITH user_days AS (
  SELECT DISTINCT
    user_pseudo_id,
    PARSE_DATE('%Y%m%d', event_date) AS event_dt
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20201101' AND '20210131'
),
first_seen AS (
  SELECT user_pseudo_id, MIN(event_dt) AS first_dt
  FROM user_days
  GROUP BY user_pseudo_id
)
SELECT
  d.event_dt,
  COUNTIF(d.event_dt =  f.first_dt) AS new_users,
  COUNTIF(d.event_dt >  f.first_dt) AS returning_users,
  ROUND(SAFE_DIVIDE(COUNTIF(d.event_dt > f.first_dt), COUNT(*)) * 100, 1) AS returning_share_pct
FROM user_days d
JOIN first_seen f USING (user_pseudo_id)
GROUP BY d.event_dt
ORDER BY d.event_dt;
-- ✍️ Why do early November days show almost 0% returning users? (Hint: the sample starts on 1 Nov.)
