-- =====================================================================
-- PROJECT 1 · STEP 04 — Funnel by segment (device, traffic medium), category revenue, product funnel
-- WINDOW: 2020-11-26 → 2021-01-25 (clean ecommerce window — see sql/06, query 6e)
--
-- Segment assignment rule (DOCUMENTED DECISION): each user gets the device / medium of their
-- FIRST observed event. Reason: ~4.2k users appear on >1 device (query 1e), so summing
-- segment rows would double-count users. ARRAY_AGG(x ORDER BY t LIMIT 1)[OFFSET(0)] = "value at earliest time".
-- =====================================================================

-- ---------- 04a. Closed funnel by device and acquisition medium ----------
WITH user_steps AS (
  SELECT
    user_pseudo_id,
    ARRAY_AGG(device.category        ORDER BY event_timestamp LIMIT 1)[OFFSET(0)] AS device_category,
    ARRAY_AGG(traffic_source.medium  ORDER BY event_timestamp LIMIT 1)[OFFSET(0)] AS acquisition_medium,
    MAX(IF(event_name = 'view_item',      1, 0)) AS did_view,
    MAX(IF(event_name = 'add_to_cart',    1, 0)) AS did_cart,
    MAX(IF(event_name = 'begin_checkout', 1, 0)) AS did_checkout,
    MAX(IF(event_name = 'purchase',       1, 0)) AS did_purchase
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20201126' AND '20210125'
  GROUP BY user_pseudo_id
),

-- Stack both segment types into one long table: (segment_type, segment_value, user flags)
segmented AS (
  SELECT 'device' AS segment_type, device_category    AS segment_value, * EXCEPT(device_category, acquisition_medium) FROM user_steps
  UNION ALL
  SELECT 'medium' AS segment_type, acquisition_medium AS segment_value, * EXCEPT(device_category, acquisition_medium) FROM user_steps
)

SELECT
  segment_type,
  segment_value,
  COUNT(*)                                                     AS users,
  SUM(did_view)                                                AS viewers,
  SUM(did_view * did_cart)                                     AS carted,
  SUM(did_view * did_cart * did_checkout)                      AS checked_out,
  SUM(did_view * did_cart * did_checkout * did_purchase)       AS purchased,
  ROUND(SAFE_DIVIDE(SUM(did_view * did_cart), SUM(did_view)) * 100, 1)                                AS view_to_cart_pct,
  ROUND(SAFE_DIVIDE(SUM(did_view * did_cart * did_checkout), SUM(did_view * did_cart)) * 100, 1)      AS cart_to_checkout_pct,
  ROUND(SAFE_DIVIDE(SUM(did_view * did_cart * did_checkout * did_purchase),
                    SUM(did_view * did_cart * did_checkout)) * 100, 1)                                AS checkout_to_purchase_pct,
  ROUND(SAFE_DIVIDE(SUM(did_view * did_cart * did_checkout * did_purchase), SUM(did_view)) * 100, 2)  AS view_to_purchase_pct,
  SUM(did_checkout) - SUM(did_view * did_cart * did_checkout)                                         AS checkouts_missing_cart
FROM segmented
GROUP BY segment_type, segment_value
HAVING COUNT(*) >= 500          -- hide tiny segments: rates on small denominators are noisy
ORDER BY segment_type, users DESC;

-- RESULTS (validated): device users sum = medium users sum = 193,303 ✓ (no double counting)
--  * Device: desktop 6.20% vs mobile 6.51% view→purchase, z = 1.24, p = 0.22 → no meaningful difference.
--  * Medium: referral 6.98% vs organic 5.96% (p = 0.005, suggestive given multiple comparisons);
--            cpc 5.35% vs organic p = 0.27 (not significant).
--  * '(data deleted)' ≈ 15% is an obfuscation bucket → excluded from channel conclusions.
--  * checkouts_missing_cart ≈ 17–21% in EVERY segment → site-wide issue, not device/channel-specific.
--  → Save as data/funnel_by_segment.csv


-- =====================================================================
-- 04b. Category revenue — PURCHASE EVENTS ONLY
-- Why purchase-only? Data-quality finding: view events label categories as page paths
-- ("Home/Apparel/Hats/") while purchase events use flat names ("Apparel"). A view→purchase
-- rate by category therefore mixes labels and produced impossible values (e.g. 161.7%).
-- v1 of this query also used HAVING viewers >= 200, which DROPPED categories with purchases
-- but few viewers and hid $41,772 (16.8%) of revenue. Both fixed here.
-- =====================================================================
SELECT
  COALESCE(NULLIF(item.item_category, ''), '(blank)')                       AS item_category,
  COUNT(DISTINCT user_pseudo_id)                                            AS purchasers,
  SUM(item.quantity)                                                        AS units,
  ROUND(SUM(item.item_revenue_in_usd), 2)                                   AS item_revenue_usd,
  ROUND(100 * SUM(item.item_revenue_in_usd)
        / SUM(SUM(item.item_revenue_in_usd)) OVER (), 1)                    AS revenue_share_pct,
  RANK() OVER (ORDER BY SUM(item.item_revenue_in_usd) DESC)                 AS revenue_rank
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`,
     UNNEST(items) AS item
WHERE _TABLE_SUFFIX BETWEEN '20201126' AND '20210125'
  AND event_name = 'purchase'
GROUP BY 1
ORDER BY item_revenue_usd DESC;

-- RESULT: total item revenue $248,541. Apparel $112,806 (45.4%); Apparel + New + Bags = 60.4%.
-- Uncategorized + blank = $17,037 (6.8%). '(not set)' rows = broken purchases with NULL revenue.
-- Do NOT sum the purchasers column (a customer can buy from several categories).
--  → Save as data/category_performance.csv


-- =====================================================================
-- 04c. Product-level funnel (item_name IS consistent across view & purchase events)
-- Validation rule: every view_to_purchase_pct must be ≤ 100% (passed ✓).
-- =====================================================================
WITH products AS (
  SELECT
    item.item_name,
    COUNT(DISTINCT IF(event_name = 'view_item',   user_pseudo_id, NULL)) AS viewers,
    COUNT(DISTINCT IF(event_name = 'add_to_cart', user_pseudo_id, NULL)) AS carters,
    COUNT(DISTINCT IF(event_name = 'purchase',    user_pseudo_id, NULL)) AS purchasers,
    ROUND(SUM(IF(event_name = 'purchase', item.item_revenue_in_usd, 0)), 2) AS item_revenue_usd
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`,
       UNNEST(items) AS item
  WHERE _TABLE_SUFFIX BETWEEN '20201126' AND '20210125'
    AND event_name IN ('view_item', 'add_to_cart', 'purchase')
  GROUP BY item.item_name
)
SELECT
  *,
  ROUND(SAFE_DIVIDE(carters,    viewers) * 100, 1) AS view_to_cart_pct,
  ROUND(SAFE_DIVIDE(purchasers, viewers) * 100, 2) AS view_to_purchase_pct
FROM products
WHERE viewers >= 300
ORDER BY item_revenue_usd DESC
LIMIT 20;

-- RESULT: conversion varies ~12× between products. High traffic / low conversion:
-- Google Zip Hoodie F/C (9,951 viewers, 1.41%), Utility BackPack (3,382, 0.80%).
-- Low traffic / high conversion: NYC Campus Zip Hoodie (544 viewers, 9.56%, 95% CI ≈ 7.1–12.0%).
--  → optional: save as data/product_performance.csv
