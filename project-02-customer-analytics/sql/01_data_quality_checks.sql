-- =====================================================================
-- PROJECT 2 · STEP 01 — Data quality checks (PostgreSQL)
-- Record every result in docs/data_quality_report.md. Decide & document how you handle each issue.
-- =====================================================================

-- 1a. Primary-key candidates: is each "id" really unique?
SELECT 'orders.order_id'           AS key_checked, COUNT(*) AS row_count, COUNT(DISTINCT order_id)    AS distinct_values FROM raw.orders
UNION ALL SELECT 'customers.customer_id',          COUNT(*), COUNT(DISTINCT customer_id)        FROM raw.customers
UNION ALL SELECT 'customers.customer_unique_id',   COUNT(*), COUNT(DISTINCT customer_unique_id) FROM raw.customers
UNION ALL SELECT 'products.product_id',            COUNT(*), COUNT(DISTINCT product_id)         FROM raw.products
UNION ALL SELECT 'sellers.seller_id',              COUNT(*), COUNT(DISTINCT seller_id)          FROM raw.sellers
UNION ALL SELECT 'order_reviews.review_id',        COUNT(*), COUNT(DISTINCT review_id)          FROM raw.order_reviews
UNION ALL SELECT 'order_reviews.order_id',         COUNT(*), COUNT(DISTINCT order_id)           FROM raw.order_reviews;
-- ✍️ Expect: customer_unique_id has FEWER distinct values than customer_id → some people have several customer_ids.
--           review rows > distinct order_id → some orders have more than one review (must dedupe before joining).

-- 1b. Composite keys
SELECT COUNT(*) AS rows, COUNT(DISTINCT (order_id, order_item_id))     AS distinct_keys FROM raw.order_items;
SELECT COUNT(*) AS rows, COUNT(DISTINCT (order_id, payment_sequential)) AS distinct_keys FROM raw.order_payments;

-- 1c. Missing values in orders (timestamps are often NULL for undelivered orders — that's expected)
SELECT
  COUNT(*)                                                         AS orders,
  COUNT(*) FILTER (WHERE order_approved_at IS NULL)                AS null_approved,
  COUNT(*) FILTER (WHERE order_delivered_carrier_date IS NULL)     AS null_carrier,
  COUNT(*) FILTER (WHERE order_delivered_customer_date IS NULL)    AS null_delivered,
  COUNT(*) FILTER (WHERE order_estimated_delivery_date IS NULL)    AS null_estimated
FROM raw.orders;

-- 1d. NULL delivery date by status → is missing data explained by status?
SELECT order_status,
       COUNT(*) AS orders,
       COUNT(*) FILTER (WHERE order_delivered_customer_date IS NULL) AS no_delivery_date
FROM raw.orders
GROUP BY order_status
ORDER BY orders DESC;
-- ✍️ A 'delivered' order with no delivery date is an anomaly → exclude from delivery-time analysis.

-- 1e. Orphan records (child rows whose parent doesn't exist)
SELECT 'orders without customer' AS check_name, COUNT(*) AS bad_rows
FROM raw.orders o LEFT JOIN raw.customers c ON c.customer_id = o.customer_id WHERE c.customer_id IS NULL
UNION ALL
SELECT 'items without order', COUNT(*)
FROM raw.order_items i LEFT JOIN raw.orders o ON o.order_id = i.order_id WHERE o.order_id IS NULL
UNION ALL
SELECT 'items without product', COUNT(*)
FROM raw.order_items i LEFT JOIN raw.products p ON p.product_id = i.product_id WHERE p.product_id IS NULL
UNION ALL
SELECT 'orders without payment', COUNT(*)
FROM raw.orders o LEFT JOIN (SELECT DISTINCT order_id FROM raw.order_payments) p ON p.order_id = o.order_id WHERE p.order_id IS NULL
UNION ALL
SELECT 'orders without items', COUNT(*)
FROM raw.orders o LEFT JOIN (SELECT DISTINCT order_id FROM raw.order_items) i ON i.order_id = o.order_id WHERE i.order_id IS NULL;

-- 1f. Invalid / illogical dates
SELECT
  COUNT(*) FILTER (WHERE order_delivered_customer_date < order_purchase_timestamp) AS delivered_before_purchase,
  COUNT(*) FILTER (WHERE order_approved_at < order_purchase_timestamp)             AS approved_before_purchase,
  COUNT(*) FILTER (WHERE order_delivered_carrier_date > order_delivered_customer_date) AS carrier_after_customer
FROM raw.orders;

-- 1g. Date range of the data (and is the last month complete?)
SELECT DATE_TRUNC('month', order_purchase_timestamp)::date AS month, COUNT(*) AS orders
FROM raw.orders
GROUP BY 1 ORDER BY 1;
-- ✍️ Look at the first and last months: very few orders = partial months → exclude from trend charts.

-- 1h. Payment value vs item value: do they reconcile per order?
WITH items AS (SELECT order_id, SUM(price + freight_value) AS item_total FROM raw.order_items GROUP BY order_id),
     pays  AS (SELECT order_id, SUM(payment_value) AS paid_total FROM raw.order_payments GROUP BY order_id)
SELECT
  COUNT(*)                                                    AS orders_compared,
  COUNT(*) FILTER (WHERE ABS(i.item_total - p.paid_total) > 1) AS mismatch_over_1,
  ROUND(AVG(p.paid_total - i.item_total), 2)                  AS avg_difference
FROM items i JOIN pays p USING (order_id);
-- ✍️ Differences can come from installment interest/vouchers. Decide which one is your "revenue" and document it.

-- 1i. Products with missing category
SELECT COUNT(*) FILTER (WHERE product_category_name IS NULL) AS products_no_category, COUNT(*) AS products
FROM raw.products;
