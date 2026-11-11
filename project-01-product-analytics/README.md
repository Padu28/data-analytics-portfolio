# Project 1 — E-commerce Product Funnel & Retention Analytics

> **Portfolio level:** Flagship · **Tools:** Google BigQuery (SQL) · Python (Pandas, Matplotlib, Seaborn, SciPy) · Power BI

![Power BI dashboard — executive overview](screenshots/Executive%20Overview.png)

## Business problem
An online merchandise store wants to know **where users abandon the shopping journey** and **which user and traffic segments
show stronger engagement and purchase behaviour**, so the product team can prioritise what to investigate and test next.

## Questions answered
1. How many users view products, add to cart, begin checkout and purchase — and where is the biggest drop-off?
2. How do conversion rates differ by **device**, **traffic medium**, **category** and **product**?
3. Do users come back after their first visit? (weekly cohort retention)
4. How did traffic and revenue move through the holiday season?

## Dataset
- **Source:** [Google Analytics 4 sample ecommerce dataset](https://developers.google.com/analytics/bigquery/web-ecommerce-demo-dataset) (Google Merchandise Store)
- **BigQuery table:** `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
- **Size:** 4,295,584 events · 270,154 users · 1 Nov 2020 – 31 Jan 2021 (92 days)
- **Grain:** one row per event
- **Important:** historical and **obfuscated** (`<Other>`, `(data deleted)`, `(not set)`, altered amounts). Not current Google business data.

### Two analysis windows (key data-quality decision)
| Window | Dates | Used for |
|---|---|---|
| Full sample | 1 Nov 2020 – 31 Jan 2021 | Traffic, users, retention |
| **Clean ecommerce window** | **26 Nov 2020 – 25 Jan 2021** (61 days) | Funnels, transactions, segments, categories, products |

A tracking-gap check (`sql/06`, 6e) found `add_to_cart` was **not recorded on 23 days before 26 Nov** (0 carts while 100+ users checked out)
and transaction IDs **collapse after 25 Jan**. Using all 92 days would have understated view → cart (20.5% instead of **27.6%**).

## Key findings
*(Full list with evidence and caveats: [`docs/findings_and_recommendations.md`](docs/findings_and_recommendations.md))*

1. **The biggest drop-off is view → cart.** Of 40,910 product viewers, 27.6% added to cart, 12.2% began checkout and **6.3%** purchased. 72.4% of viewers never add anything to cart.
2. **Device doesn't matter; product does.** Desktop (6.20%) and mobile (6.51%) convert the same (z = −1.24, p = 0.22). Product-level conversion varies ~12×: e.g. Utility BackPack 0.80% (3,382 viewers) vs NYC Campus Zip Hoodie 9.56% (544 viewers).
3. **Apparel drives revenue.** $112,806 = 45.4% of $248,541 item revenue; Apparel, New and Bags = 60.4%.
4. **Strong holiday seasonality.** Revenue peaked on Cyber Monday (~$12k) and 7–16 Dec, then fell ~80% while traffic fell ~47% — conversion dropped more than traffic.
5. **Retention is low, and lower for holiday shoppers.** Week-1 retention was 5.1–6.7% for November cohorts but only 2.5–3.3% for December cohorts.

## Recommendations
1. **A/B test** product-page improvements for high-traffic, low-conversion products (primary metric: view → cart).
2. **Test** more visibility for high-converting, low-traffic products (revenue per visitor).
3. **Fix tracking first:** ~18% of checkouts have no `add_to_cart` event in every device and channel, and category labels differ between view and purchase events.
4. **Test** a January re-engagement message for December first-time visitors, with a holdout group.

## Power BI dashboard
4 interactive pages with device and channel slicers (`product_funnel_dashboard.pbix`).

| Executive overview | Conversion funnel |
|---|---|
| ![Overview](screenshots/Executive%20Overview.png) | ![Funnel](screenshots/Conversion%20Funnel.png) |

| Retention | Segments & categories |
|---|---|
| ![Retention](screenshots/Rentation.png) | ![Segments](screenshots/Segments.png) |

## Python charts (validation notebook)
| Closed funnel | Weekly cohort retention |
|---|---|
| ![Funnel](screenshots/nb_funnel.png) | ![Cohort heatmap](screenshots/nb_cohort_heatmap.png) |

| Daily revenue | Daily user-days |
|---|---|
| ![Daily revenue](screenshots/nb_daily_revenue.png) | ![Daily users](screenshots/nb_daily_users.png) |

![Conversion by device and channel](screenshots/nb_segments.png)

## Method
- Explored the nested GA4 schema (`UNNEST` of `event_params` and `items`) and wrote a [data dictionary](docs/data_dictionary.md).
- Defined every metric (numerator, denominator, grain, window) **before** querying — [metric definitions & decisions log](docs/metric_definitions.md).
- Built user-level (open & closed) and session-level funnels with CTEs and window functions (`LAG`, `FIRST_VALUE`, `RANK`, `ARRAY_AGG … LIMIT 1`).
- Ran data-quality checks that changed the analysis: tracking gaps → clean window; `(not set)` transaction IDs → `NULLIF`; inconsistent category labels → purchase-only category analysis; a `HAVING` filter that hid 16.8% of revenue → removed.
- Tested hypotheses instead of assuming them (e.g. multi-visit carts explained only 19.5% of checkouts without a cart).
- Validated SQL results in Python (assertions + recalculated funnel), cross-checked dashboard totals, and used two-proportion z-tests for segment differences.

## Repository structure
| Path | Contents |
|---|---|
| `sql/01–07` | Numbered BigQuery SQL, run in order (results noted in comments) |
| `notebooks/01_validation_and_eda.ipynb` | Validation checks, charts, significance test |
| `docs/` | Data dictionary, metric definitions & decisions, findings & recommendations, tracking-gap evidence |
| `powerbi/` | Dashboard spec and DAX measures |
| `product_funnel_dashboard.pbix` | Power BI dashboard file |
| `screenshots/` | Dashboard images and notebook charts |
| `data/` | CSV exports (git-ignored; see `data/README.md`) |

## Reproduction steps
1. Open [BigQuery](https://console.cloud.google.com/bigquery) (free Sandbox) and create a project.
2. Run `sql/` files in order. Save the exports listed in `sql/07` with **Save results → CSV** into `data/`.
3. `pip install -r ../requirements.txt`, then run the notebook top to bottom.
4. Power BI: open `product_funnel_dashboard.pbix`, or load the CSVs from `data/` and follow `powerbi/dashboard_spec.md`.

## Limitations
- Obfuscated sample: ~19% of users have `<Other>` acquisition medium; some amounts are altered (price × qty ≠ item revenue).
- Ecommerce tracking incomplete in Nov 2020 and late Jan 2021 → ecommerce metrics use a 61-day window.
- ~18% of checkout users have no `add_to_cart` event even in the clean window → cart-step rates are approximate.
- Category taxonomy is inconsistent between events and mixes product types with merchandising labels.
- One holiday season, 3 months → short-term retention only; findings are associations, not causal effects.