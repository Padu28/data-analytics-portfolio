-- =====================================================================
-- PROJECT 1 · STEP 01 — Explore the GA4 sample dataset (BigQuery / GoogleSQL)
-- Goal: understand dates, size, event names and nested fields BEFORE analysis.
--
-- Key ideas:
--   * events_* is a WILDCARD over daily tables (events_20201101, events_20201102, ...).
--   * _TABLE_SUFFIX filters which daily tables are scanned → controls cost.
--     TIP: while learning, test on ONE day ('20210101') then widen the range.
--   * event_params and items are ARRAYS → you must UNNEST them to read inside.
-- =====================================================================

-- 1a. Date coverage, total events, total users
SELECT
  MIN(PARSE_DATE('%Y%m%d', event_date)) AS first_date,
  MAX(PARSE_DATE('%Y%m%d', event_date)) AS last_date,
  COUNT(*)                              AS total_events,
  COUNT(DISTINCT user_pseudo_id)        AS total_users
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
WHERE _TABLE_SUFFIX BETWEEN '20201101' AND '20210131';


-- 1b. Which events exist and how often? (This tells you what funnel steps are possible.)
SELECT
  event_name,
  COUNT(*)                       AS events,
  COUNT(DISTINCT user_pseudo_id) AS users
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
WHERE _TABLE_SUFFIX BETWEEN '20201101' AND '20210131'
GROUP BY event_name
ORDER BY events DESC;


-- 1c. Look inside the nested event_params array for a few purchase events (one day only = cheap)
--     Each event has many (key, value) pairs. value has string_value / int_value / double_value.
SELECT
  event_name,
  user_pseudo_id,
  ep.key,
  ep.value.string_value,
  ep.value.int_value,
  ep.value.double_value
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_20210101`,
     UNNEST(event_params) AS ep
WHERE event_name = 'purchase'
LIMIT 50;


-- 1d. Which event_params keys exist? (helps you know what you can extract, e.g. ga_session_id)
SELECT ep.key, COUNT(*) AS occurrences
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_20210101`,
     UNNEST(event_params) AS ep
GROUP BY ep.key
ORDER BY occurrences DESC;


-- 1e. Device, traffic source and geo values (check for obfuscated values like '<Other>')
SELECT device.category AS device_category, COUNT(DISTINCT user_pseudo_id) AS users
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
WHERE _TABLE_SUFFIX BETWEEN '20201101' AND '20210131'
GROUP BY 1 ORDER BY 2 DESC;

SELECT traffic_source.medium AS medium, traffic_source.source AS source,
       COUNT(DISTINCT user_pseudo_id) AS users
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
WHERE _TABLE_SUFFIX BETWEEN '20201101' AND '20210131'
GROUP BY 1, 2 ORDER BY 3 DESC
LIMIT 20;


-- 1f. Items array on purchase events: what product fields exist?
SELECT
  ecommerce.transaction_id,
  ecommerce.purchase_revenue_in_usd,
  item.item_name,
  item.item_category,
  item.price_in_usd,
  item.quantity,
  item.item_revenue_in_usd
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_20201215`,
     UNNEST(items) AS item
WHERE event_name = 'purchase'
LIMIT 50;

-- ✍️ After running: record field meanings, types and odd values in docs/data_dictionary.md
--    Questions to answer in your notes:
--    - Is transaction_id ever NULL or '(not set)'? How will that affect counting purchases?
--    - Does one purchase event have one or many items?
--    - Which traffic_source values are obfuscated?
