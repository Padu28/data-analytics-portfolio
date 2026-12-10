-- =====================================================================
-- PROJECT 2 · STEP 00 — Create raw tables and load the Olist CSVs (PostgreSQL)
--
-- Principle: keep RAW data exactly as downloaded (schema "raw"),
--            build CLEAN analytical views separately (schema "analytics", file 02).
--
-- HOW TO RUN (psql):  open a terminal in the project-02-customer-analytics folder, then
--     psql -d olist -f sql/00_create_raw_tables.sql
--   (create the database first:  createdb olist)
-- pgAdmin users: run the CREATE TABLE part, then right-click each table → Import/Export Data
--   → choose the CSV → Format csv → Header ON.
-- =====================================================================

CREATE SCHEMA IF NOT EXISTS raw;

DROP TABLE IF EXISTS raw.customers, raw.orders, raw.order_items, raw.order_payments,
                     raw.order_reviews, raw.products, raw.sellers, raw.category_translation CASCADE;

CREATE TABLE raw.customers (
    customer_id              TEXT,   -- one per ORDER (!) — see data_model.md
    customer_unique_id       TEXT,   -- the real person
    customer_zip_code_prefix TEXT,   -- TEXT keeps leading zeros
    customer_city            TEXT,
    customer_state           TEXT
);

CREATE TABLE raw.orders (
    order_id                      TEXT,
    customer_id                   TEXT,
    order_status                  TEXT,
    order_purchase_timestamp      TIMESTAMP,
    order_approved_at             TIMESTAMP,
    order_delivered_carrier_date  TIMESTAMP,
    order_delivered_customer_date TIMESTAMP,
    order_estimated_delivery_date TIMESTAMP
);

CREATE TABLE raw.order_items (
    order_id            TEXT,
    order_item_id       INT,          -- 1, 2, 3 … line number within the order
    product_id          TEXT,
    seller_id           TEXT,
    shipping_limit_date TIMESTAMP,
    price               NUMERIC(10,2),
    freight_value       NUMERIC(10,2)
);

CREATE TABLE raw.order_payments (
    order_id             TEXT,
    payment_sequential   INT,         -- an order can be paid in several parts
    payment_type         TEXT,
    payment_installments INT,
    payment_value        NUMERIC(10,2)
);

CREATE TABLE raw.order_reviews (
    review_id               TEXT,
    order_id                TEXT,
    review_score            INT,
    review_comment_title    TEXT,
    review_comment_message  TEXT,
    review_creation_date    TIMESTAMP,
    review_answer_timestamp TIMESTAMP
);

CREATE TABLE raw.products (
    product_id                 TEXT,
    product_category_name      TEXT,
    product_name_lenght        INT,   -- (sic) spelling as in the source file
    product_description_lenght INT,
    product_photos_qty         INT,
    product_weight_g           INT,
    product_length_cm          INT,
    product_height_cm          INT,
    product_width_cm           INT
);

CREATE TABLE raw.sellers (
    seller_id              TEXT,
    seller_zip_code_prefix TEXT,
    seller_city            TEXT,
    seller_state           TEXT
);

CREATE TABLE raw.category_translation (
    product_category_name         TEXT,
    product_category_name_english TEXT
);

-- ---------- Load (psql meta-commands; paths are relative to where you started psql) ----------
\copy raw.customers            FROM 'data/olist_customers_dataset.csv'        WITH (FORMAT csv, HEADER true)
\copy raw.orders               FROM 'data/olist_orders_dataset.csv'           WITH (FORMAT csv, HEADER true)
\copy raw.order_items          FROM 'data/olist_order_items_dataset.csv'      WITH (FORMAT csv, HEADER true)
\copy raw.order_payments       FROM 'data/olist_order_payments_dataset.csv'   WITH (FORMAT csv, HEADER true)
\copy raw.order_reviews        FROM 'data/olist_order_reviews_dataset.csv'    WITH (FORMAT csv, HEADER true)
\copy raw.products             FROM 'data/olist_products_dataset.csv'         WITH (FORMAT csv, HEADER true)
\copy raw.sellers              FROM 'data/olist_sellers_dataset.csv'          WITH (FORMAT csv, HEADER true)
\copy raw.category_translation FROM 'data/product_category_name_translation.csv' WITH (FORMAT csv, HEADER true)

-- Row counts — record these in docs/data_quality_report.md (Table inventory)
SELECT 'customers' AS table_name, COUNT(*) AS row_count FROM raw.customers
UNION ALL SELECT 'orders',               COUNT(*) FROM raw.orders
UNION ALL SELECT 'order_items',          COUNT(*) FROM raw.order_items
UNION ALL SELECT 'order_payments',       COUNT(*) FROM raw.order_payments
UNION ALL SELECT 'order_reviews',        COUNT(*) FROM raw.order_reviews
UNION ALL SELECT 'products',             COUNT(*) FROM raw.products
UNION ALL SELECT 'sellers',              COUNT(*) FROM raw.sellers
UNION ALL SELECT 'category_translation', COUNT(*) FROM raw.category_translation;
-- (The geolocation file is not needed for this project.)
