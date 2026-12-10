# Project 2 — Customer Segmentation, Repeat Purchase & Delivery Experience

> **Tools:** PostgreSQL · Python (Pandas, SciPy, Matplotlib, Seaborn) · Power BI
> **Data:** Olist Brazilian e-commerce marketplace — 99,441 orders, 96,096 customers, 8 related tables (2016–2018)

![Late deliveries get much worse reviews](screenshots/nb_review_by_delay.png)

## Business problem
A Brazilian marketplace wants to know **which customers drive value**, **why so few come back**, and **how delivery experience relates to review scores**, so it can decide where to spend on retention marketing and logistics.

## Questions answered
1. What are revenue, orders, AOV and the repeat-purchase rate, and how did they trend?
2. How do customers split into RFM segments, and who holds the revenue?
3. When (if ever) do customers come back?
4. Are late deliveries associated with worse reviews? Where are deliveries late?

## Key findings
*(Full list with evidence and caveats: [`docs/recommendations.md`](docs/recommendations.md))*

1. **Customers almost never come back.** Only **3.0%** of 93,358 customers ordered again, and **29.6%** of those "repeat" orders were placed the same day (split baskets). Excluding them, the **median gap is 71 days**.
2. **Revenue depends on one-time big spenders.** Two one-time, high-value RFM segments are **30.2% of customers but 55.7% of revenue**. The top 20% of customers bring **53.5%** of revenue.
3. **Late delivery is strongly associated with bad reviews.** **62.4%** of late orders get a 1–2★ review vs **9.3%** of on-time orders (χ², p < 0.001). The average review drops from **4.31** (7+ days early) to **1.70** (8+ days late).
4. **Delivery estimates are padded, yet 6.8% of orders still arrive late.** 78.9% of orders arrive 7+ days early. Lateness is concentrated in the North/Northeast: **20.8%** late in AL vs **4.4%** in SP.
5. **Strong growth.** Monthly revenue rose from R$0.13M (Jan 2017) to ~R$1.0–1.13M in 2018, peaking at **R$1.15M in Nov 2017** (Black Friday, +53.6% month on month).

## Recommendations
1. **Second-order programme** for new customers within 30–60 days of their first order, tested against a 10% holdout.
2. **Win-back campaign** for the 13,763 "Can't Lose" one-time high spenders (27.5% of revenue).
3. **Fix logistics in the worst states first** (AL, MA, SE, PI, CE) and set state-specific delivery promises.
4. **A/B test more accurate delivery estimates**, using the late rate as a guardrail.

## Power BI dashboard (4 pages)
Custom "Olist Marketplace" theme (teal / coral / sand). File: [`powerbi/customer_analytics_dashboard.pbix`](powerbi/customer_analytics_dashboard.pbix)

**1 · Customer overview:** KPI cards, monthly revenue and orders (complete months only), revenue by state, payment-type slicer
![Customer overview](screenshots/pbi_p1_customer_overview.png)

**2 · RFM segments:** customers per segment, share of customers vs share of revenue, Recency × Monetary heatmap, segment summary
![RFM segments](screenshots/pbi_p2_rfm_segments.png)

**3 · Retention & churn risk:** cohort retention heatmap, month-1 retention 0.48%, 59.3% inactive for 180+ days
![Retention](screenshots/pbi_p3_retention_churn.png)

**4 · Customer experience:** review score and low-review % by delivery delay, late rate by state (300+ orders), lowest-rated categories (100+ orders)
![Customer experience](screenshots/pbi_p4_customer_experience.png)

Dashboard totals reconcile with SQL: revenue R$15.42M, repeat rate 3.00%, late rate 6.77%, low-review rate 79.3% for 8+ days late. Category review averages are order-level, so office_furniture shows 3.62 (3.64 in the item-level analysis).

## Notebook charts
| RFM segments: customers vs revenue | Pareto curve & days between repeat orders |
|---|---|
| ![RFM](screenshots/nb_rfm_segments.png) | ![Pareto](screenshots/nb_pareto_and_repeat_gap.png) |

| Orders & monthly revenue | Recency × monetary grid |
|---|---|
| ![Trend](screenshots/nb_status_and_trend.png) | ![RM grid](screenshots/nb_rm_grid.png) |

## Method
- **Relational model:** loaded 8 raw tables into PostgreSQL (`raw` schema) and built clean views (`analytics` schema). See the [data model](docs/data_model.md).
- **No join fan-out:** aggregated items, payments and reviews to one row per order *before* joining; verified 99,441 rows in = 99,441 out.
- **Correct customer key:** used `customer_unique_id`, because `customer_id` is created per order (2,997 people have several).
- **RFM:** quintile R and M scores, and a rule-based F score because 97% of customers have one order. See the [methodology](docs/rfm_methodology.md).
- **Statistics:** chi-square test of late delivery vs low review (association, not causation).
- **Validation:** every key number was recomputed in Pandas and matched SQL exactly. See the [data quality report](docs/data_quality_report.md).

## Repository structure
| Path | Contents |
|---|---|
| `sql/00–07` | Load, quality checks, analytical views, KPIs, RFM, cohorts, delivery vs reviews, Power BI export |
| `notebooks/01_load_validate_eda.ipynb` | Join validation, EDA, chi-square test |
| `notebooks/02_rfm_segmentation.ipynb` | RFM in Pandas, reconciliation with SQL, Pareto and repeat-gap charts |
| `docs/` | Data model, data quality report, RFM methodology, findings & recommendations |
| `powerbi/` | `customer_analytics_dashboard.pbix`, dashboard spec, DAX measures, custom theme (`olist_marketplace_theme.json`) |
| `screenshots/` | Charts and dashboard images |
| `data/` | Raw and exported CSVs (git-ignored; see `data/README.md`) |

## Reproduction steps
1. Download the [Olist dataset](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) into `data/`.
2. `createdb olist`, then from this folder: `psql -d olist -f sql/00_create_raw_tables.sql`, then files 01 → 07 in order.
3. `pip install -r ../requirements.txt` → run both notebooks.
4. Power BI: open `powerbi/customer_analytics_dashboard.pbix` (update the CSV paths under Transform data → Data source settings if your folder differs), or rebuild from `powerbi/dashboard_spec.md`.

## Limitations
- Observational data: delivery–review results are associations, possibly confounded by seller, product or region.
- Low repeat rate partly reflects short follow-up for recent customers (data ends Aug 2018).
- Revenue = `payment_value` (includes freight and installment interest).
- Partial months (2016, Sep–Oct 2018) excluded from trends.
