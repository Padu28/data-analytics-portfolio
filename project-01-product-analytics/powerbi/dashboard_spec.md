# Power BI dashboard spec — Project 1 (4 pages)

Save your file here as **`product_funnel_dashboard.pbix`**. Screenshots go in `../screenshots/`.

## Data model (keep it simple — star schema)
| Table | Source CSV | Role |
|---|---|---|
| `fact_daily` | `daily_kpis.csv` | Fact (date × device × medium) |
| `fact_funnel_segment` | `funnel_by_segment.csv` | Fact (segment rows) |
| `fact_funnel_overall` | `funnel_overall.csv` | Fact (4 funnel steps) |
| `fact_cohort` | `cohort_retention.csv` | Fact (cohort × week) |
| `fact_category` | `category_performance.csv` | Fact (category) |
| `dim_date` | Created with DAX (see `DAX_measures.md`) | Dimension → relate `dim_date[Date]` 1-to-many `fact_daily[event_date]` |

**Power Query steps:** set data types (dates as Date, counts as Whole Number, revenue as Decimal) · rename columns to friendly names · remove blank rows.

## Page 1 — Executive overview → *"What is happening overall?"*
- KPI cards: Active users · Purchasers · Transactions · Revenue (USD) · User purchase rate %
- Line chart: daily active users + 7-day average (or purchasers)
- Line chart: daily revenue
- Slicers: date range, device category, acquisition medium
- Text box: date coverage "Nov 2020 – Jan 2021, GA4 obfuscated sample"

## Page 2 — Conversion funnel → *"Where do users leave the journey?"*
- Funnel visual (or horizontal bar chart sorted by step order) from `fact_funnel_overall` closed users
- Cards: view→cart %, cart→checkout %, checkout→purchase %, overall %
- Table: step, users, step conversion %, drop-off %
- Subtitle stating definition: "User-level closed funnel, 1 Nov 2020 – 31 Jan 2021"

## Page 3 — Retention → *"Do users return after first activity?"*
- **Matrix** visual: rows = cohort_week, columns = week_number, values = retention_pct
  → Conditional formatting → Background colour (gradient) = cohort heatmap
- Column: cohort_users (so viewers see cohort size)
- Line chart: returning share % over time (optional)
- Note box: first cohort is partial / inflated; later cohorts have fewer weeks

## Page 4 — Acquisition & devices → *"Which segments behave differently?"*
- Clustered bar: view→purchase % by device; by acquisition medium
- Table: segment, users, each step rate (conditional formatting data bars)
- Bar chart: item revenue by category (top 10) + viewer→purchaser %
- Drill-through (optional): right-click a category → detail page

## Design rules
- One colour for the main metric, grey for context; consistent number formats (%, 1 decimal; USD 0 decimals)
- Every page title is a **question**, every visual has a clear title
- No pie charts with > 4 slices, no 3D, y-axis starts at 0 for bars
- **Reconcile:** revenue card must equal SQL total from `06_validation_checks.sql`
