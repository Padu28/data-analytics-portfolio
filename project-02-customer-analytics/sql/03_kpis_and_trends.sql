-- =====================================================================
-- PROJECT 2 · STEP 03 — Headline KPIs and monthly trends (PostgreSQL)
-- Revenue definition used here (document it!): SUM(payment_value) of DELIVERED orders.
-- Customer = customer_unique_id.
-- =====================================================================

-- 3a. Headline KPIs
SELECT
  COUNT(*)                                                         AS total_orders,
  COUNT(*) FILTER (WHERE order_status = 'delivered')               AS delivered_orders,
  ROUND(100.0 * COUNT(*) FILTER (WHERE order_status = 'canceled') / COUNT(*), 2) AS cancel_rate_pct,
  COUNT(DISTINCT customer_unique_id)                               AS customers,
  ROUND(SUM(payment_value) FILTER (WHERE order_status = 'delivered'), 2)          AS delivered_revenue,
  ROUND(AVG(payment_value) FILTER (WHERE order_status = 'delivered'), 2)          AS aov
FROM analytics.orders_enriched;

-- 3b. Repeat-purchase rate (customers with 2+ DELIVERED orders ÷ customers with 1+ delivered order)
WITH customer_orders AS (
  SELECT customer_unique_id, COUNT(*) AS orders
  FROM analytics.orders_enriched
  WHERE order_status = 'delivered'
  GROUP BY customer_unique_id
)
SELECT
  COUNT(*)                                       AS customers,
  COUNT(*) FILTER (WHERE orders >= 2)            AS repeat_customers,
  ROUND(100.0 * COUNT(*) FILTER (WHERE orders >= 2) / COUNT(*), 2) AS repeat_purchase_rate_pct,
  ROUND(AVG(orders), 3)                          AS avg_orders_per_customer
FROM customer_orders;
-- ✍️ This rate will be LOW. That's a key business insight, and it changes how you design RFM (see file 04).

-- 3c. Monthly trend with month-over-month growth (window LAG)
WITH monthly AS (
  SELECT
    purchase_month,
    COUNT(*)                            AS delivered_orders,
    COUNT(DISTINCT customer_unique_id)  AS customers,
    SUM(payment_value)                  AS revenue
  FROM analytics.orders_enriched
  WHERE order_status = 'delivered'
  GROUP BY purchase_month
)
SELECT
  purchase_month,
  delivered_orders,
  customers,
  ROUND(revenue, 2)                                                                       AS revenue,
  ROUND(revenue / delivered_orders, 2)                                                    AS aov,
  ROUND(100.0 * (revenue - LAG(revenue) OVER (ORDER BY purchase_month))
        / NULLIF(LAG(revenue) OVER (ORDER BY purchase_month), 0), 1)                      AS revenue_mom_pct
FROM monthly
ORDER BY purchase_month;

-- 3d. Revenue by customer state with rank and share of total (window functions)
SELECT
  customer_state,
  COUNT(DISTINCT customer_unique_id)                                 AS customers,
  ROUND(SUM(payment_value), 2)                                       AS revenue,
  ROUND(100.0 * SUM(payment_value) / SUM(SUM(payment_value)) OVER (), 2) AS revenue_share_pct,
  RANK() OVER (ORDER BY SUM(payment_value) DESC)                     AS revenue_rank
FROM analytics.orders_enriched
WHERE order_status = 'delivered'
GROUP BY customer_state
ORDER BY revenue DESC;

-- 3e. Top 15 categories by item revenue (delivered orders), with rank
WITH cat AS (
  SELECT ie.category, SUM(ie.price) AS item_revenue, COUNT(DISTINCT ie.order_id) AS orders
  FROM analytics.items_enriched ie
  JOIN analytics.orders_enriched oe ON oe.order_id = ie.order_id
  WHERE oe.order_status = 'delivered'
  GROUP BY ie.category
)
SELECT category, orders, ROUND(item_revenue, 2) AS item_revenue,
       DENSE_RANK() OVER (ORDER BY item_revenue DESC) AS revenue_rank
FROM cat
ORDER BY item_revenue DESC
LIMIT 15;
