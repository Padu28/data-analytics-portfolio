-- =====================================================================
-- PROJECT 3 · STEP 05 — Export clean tables for Power BI (run with psql from the project folder)
-- =====================================================================

-- User-level clean table (small enough for Power BI)
\copy (SELECT user_id, variant_group, landing_page, assignment_date, converted FROM analytics.ab_users) TO 'data/ab_users_clean.csv' WITH (FORMAT csv, HEADER true)

-- Daily summary
\copy (SELECT assignment_date, variant_group, COUNT(*) AS users, SUM(converted) AS conversions FROM analytics.ab_users GROUP BY 1, 2 ORDER BY 1, 2) TO 'data/ab_daily.csv' WITH (FORMAT csv, HEADER true)

-- The statistical summary (p-value, CI) is written by the notebook to data/ab_results_summary.csv
