# Data Analytics Portfolio — Product & Customer Analytics

> **Padmashree Shah** · Final-year B.E. Computer Science · Aspiring Data Analyst / Product Analyst

| # | Project | Business question | Tools | Status |
|---|---|---|---|---|
| 1 | [E-commerce Product Funnel & Retention](project-01-product-analytics/) | Where do users abandon the shopping journey, and which segments convert and return? | BigQuery SQL, Python, Power BI | 🟢 Published |
| 2 | [Customer Segmentation & Repeat Purchase](project-02-customer-analytics/) | Which customers drive value, why don't they return, and how does delivery affect reviews? | PostgreSQL, Python, Power BI | 🟢 Published |
| 3 | [A/B Testing & Product Experimentation](project-03-ab-testing/) | Should we ship the new landing page? | PostgreSQL, Python (SciPy), Power BI | 🟢 Published |

## Project 1 highlights
- Analysed **4.3M GA4 events** in BigQuery; built user- and session-level funnels with CTEs and window functions.
- Found and fixed **5 data-quality issues** (e.g. missing cart tracking in Nov 2020), which changed view → cart from 20.5% to 27.6%.
- Validated results in Python; built a **4-page interactive Power BI dashboard**.

## Project 2 highlights
- Modelled **8 Olist tables (99,441 orders)** in PostgreSQL without join fan-out; RFM-segmented **93,357 customers**.
- Found that only **3.0%** of customers ever reorder, while two one-time high-value segments hold **55.7% of revenue**.
- Showed late deliveries are associated with a jump in 1–2★ reviews from **9.3% to 62.4%** (χ², p < 0.001); built a **4-page Power BI dashboard**.

## Project 3 highlights
- Cleaned **294,478** experiment rows (removed 3,894 contaminated users), checked SRM (p = 0.85) and power (143k vs 17k users needed per group).
- Two-proportion z-test: lift **−0.14 pp** (95% CI −0.38 to +0.09, p = 0.23) → decision **DO NOT SHIP**.
- Simulated extension demonstrating guardrail metrics and Bonferroni-corrected segments; **3-page Power BI dashboard**.

## Skills
SQL (BigQuery, PostgreSQL) · Python (Pandas, NumPy, SciPy, Matplotlib, Seaborn) · Statistics (hypothesis testing, confidence intervals) · Power BI (DAX, Power Query) · Git/GitHub

*Data: Project 1 uses the public GA4 obfuscated sample (historical, not current Google business data); Project 2 uses the public Olist Brazilian e-commerce dataset; Project 3 uses a public Kaggle A/B test dataset plus clearly labelled simulated data.*
