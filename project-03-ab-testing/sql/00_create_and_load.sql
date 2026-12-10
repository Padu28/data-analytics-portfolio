-- =====================================================================
-- PROJECT 3 · STEP 00 — Load the Kaggle A/B testing data (PostgreSQL)
-- File: data/ab_data.csv  columns: user_id, timestamp, group, landing_page, converted
-- Run from the project-03-ab-testing folder:
--     createdb abtest
--     psql -d abtest -f sql/00_create_and_load.sql
-- Note: "group" and "timestamp" are SQL keywords → we rename them on load.
-- =====================================================================

CREATE SCHEMA IF NOT EXISTS raw;
DROP TABLE IF EXISTS raw.ab_data CASCADE;

CREATE TABLE raw.ab_data (
    user_id       INT,
    event_ts      TIMESTAMP,   -- "timestamp" in the CSV
    variant_group TEXT,        -- "group" in the CSV: 'control' / 'treatment'
    landing_page  TEXT,        -- 'old_page' / 'new_page'
    converted     INT          -- 0 / 1
);

\copy raw.ab_data FROM 'data/ab_data.csv' WITH (FORMAT csv, HEADER true)

SELECT COUNT(*) AS rows_loaded, MIN(event_ts) AS first_ts, MAX(event_ts) AS last_ts FROM raw.ab_data;
