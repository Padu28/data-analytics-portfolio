-- =====================================================================
-- PROJECT 3 · STEP 01 — Assignment integrity checks
-- Trust NOTHING until these pass (or until problems are explained and cleaned).
-- Design: control → old_page, treatment → new_page, randomisation unit = user, 50/50 split.
-- =====================================================================

-- 1a. Group × page cross-tab: off-diagonal cells are MISALIGNED exposures
SELECT variant_group, landing_page, COUNT(*) AS rows
FROM raw.ab_data
GROUP BY variant_group, landing_page
ORDER BY variant_group, landing_page;

-- 1b. Misaligned rows count
SELECT COUNT(*) AS misaligned_rows
FROM raw.ab_data
WHERE (variant_group = 'control'   AND landing_page <> 'old_page')
   OR (variant_group = 'treatment' AND landing_page <> 'new_page');

-- 1c. Users with more than one row (one user must have exactly one assignment)
SELECT COUNT(*) AS users_with_multiple_rows
FROM (SELECT user_id FROM raw.ab_data GROUP BY user_id HAVING COUNT(*) > 1) t;

-- 1d. Users assigned to BOTH groups (serious contamination)
SELECT COUNT(*) AS users_in_both_groups
FROM (SELECT user_id FROM raw.ab_data GROUP BY user_id HAVING COUNT(DISTINCT variant_group) > 1) t;

-- 1e. Invalid values
SELECT
  COUNT(*) FILTER (WHERE converted NOT IN (0, 1))                     AS bad_converted,
  COUNT(*) FILTER (WHERE variant_group NOT IN ('control','treatment')) AS bad_group,
  COUNT(*) FILTER (WHERE user_id IS NULL OR event_ts IS NULL)          AS null_keys
FROM raw.ab_data;

-- 1f. Users per group in the RAW data (first look at the split)
SELECT variant_group, COUNT(DISTINCT user_id) AS users
FROM raw.ab_data
GROUP BY variant_group;

-- ✍️ Record all results in docs/statistical_report.md → "Integrity checks".
