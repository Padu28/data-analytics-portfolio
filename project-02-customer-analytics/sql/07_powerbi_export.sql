-- =====================================================================
-- PROJECT 2 · STEP 07 — Export tables for Power BI (PostgreSQL / psql)
-- Run from the project-02-customer-analytics folder:  psql -d olist -f sql/07_powerbi_export.sql
-- Creates CSVs in data/ (git-ignored). pgAdmin users: run each SELECT and use "Save results to file".
--
-- Star schema for Power BI:
--   fact_orders (1 row / order)  ──►  dim_customer (1 row / customer_unique_id, with RFM segment)
--   fact_items  (1 row / item)   ──►  fact_orders (order_id)
-- =====================================================================

\copy (SELECT order_id, customer_unique_id, customer_state, order_status, purchase_date, purchase_month, item_count, items_value, freight_value, payment_value, main_payment_type, review_score, delivery_days, days_vs_estimate, CASE WHEN is_late THEN 1 WHEN NOT is_late THEN 0 END AS is_late, CASE WHEN days_vs_estimate IS NULL THEN NULL WHEN days_vs_estimate <= -7 THEN '1. 7+ days early' WHEN days_vs_estimate < 0 THEN '2. 1-6 days early' WHEN days_vs_estimate = 0 THEN '3. On estimate day' WHEN days_vs_estimate <= 7 THEN '4. 1-7 days late' ELSE '5. 8+ days late' END AS delay_band FROM analytics.orders_enriched) TO 'data/fact_orders.csv' WITH (FORMAT csv, HEADER true)

\copy (SELECT customer_unique_id, first_order_date, last_order_date, recency_days, frequency, monetary, r_score, f_score, m_score, rfm_code, segment FROM analytics.customer_rfm) TO 'data/dim_customer.csv' WITH (FORMAT csv, HEADER true)

\copy (SELECT order_id, order_item_id, product_id, seller_id, category, price, freight_value FROM analytics.items_enriched) TO 'data/fact_items.csv' WITH (FORMAT csv, HEADER true)

-- Monthly cohort retention (long format) for the Power BI matrix
\copy (WITH orders AS (SELECT customer_unique_id, purchase_month FROM analytics.orders_enriched WHERE order_status = 'delivered'), first_month AS (SELECT customer_unique_id, MIN(purchase_month) AS cohort_month FROM orders GROUP BY 1), activity AS (SELECT DISTINCT f.cohort_month, o.customer_unique_id, (EXTRACT(YEAR FROM AGE(o.purchase_month, f.cohort_month)) * 12 + EXTRACT(MONTH FROM AGE(o.purchase_month, f.cohort_month)))::int AS month_number FROM orders o JOIN first_month f USING (customer_unique_id)), sizes AS (SELECT cohort_month, COUNT(*) AS cohort_customers FROM first_month GROUP BY 1) SELECT a.cohort_month, s.cohort_customers, a.month_number, COUNT(*) AS active_customers, ROUND(100.0 * COUNT(*) / s.cohort_customers, 2) AS retention_pct FROM activity a JOIN sizes s USING (cohort_month) WHERE a.cohort_month BETWEEN '2017-01-01' AND '2018-07-01' GROUP BY 1, 2, 3 ORDER BY 1, 3) TO 'data/cohort_retention.csv' WITH (FORMAT csv, HEADER true)
