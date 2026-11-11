# data/ — Project 1

The raw GA4 data stays in BigQuery (it's millions of events — **do not download it**).

Put the **small CSV exports** from `sql/07_powerbi_export.sql` here:

| File name (use exactly) | Comes from | Used by |
|---|---|---|
| `daily_kpis.csv` | 07 · Export A | notebook + Power BI |
| `funnel_by_segment.csv` | 07 · Export B | notebook + Power BI |
| `cohort_retention.csv` | 07 · Export C | notebook + Power BI |
| `category_performance.csv` | 07 · Export D | Power BI |

How to export: run the query in BigQuery → **Save results** → **CSV (local file)** → rename and move here.

CSV files in this folder are ignored by Git (see `.gitignore`). That's intended — your README explains how to recreate them.
