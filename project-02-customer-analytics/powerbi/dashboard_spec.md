# Power BI dashboard spec — Project 2 (4 pages)

Save as **`customer_analytics_dashboard.pbix`** in this folder. Screenshots → `../screenshots/`.

**Theme:** View → Themes → Browse for themes → `olist_marketplace_theme.json` (teal / coral / sand, distinct from Project 1).
**Data:** `data/fact_orders.csv`, `data/dim_customer.csv`, `data/fact_items.csv`, `data/cohort_retention.csv`.

## Data model (star schema)
```
dim_customer (customer_unique_id, segment, r/f/m scores …)
      │ 1
      │
      ▼ *
fact_orders (order_id, customer_unique_id, purchase_date, payment_value, review_score, is_late …)
      │ 1                         ▲ *
      ▼ *                         │ 1
fact_items (order_id, category …)   dim_date (Date)  ← relate to fact_orders[purchase_date]
```
- Relationships: single direction, dimension → fact. `fact_items[order_id]` → `fact_orders[order_id]` (many-to-one).
- Power Query: types (dates, decimals; `is_late` is already 1/0). Leave blank `review_score` as null (not 0!).
- Create `dim_date` with the DAX in `DAX_measures.md`.

## Page 1 — Customer overview
- Cards: Customers · Delivered orders · Revenue · AOV · Repeat-purchase rate
- Line: monthly revenue and orders (exclude partial months via date slicer default)
- Map or bar: revenue by state
- Slicers: date, state, payment type

## Page 2 — RFM segments
- Bar: customers by segment; bar: revenue by segment (same order, same colours per segment)
- Matrix: R score × M score with customer counts (heatmap formatting)
- Table: segment, customers, % customers, revenue, % revenue, avg recency, avg monetary
- Slicer: segment (cross-filters other pages)

## Page 3 — Retention & churn risk
- Cohort matrix from `cohort_retention.csv`: rows cohort_month, columns month_number (filter out 0), values retention_pct, background colour scale
- Column: customers by inactivity group (≤90, 91–180, 181–365, >365 days)
- Card: median days between purchases

## Page 4 — Customer experience
- Column: avg review score by delay band; line overlay: low-review %
- Cards: late delivery rate, avg delivery days
- Bar: late rate by state (top 10, min 300 orders), avg review by category (bottom 10)
- Note: "Association, not causation"

## Quality checklist
- [ ] Revenue card = SQL 3a delivered_revenue
- [ ] Segment totals sum to RFM customer count
- [ ] All % visuals show the denominator in a tooltip
