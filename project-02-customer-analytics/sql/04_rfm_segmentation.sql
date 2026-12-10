-- =====================================================================
-- PROJECT 2 · STEP 04 — RFM segmentation (PostgreSQL)
--
-- R = Recency   : days since last delivered order (relative to a SNAPSHOT date)
-- F = Frequency : number of distinct delivered orders
-- M = Monetary  : total payment_value of delivered orders
--
-- Snapshot date = 1 day after the last purchase in the data (so recency ≥ 1).
--
-- ⚠️ Real-data lesson: most Olist customers buy only ONCE. NTILE(5) on frequency would
--    split identical "1 order" customers into different scores at random. So:
--      R and M → quantile scores (NTILE 5)
--      F       → transparent RULE-BASED score (1 order = 1, 2 orders = 4, 3+ orders = 5)
--    Explain this choice in docs/rfm_methodology.md — interviewers love seeing it.
-- =====================================================================

CREATE OR REPLACE VIEW analytics.customer_rfm AS
WITH delivered AS (
  SELECT customer_unique_id, order_id, order_purchase_timestamp, payment_value
  FROM analytics.orders_enriched
  WHERE order_status = 'delivered'
    AND payment_value IS NOT NULL
),
snapshot AS (
  SELECT (MAX(order_purchase_timestamp)::date + 1) AS snapshot_date FROM delivered
),
rfm_raw AS (
  SELECT
    d.customer_unique_id,
    MIN(d.order_purchase_timestamp)::date                      AS first_order_date,
    MAX(d.order_purchase_timestamp)::date                      AS last_order_date,
    s.snapshot_date - MAX(d.order_purchase_timestamp)::date    AS recency_days,
    COUNT(DISTINCT d.order_id)                                 AS frequency,
    ROUND(SUM(d.payment_value), 2)                             AS monetary
  FROM delivered d
  CROSS JOIN snapshot s
  GROUP BY d.customer_unique_id, s.snapshot_date
),
scored AS (
  SELECT
    *,
    NTILE(5) OVER (ORDER BY recency_days DESC)  AS r_score,   -- most recent → 5
    CASE WHEN frequency >= 3 THEN 5
         WHEN frequency  = 2 THEN 4
         ELSE 1 END                             AS f_score,
    NTILE(5) OVER (ORDER BY monetary ASC)       AS m_score    -- highest spend → 5
  FROM rfm_raw
)
SELECT
  *,
  CONCAT(r_score, f_score, m_score) AS rfm_code,
  CASE
    WHEN f_score >= 4 AND r_score >= 4                 THEN 'Champions'          -- repeat & recent
    WHEN f_score >= 4 AND r_score  = 3                 THEN 'Loyal'              -- repeat, fairly recent
    WHEN f_score >= 4 AND r_score <= 2                 THEN 'At Risk'            -- were repeat buyers, gone quiet
    WHEN f_score  = 1 AND r_score >= 4 AND m_score >= 4 THEN 'New High-Value'    -- one recent big order
    WHEN f_score  = 1 AND r_score >= 4                 THEN 'New'                -- one recent order
    WHEN f_score  = 1 AND r_score  = 3                 THEN 'Needs Attention'
    WHEN f_score  = 1 AND r_score <= 2 AND m_score >= 4 THEN 'Can''t Lose (one-time high value)'
    ELSE                                                    'Hibernating'        -- one old, small order
  END AS segment
FROM scored;

-- 4a. Segment summary: size, value, share of revenue
SELECT
  segment,
  COUNT(*)                                                       AS customers,
  ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2)             AS pct_customers,
  ROUND(SUM(monetary), 2)                                        AS revenue,
  ROUND(100.0 * SUM(monetary) / SUM(SUM(monetary)) OVER (), 2)   AS pct_revenue,
  ROUND(AVG(recency_days), 0)                                    AS avg_recency_days,
  ROUND(AVG(frequency), 2)                                       AS avg_frequency,
  ROUND(AVG(monetary), 2)                                        AS avg_monetary
FROM analytics.customer_rfm
GROUP BY segment
ORDER BY revenue DESC;

-- 4b. Threshold transparency: what recency range does each R score cover?
SELECT r_score, MIN(recency_days) AS min_days, MAX(recency_days) AS max_days, COUNT(*) AS customers
FROM analytics.customer_rfm GROUP BY r_score ORDER BY r_score;

SELECT m_score, MIN(monetary) AS min_value, MAX(monetary) AS max_value, COUNT(*) AS customers
FROM analytics.customer_rfm GROUP BY m_score ORDER BY m_score;
-- ✍️ Copy these ranges into docs/rfm_methodology.md so anyone can reproduce your segments.

-- 4c. Pareto check: what share of revenue comes from the top 20% of customers?
WITH ranked AS (
  SELECT monetary, NTILE(5) OVER (ORDER BY monetary DESC) AS quintile FROM analytics.customer_rfm
)
SELECT ROUND(100.0 * SUM(monetary) FILTER (WHERE quintile = 1) / SUM(monetary), 1) AS top20pct_revenue_share
FROM ranked;
