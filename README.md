# Data Analytics Portfolio — Product & Customer Analytics

> **[Your Name]** · Final-year B.E. Computer Science · Aspiring Data Analyst / Product Analyst
> [LinkedIn](https://linkedin.com/in/YOUR-PROFILE) · [Email](mailto:you@example.com)

Three end-to-end analytics projects covering the full workflow: **business question → SQL → Python → statistics → Power BI dashboard → recommendation**.

| # | Project | Business question | Tools | Status |
|---|---|---|---|---|
| 1 | [E-commerce Product Funnel & Retention](project-01-product-analytics/) | Where do users abandon the shopping journey, and which segments convert and return? | BigQuery SQL, Python, Power BI | 🟡 In progress |
| 2 | [Customer Segmentation, Repeat Purchase & Experience](project-02-customer-analytics/) | Which customers drive value, who is at risk, and how does delivery relate to reviews? | PostgreSQL, Python, Power BI | ⚪ Not started |
| 3 | [A/B Testing & Product Experimentation](project-03-ab-testing/) | Did the new page improve conversion — statistically *and* practically? | SQL, Python (SciPy), Power BI | ⚪ Not started |

*(Update the Status column as you go: ⚪ Not started → 🟡 In progress → 🟢 Published)*

## Skills demonstrated

- **SQL:** joins, CTEs, window functions (ROW_NUMBER, RANK, LAG, NTILE), date logic, funnels, cohorts, nested/repeated fields in BigQuery
- **Python:** Pandas, NumPy, data cleaning, EDA, Matplotlib/Seaborn, validation checks
- **Statistics:** confidence intervals, two-proportion z-test, power / sample size, sample-ratio mismatch, multiple comparisons
- **Product analytics:** metric definitions, conversion funnels, retention cohorts, RFM segmentation, experiment design
- **Power BI:** Power Query, star schema, DAX measures, slicers, drill-through, dashboard storytelling
- **Workflow:** Git/GitHub, reproducible README, data dictionaries, documented limitations

## Repository structure

```
├── 00-foundations/                 SQL, Pandas and statistics practice (weeks 1–3, 7)
├── project-01-product-analytics/   GA4 sample ecommerce — funnel, conversion, retention
├── project-02-customer-analytics/  Olist Brazilian e-commerce — RFM, repeat purchase, delivery & reviews
├── project-03-ab-testing/          A/B test — integrity checks, significance, lift, decision memo
└── career-and-interview-prep/      Plan, checklists, resume bullets, interview notes
```

Each project folder contains `sql/`, `notebooks/`, `powerbi/`, `screenshots/`, `docs/` and a project `README.md`.

## Data and honesty note

All datasets are public (links in each project). The GA4 sample is historical and obfuscated; it is **not** current Google business data.
Any simulated data is clearly labelled `SIMULATED`. Findings report only numbers calculated in this repository.
