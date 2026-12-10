# Power BI dashboard spec — Project 3 (3 pages)

Save as **`ab_test_dashboard.pbix`**. Screenshots → `../screenshots/`.

**Theme:** View → Themes → Browse for themes → `experiment_lab_theme.json` (indigo / amber / slate, distinct from Projects 1 and 2).

**Expected values:** control 143,293 users, 12.02%; treatment 143,397 users, 11.87%; lift −0.14 pp; p = 0.23; decision "DO NOT SHIP".

## Data
| Table | CSV | Notes |
|---|---|---|
| `ab_users` | `ab_users_clean.csv` | 1 row per clean user |
| `ab_daily` | `ab_daily.csv` | date × variant |
| `ab_summary` | `ab_results_summary.csv` | p-value, CI, decision from the notebook (Power BI doesn't do stats tests well — compute in Python, display here) |
| `sim_users` (page 3) | `SIMULATED_experiment_data.csv` | ⚠️ label every visual "Simulated data" |

## Page 1 — Experiment overview
- Cards: Control users · Treatment users · Control conversion % · Treatment conversion % · Absolute lift (pp) · Relative lift %
- Card: p-value and decision text (from `ab_summary`)
- Text box: hypothesis, metric, α, MDE, dates (from the brief)

## Page 2 — Variant comparison
- Clustered column: conversion % by variant, with error bars (Analytics pane → Error bars, using CI measures)
- Line: cumulative conversion % by date, one line per variant
- Column: daily users by variant (instrumentation check) + treatment share % line
- Small table: integrity checks & exclusion waterfall

## Page 3 — Segment analysis (⚠️ SIMULATED)
- Bar: lift by device with CI; table: n, rates, p, significant-after-Bonferroni
- Card: guardrail (checkout error) lift and status
- Large banner text: "SIMULATED DATA — methods demonstration only"
