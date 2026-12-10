-- =====================================================================
-- PROJECT 2 · STEP 05 — Monthly cohorts & time between purchases (PostgreSQL)
-- Cohort = month of a customer's FIRST delivered order
-- =====================================================================

-- 5a. Cohort retention table (long format → pivot in Python / Power BI matrix)
WITH orders AS (
  SELECT customer_unique_id, purchase_month
  FROM analytics.orders_enriched
  WHERE order_status = 'delivered'
),
first_month AS (
  SELECT customer_unique_id, MIN(purchase_month) AS cohort_month
  FROM orders GROUP BY customer_unique_id
),
activity AS (
  SELECT DISTINCT
    f.cohort_month,
    o.customer_unique_id,
    (EXTRACT(YEAR FROM AGE(o.purchase_month, f.cohort_month)) * 12
     + EXTRACT(MONTH FROM AGE(o.purchase_month, f.cohort_month)))::int AS month_number
  FROM orders o
  JOIN first_month f USING (customer_unique_id)
),
sizes AS (
  SELECT cohort_month, COUNT(*) AS cohort_customers FROM first_month GROUP BY cohort_month
)
SELECT
  a.cohort_month,
  s.cohort_customers,
  a.month_number,
  COUNT(*)                                                AS active_customers,
  ROUND(100.0 * COUNT(*) / s.cohort_customers, 2)         AS retention_pct
FROM activity a
JOIN sizes s USING (cohort_month)
GROUP BY a.cohort_month, s.cohort_customers, a.month_number
ORDER BY a.cohort_month, a.month_number;


-- 5b. Days between consecutive orders for repeat customers (LAG)
WITH ordered AS (
  SELECT
    customer_unique_id,
    order_id,
    order_purchase_timestamp,
    LAG(order_purchase_timestamp) OVER (PARTITION BY customer_unique_id ORDER BY order_purchase_timestamp) AS prev_purchase
  FROM analytics.orders_enriched
  WHERE order_status = 'delivered'
)
SELECT
  COUNT(*)                                                                         AS repeat_orders,
  ROUND(AVG(EXTRACT(EPOCH FROM (order_purchase_timestamp - prev_purchase)) / 86400.0), 1) AS avg_days_between,
  PERCENTILE_CONT(0.5) WITHIN GROUP (
      ORDER BY EXTRACT(EPOCH FROM (order_purchase_timestamp - prev_purchase)) / 86400.0)   AS median_days_between
FROM ordered
WHERE prev_purchase IS NOT NULL;
-- ✍️ Some "repeat" orders are minutes apart (split baskets). Consider excluding gaps < 1 day — and document it.


-- 5c. Inactivity groups (simple, explainable churn-risk proxy)
--     Use the median repeat gap from 5b to choose sensible cut-offs; these are starting values.
SELECT
  CASE
    WHEN recency_days <=  90 THEN '1. Active (≤90d)'
    WHEN recency_days <= 180 THEN '2. Cooling (91–180d)'
    WHEN recency_days <= 365 THEN '3. At risk (181–365d)'
    ELSE                          '4. Inactive (>365d)'
  END                                              AS inactivity_group,
  COUNT(*)                                         AS customers,
  ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct_customers,
  ROUND(SUM(monetary), 2)                          AS revenue
FROM analytics.customer_rfm
GROUP BY 1
ORDER BY 1;
