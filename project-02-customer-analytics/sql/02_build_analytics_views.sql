-- =====================================================================
-- PROJECT 2 · STEP 02 — Build clean analytical views (PostgreSQL)
--
-- THE most important lesson of this project — avoid JOIN FAN-OUT:
--   orders (1 row/order) JOIN order_items (many rows/order) JOIN payments (many rows/order)
--   multiplies rows → SUM(payment_value) gets counted 2×, 3×, 6× …
-- FIX: aggregate every "many" table to ONE ROW PER ORDER first, THEN join.
-- =====================================================================

CREATE SCHEMA IF NOT EXISTS analytics;

-- 2a. Items → one row per order
CREATE OR REPLACE VIEW analytics.order_items_agg AS
SELECT
  order_id,
  COUNT(*)                    AS item_count,
  COUNT(DISTINCT product_id)  AS distinct_products,
  COUNT(DISTINCT seller_id)   AS distinct_sellers,
  SUM(price)                  AS items_value,
  SUM(freight_value)          AS freight_value
FROM raw.order_items
GROUP BY order_id;

-- 2b. Payments → one row per order
CREATE OR REPLACE VIEW analytics.order_payments_agg AS
SELECT
  order_id,
  SUM(payment_value)          AS payment_value,
  MAX(payment_installments)   AS max_installments,
  -- main payment type = the one with the largest value
  (ARRAY_AGG(payment_type ORDER BY payment_value DESC))[1] AS main_payment_type
FROM raw.order_payments
GROUP BY order_id;

-- 2c. Reviews → one row per order (keep the LATEST review if an order has several)
CREATE OR REPLACE VIEW analytics.order_reviews_latest AS
SELECT DISTINCT ON (order_id)
  order_id,
  review_score,
  review_creation_date
FROM raw.order_reviews
ORDER BY order_id, review_creation_date DESC, review_id;

-- 2d. The order-level analytical table (ONE ROW PER ORDER)
CREATE OR REPLACE VIEW analytics.orders_enriched AS
SELECT
  o.order_id,
  c.customer_unique_id,                         -- use THIS as "customer" in all customer metrics
  o.customer_id,
  c.customer_city,
  c.customer_state,
  o.order_status,
  o.order_purchase_timestamp,
  o.order_purchase_timestamp::date                              AS purchase_date,
  DATE_TRUNC('month', o.order_purchase_timestamp)::date         AS purchase_month,
  o.order_delivered_customer_date,
  o.order_estimated_delivery_date,
  i.item_count,
  i.items_value,
  i.freight_value,
  p.payment_value,
  p.main_payment_type,
  p.max_installments,
  r.review_score,
  -- Delivery metrics (only meaningful for delivered orders with a delivery date)
  CASE WHEN o.order_status = 'delivered' AND o.order_delivered_customer_date IS NOT NULL
       THEN ROUND(EXTRACT(EPOCH FROM (o.order_delivered_customer_date - o.order_purchase_timestamp)) / 86400.0, 1)
  END                                                                                         AS delivery_days,
  CASE WHEN o.order_status = 'delivered' AND o.order_delivered_customer_date IS NOT NULL
       THEN o.order_delivered_customer_date::date - o.order_estimated_delivery_date::date
  END                                                                                         AS days_vs_estimate,   -- >0 = late
  CASE WHEN o.order_status = 'delivered' AND o.order_delivered_customer_date IS NOT NULL
       THEN o.order_delivered_customer_date::date > o.order_estimated_delivery_date::date
  END                                                                                         AS is_late
FROM raw.orders o
JOIN      raw.customers               c ON c.customer_id = o.customer_id
LEFT JOIN analytics.order_items_agg   i ON i.order_id    = o.order_id
LEFT JOIN analytics.order_payments_agg p ON p.order_id   = o.order_id
LEFT JOIN analytics.order_reviews_latest r ON r.order_id = o.order_id;

-- 2e. PROOF there is no fan-out: these two numbers must be equal
SELECT (SELECT COUNT(*) FROM raw.orders)               AS raw_orders,
       (SELECT COUNT(*) FROM analytics.orders_enriched) AS enriched_rows;

-- 2f. Item-level view with English category names (for category analysis)
CREATE OR REPLACE VIEW analytics.items_enriched AS
SELECT
  i.order_id,
  i.order_item_id,
  i.product_id,
  i.seller_id,
  i.price,
  i.freight_value,
  COALESCE(t.product_category_name_english, p.product_category_name, 'unknown') AS category
FROM raw.order_items i
LEFT JOIN raw.products p             ON p.product_id = i.product_id
LEFT JOIN raw.category_translation t ON t.product_category_name = p.product_category_name;
