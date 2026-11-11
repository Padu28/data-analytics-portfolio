-- =====================================================================
-- PROJECT 1 · STEP 03 — Conversion funnel (BigQuery)
-- Funnel steps: view_item → add_to_cart → begin_checkout → purchase
--
-- THREE definitions — know the difference (interviewers love this):
--   A) OPEN user funnel   : users who did each step at any time (steps independent)
--   B) CLOSED user funnel : users counted at a step only if they ALSO did every previous step
--   C) SESSION sequential : within ONE session, steps happened IN ORDER
-- State clearly in your README which one each chart uses.
--
-- WINDOW: 2020-11-26 → 2021-01-25 (61 days, "clean ecommerce window").
--   Why: add_to_cart was not tracked on 23 days before 26 Nov 2020 (0 cart users while
--   checkouts > 100) and transaction IDs collapse after 25 Jan 2021. See sql/06 (6e).
--   Using all 92 days understated view→cart (20.5% vs 27.6%) and inflated cart→checkout.
-- =====================================================================

-- ---------- A + B: user-level funnels over the full 92-day window ----------
WITH user_steps AS (
  SELECT
    user_pseudo_id,
    MAX(IF(event_name = 'view_item',      1, 0)) AS did_view,
    MAX(IF(event_name = 'add_to_cart',    1, 0)) AS did_cart,
    MAX(IF(event_name = 'begin_checkout', 1, 0)) AS did_checkout,
    MAX(IF(event_name = 'purchase',       1, 0)) AS did_purchase
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20201126' AND '20210125'
    AND event_name IN ('view_item', 'add_to_cart', 'begin_checkout', 'purchase')
  GROUP BY user_pseudo_id
),

funnel AS (
  SELECT 1 AS step_order, 'View item'      AS step,
         SUM(did_view)                                            AS open_users,
         SUM(did_view)                                            AS closed_users
  FROM user_steps
  UNION ALL
  SELECT 2, 'Add to cart',
         SUM(did_cart),
         SUM(did_view * did_cart)
  FROM user_steps
  UNION ALL
  SELECT 3, 'Begin checkout',
         SUM(did_checkout),
         SUM(did_view * did_cart * did_checkout)
  FROM user_steps
  UNION ALL
  SELECT 4, 'Purchase',
         SUM(did_purchase),
         SUM(did_view * did_cart * did_checkout * did_purchase)
  FROM user_steps
)

SELECT
  step_order,
  step,
  open_users,
  closed_users,
  -- Conversion from the previous step (closed funnel)
  ROUND(SAFE_DIVIDE(closed_users, LAG(closed_users) OVER (ORDER BY step_order)) * 100, 1)        AS step_conversion_pct,
  -- Drop-off from the previous step
  ROUND((1 - SAFE_DIVIDE(closed_users, LAG(closed_users) OVER (ORDER BY step_order))) * 100, 1)  AS step_dropoff_pct,
  -- Conversion from the top of the funnel
  ROUND(SAFE_DIVIDE(closed_users, FIRST_VALUE(closed_users) OVER (ORDER BY step_order)) * 100, 2) AS overall_conversion_pct
FROM funnel
ORDER BY step_order;

-- ✍️ Why can open_users at 'Purchase' be HIGHER than closed_users at 'Purchase'?
--    (Some purchasers have no recorded view_item / add_to_cart event — tracking gaps or other entry paths.)


-- ---------- C: session-based sequential funnel ----------
-- ga_session_id lives inside event_params → extract with a scalar subquery on UNNEST.
-- A session = user_pseudo_id + ga_session_id (ga_session_id alone is NOT unique across users).
WITH events AS (
  SELECT
    user_pseudo_id,
    (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS ga_session_id,
    event_name,
    event_timestamp           -- microseconds since epoch
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20201126' AND '20210125'
    AND event_name IN ('session_start', 'view_item', 'add_to_cart', 'begin_checkout', 'purchase')
),

sessions AS (
  SELECT
    CONCAT(user_pseudo_id, '-', CAST(ga_session_id AS STRING))             AS session_key,
    MIN(IF(event_name = 'view_item',      event_timestamp, NULL))           AS t_view,
    MIN(IF(event_name = 'add_to_cart',    event_timestamp, NULL))           AS t_cart,
    MIN(IF(event_name = 'begin_checkout', event_timestamp, NULL))           AS t_checkout,
    MIN(IF(event_name = 'purchase',       event_timestamp, NULL))           AS t_purchase
  FROM events
  WHERE ga_session_id IS NOT NULL
  GROUP BY session_key
)

-- Comparisons with NULL return NULL (not TRUE), so a missing step automatically fails the condition.
SELECT
  COUNT(*)                                                                         AS sessions,
  COUNTIF(t_view IS NOT NULL)                                                      AS s1_view,
  COUNTIF(t_cart >= t_view)                                                        AS s2_cart_after_view,
  COUNTIF(t_checkout >= t_cart AND t_cart >= t_view)                               AS s3_checkout_in_order,
  COUNTIF(t_purchase >= t_checkout AND t_checkout >= t_cart AND t_cart >= t_view)  AS s4_purchase_in_order,
  ROUND(SAFE_DIVIDE(COUNTIF(t_purchase >= t_checkout AND t_checkout >= t_cart AND t_cart >= t_view),
                    COUNTIF(t_view IS NOT NULL)) * 100, 2)                         AS view_to_purchase_session_pct
FROM sessions;

-- Limitation to document: we use the FIRST time each step occurred in the session.
-- A user who added to cart, then viewed again, is still handled correctly; but a user whose first
-- add_to_cart came BEFORE their first view_item (e.g. quick-add from a list page) is excluded at step 2.
--
-- RESULT (clean window): 50,258 view sessions → 13,601 (27.1%) → 4,733 (34.8%) → 2,482 (52.4%) = 4.94%.
-- Cart→checkout is ~9 pp lower than the user-level funnel (44.1%) → investigated in 03D.


-- ---------- D: Why do checkout sessions have no cart? (hypothesis test) ----------
-- Hypothesis: the cart was filled in an EARLIER session (multi-visit journey).
-- Validation: checkout_sessions_without_cart must equal the count from query C logic (1,604).
WITH events AS (
  SELECT
    user_pseudo_id,
    (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS sid,
    event_name,
    event_timestamp
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20201126' AND '20210125'
    AND event_name IN ('add_to_cart', 'begin_checkout')
),
sessions AS (
  SELECT user_pseudo_id, sid,
         MIN(IF(event_name = 'begin_checkout', event_timestamp, NULL)) AS t_checkout,
         COUNTIF(event_name = 'add_to_cart')                          AS carts_in_session
  FROM events
  WHERE sid IS NOT NULL
  GROUP BY user_pseudo_id, sid
),
no_cart_checkouts AS (
  SELECT user_pseudo_id, t_checkout
  FROM sessions
  WHERE t_checkout IS NOT NULL AND carts_in_session = 0
),
user_first_cart AS (
  SELECT user_pseudo_id, MIN(event_timestamp) AS first_cart
  FROM events
  WHERE event_name = 'add_to_cart'
  GROUP BY user_pseudo_id
)
SELECT
  COUNT(*)                                                       AS checkout_sessions_without_cart,
  COUNTIF(u.first_cart < n.t_checkout)                           AS cart_in_earlier_session,
  COUNTIF(u.first_cart IS NULL OR u.first_cart >= n.t_checkout)  AS no_earlier_cart_in_window
FROM no_cart_checkouts n
LEFT JOIN user_first_cart u USING (user_pseudo_id);

-- RESULT: 1,604 total (matches ✓) → 312 (19.5%) had a cart in an earlier session,
-- 1,292 (80.5%) had no add_to_cart at all beforehand. Hypothesis explains only a minority →
-- reported as a tracking/flow limitation (cart-skipping path or incomplete add_to_cart), not a behaviour insight.
