-- =====================================================================
-- PROJECT 2 · STEP 06 — Delivery experience vs review scores (PostgreSQL)
-- Population: delivered orders with a delivery date AND a review score.
-- ⚠️ This is an ASSOCIATION. Late delivery and low reviews may share causes (product, seller, region).
-- =====================================================================

-- 6a. Overall delivery performance
SELECT
  COUNT(*)                                              AS delivered_orders,
  ROUND(AVG(delivery_days), 1)                          AS avg_delivery_days,
  PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY delivery_days) AS median_delivery_days,
  ROUND(100.0 * AVG(CASE WHEN is_late THEN 1 ELSE 0 END), 2)  AS late_rate_pct
FROM analytics.orders_enriched
WHERE delivery_days IS NOT NULL;

-- 6b. Review score by delay band (the headline chart)
SELECT
  CASE
    WHEN days_vs_estimate <= -7 THEN '1. 7+ days early'
    WHEN days_vs_estimate <   0 THEN '2. 1–6 days early'
    WHEN days_vs_estimate =   0 THEN '3. On estimate day'
    WHEN days_vs_estimate <=  7 THEN '4. 1–7 days late'
    ELSE                             '5. 8+ days late'
  END                                                               AS delay_band,
  COUNT(*)                                                          AS orders,
  ROUND(AVG(review_score), 2)                                       AS avg_review,
  ROUND(100.0 * AVG(CASE WHEN review_score <= 2 THEN 1 ELSE 0 END), 1) AS low_review_pct,   -- 1–2 stars
  ROUND(100.0 * AVG(CASE WHEN review_score  = 5 THEN 1 ELSE 0 END), 1) AS five_star_pct
FROM analytics.orders_enriched
WHERE delivery_days IS NOT NULL AND review_score IS NOT NULL
GROUP BY 1
ORDER BY 1;

-- 6c. Late vs on-time: counts for a significance test in Python (chi-square / two-proportion)
SELECT
  is_late,
  COUNT(*)                                            AS orders,
  SUM(CASE WHEN review_score <= 2 THEN 1 ELSE 0 END)  AS low_reviews
FROM analytics.orders_enriched
WHERE delivery_days IS NOT NULL AND review_score IS NOT NULL
GROUP BY is_late;

-- 6d. Late rate and review by customer state (only states with enough orders)
SELECT
  customer_state,
  COUNT(*)                                                     AS orders,
  ROUND(AVG(delivery_days), 1)                                 AS avg_delivery_days,
  ROUND(100.0 * AVG(CASE WHEN is_late THEN 1 ELSE 0 END), 1)   AS late_rate_pct,
  ROUND(AVG(review_score), 2)                                  AS avg_review,
  RANK() OVER (ORDER BY AVG(CASE WHEN is_late THEN 1 ELSE 0 END) DESC) AS late_rank
FROM analytics.orders_enriched
WHERE delivery_days IS NOT NULL AND review_score IS NOT NULL
GROUP BY customer_state
HAVING COUNT(*) >= 300
ORDER BY late_rate_pct DESC;

-- 6e. Late rate by category (an order can contain several categories → count order once per category)
WITH order_cat AS (
  SELECT DISTINCT order_id, category FROM analytics.items_enriched
)
SELECT
  oc.category,
  COUNT(*)                                                   AS orders,
  ROUND(100.0 * AVG(CASE WHEN oe.is_late THEN 1 ELSE 0 END), 1) AS late_rate_pct,
  ROUND(AVG(oe.review_score), 2)                             AS avg_review
FROM order_cat oc
JOIN analytics.orders_enriched oe ON oe.order_id = oc.order_id
WHERE oe.delivery_days IS NOT NULL AND oe.review_score IS NOT NULL
GROUP BY oc.category
HAVING COUNT(*) >= 500
ORDER BY avg_review ASC
LIMIT 15;
