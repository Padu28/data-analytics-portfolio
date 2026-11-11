-- =====================================================================
-- PROJECT 1 · STEP 07 — Small aggregated tables for Python & Power BI
-- Run each export separately → Save results (blue button) → CSV (local file) → rename → ../data/.
-- ⚠️ Do NOT use Ctrl+S in the browser (saves the web page, not the data).
-- ⚠️ Do NOT re-save CSVs from Excel (it rewrites dates in local format).
-- WINDOW: 2020-11-26 → 2021-01-25 (clean ecommerce window — see sql/06, 6e).
-- Why aggregate here? Power BI should never load millions of raw events from a sample project.
-- =====================================================================

-- ---------- Export A → data/daily_kpis.csv ----------
-- Grain: day × device × medium (lets Power BI slicers filter by device/medium)
-- NOTE: users are counted distinct WITHIN each row; do NOT sum users across rows in Power BI
--       for a "total users" card — sums are USER-DAYS (e.g. 8 Dec: ~7,400 summed vs 6,689 unique).
-- Expected: ~1,094 rows (61 days × device × medium).
SELECT
  PARSE_DATE('%Y%m%d', event_date)                                         AS event_date,
  device.category                                                          AS device_category,
  traffic_source.medium                                                    AS acquisition_medium,
  COUNT(DISTINCT user_pseudo_id)                                           AS active_users,
  COUNT(DISTINCT IF(event_name = 'view_item',      user_pseudo_id, NULL))  AS product_viewers,
  COUNT(DISTINCT IF(event_name = 'add_to_cart',    user_pseudo_id, NULL))  AS cart_users,
  COUNT(DISTINCT IF(event_name = 'begin_checkout', user_pseudo_id, NULL))  AS checkout_users,
  COUNT(DISTINCT IF(event_name = 'purchase',       user_pseudo_id, NULL))  AS purchasers,
  COUNT(DISTINCT IF(event_name = 'purchase', NULLIF(ecommerce.transaction_id, '(not set)'), NULL)) AS transactions,
  ROUND(SUM(IF(event_name = 'purchase', ecommerce.purchase_revenue_in_usd, 0)), 2) AS revenue_usd
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
WHERE _TABLE_SUFFIX BETWEEN '20201126' AND '20210125'
GROUP BY 1, 2, 3
ORDER BY 1, 2, 3;


-- ---------- Export B → data/funnel_overall.csv ----------
-- sql/03_funnel.sql, query A+B (4 rows: View item → Purchase).

-- ---------- Export C → data/funnel_by_segment.csv ----------
-- sql/04_funnel_by_segment.sql, query 04a.

-- ---------- Export D → data/category_performance.csv ----------
-- sql/04_funnel_by_segment.sql, query 04b (purchase events only).

-- ---------- Export E → data/cohort_retention.csv ----------
-- sql/05_cohort_retention.sql, first query (ALL 92 days — retention is not affected by ecommerce tracking).

-- ---------- Optional → data/product_performance.csv ----------
-- sql/04_funnel_by_segment.sql, query 04c.
