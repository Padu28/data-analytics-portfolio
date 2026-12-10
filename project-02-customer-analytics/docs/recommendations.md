# Findings & customer strategy recommendations — Project 2

**Data:** Olist Brazilian e-commerce, 99,441 orders (Sep 2016 – Oct 2018). Trends use Jan 2017 – Aug 2018 (complete months).
Revenue = `payment_value` of delivered orders (R$). Customer = `customer_unique_id`.

## Findings
| # | Finding | Evidence | Caveat |
|---|---|---|---|
| **F1** | **R$15.42M** delivered revenue from **96,478** delivered orders; AOV **R$159.86** (median R$105.28, so spending is right-skewed); cancellation rate **0.63%**. | sql/03 3a; notebook 1 | Revenue includes freight and installment interest |
| **F2** | Strong growth: monthly revenue rose from **R$0.13M (Jan 2017)** to **R$1.0–1.13M/month in 2018**. Peak **R$1.15M in Nov 2017** (+53.6% month on month, Black Friday). | sql/03 3c; notebook chart | Partial months excluded |
| **F3** | Customers almost never come back: only **3.00%** of 93,358 delivering customers ordered again (1.033 orders per customer). Average month-1 retention across cohorts is **0.48%**. | sql/03 3b, sql/05 5a | Dataset ends Aug 2018, so recent customers had less time to repeat |
| **F4** | Of 3,120 repeat orders, **29.6% came the same day** as the previous order (split baskets, not true loyalty). Excluding those, the **median gap is 71 days**. | sql/05 5b; notebook 2 | |
| **F5** | Revenue relies on one-time, high-value buyers: **New High-Value + Can't Lose = 30.2% of customers, 55.7% of revenue**. All repeat segments = 3.0% of customers, 5.6% of revenue. Top 20% of customers = **53.5%** of revenue. | sql/04 4a, 4c; notebook 2 | RFM thresholds are dataset-specific |
| **F6** | **59.3%** of customers haven't ordered for over 180 days (37.0% at 181–365 days, 22.3% over 365 days). | sql/05 5c | Recency relative to 30 Aug 2018 |
| **F7** | Delivery estimates are very cautious: **78.9%** of orders arrive **7+ days before the estimate** (on average 13.7 days early when early). Still, **6.77%** arrive late. Average delivery takes **12.6 days** (median 10.2). | sql/06 6a, 6b | |
| **F8** | **Late deliveries are strongly associated with bad reviews:** **62.4%** of late orders get a 1–2★ review vs **9.3%** of on-time orders (χ² = 15,061, p < 0.001). Average review falls from **4.31** (7+ days early) to **1.70** (8+ days late). | sql/06 6b, 6c; notebook 1 | Association, not proof of cause (seller, product and region may also matter) |
| **F9** | Delivery problems are concentrated in the North/Northeast: late rate **20.8% in AL** and **17.1% in MA** vs **4.4% in SP**; average delivery **24.5 days in AL** vs **8.7 days in SP**. SP alone brings **37.4%** of revenue. | sql/06 6d, sql/03 3d | States with ≥300 reviewed orders |
| **F10** | Top revenue categories: **health_beauty (R$1.23M)**, watches_gifts (R$1.17M), bed_bath_table (R$1.02M). office_furniture has the lowest average review (**3.64**). | sql/03 3e, sql/06 6e | Item price only (no freight) |

## Recommendations
| # | Recommendation | Based on | Success metric | How to test |
|---|---|---|---|---|
| **R1** | **Second-order programme:** send a personalised offer to New and New High-Value customers around **30–60 days** after their first order (before the 71-day median gap). | F3, F4, F5 | 90-day repeat-purchase rate | Randomised 10% holdout |
| **R2** | **Win-back campaign for "Can't Lose" customers** (13,763 one-time buyers who spent big, 27.5% of revenue). | F5, F6 | Reactivation rate in 60 days; revenue per contacted customer | Treatment vs holdout |
| **R3** | **Fix delivery in the worst states first** (AL, MA, SE, PI, CE): review carriers and seller locations, and set state-specific delivery promises. | F8, F9 | Late rate; share of 1–2★ reviews | Before/after with comparison states |
| **R4** | **Test more accurate delivery estimates.** Estimates are padded by ~2 weeks, which may cost conversions at checkout, but shorter promises risk more "late" orders. | F7, F8 | Checkout conversion and late rate (guardrail) | A/B test on estimate display |
| **R5** | **Track customers properly:** fix the one-`customer_id`-per-order design so loyalty can be measured without workarounds. | Data quality #1 | — | Data engineering task |

## What I would NOT claim
- That fixing late deliveries will raise reviews by a specific amount: the data shows an association only.
- That RFM segments predict future spend: that would need a validated model.
- That the low repeat rate is all customer behaviour: the dataset covers each customer for at most ~2 years, and recent customers for only a few months.
