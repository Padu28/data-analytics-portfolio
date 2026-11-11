# Metric definitions — Project 1

Every rate has an explicit numerator, denominator, grain and time window.

## Analysis windows
| Window | Dates | Used for | Why |
|---|---|---|---|
| **Full sample** | 2020-11-01 → 2021-01-31 (92 days) | Traffic & user metrics, new vs returning, retention cohorts | Not affected by ecommerce tracking gaps |
| **Clean ecommerce window** | 2020-11-26 → 2021-01-25 (61 days) | Funnels, transactions, revenue rates, segments, categories, products | `add_to_cart` missing before 26 Nov; transaction IDs collapse after 25 Jan (see `sql/06` 6e) |

## Metrics
| Metric | Definition | Numerator | Denominator | Grain | Window | SQL |
|---|---|---|---|---|---|---|
| Active users | Distinct users with ≥1 event | `COUNT(DISTINCT user_pseudo_id)` | — | day / period | Full | 02 |
| New user (in sample) | First observed day in the sample is this day | users with `event_dt = first_dt` | — | day | Full | 02b |
| Returning user | Active user seen on an earlier day in the sample | users with `event_dt > first_dt` | — | day | Full | 02b |
| Product viewers | Distinct users with ≥1 `view_item` | distinct users | — | period | Clean | 03 |
| Purchasers | Distinct users with ≥1 `purchase` | distinct users | — | period | Clean | 03 |
| Transactions | Distinct `transaction_id` on purchase events, `(not set)` → NULL | distinct IDs | — | period | Clean | 02, 07 |
| Revenue (USD) | Sum of `ecommerce.purchase_revenue_in_usd` on purchase events | sum | — | period | Clean | 07 |
| Item revenue (USD) | Sum of `items.item_revenue_in_usd` on purchase events (never price × qty) | sum | — | category / product | Clean | 04b, 04c |
| Step conversion (closed user funnel) | Users at step *k−1* who also reached step *k* (any time in window) | users completing steps 1…k | users completing steps 1…k−1 | user | Clean | 03 A+B |
| Overall funnel conversion | Product viewers who completed all steps | users completing purchase step | product viewers | user | Clean | 03 A+B |
| Session funnel rate | Steps in order within ONE session (`user_pseudo_id` + `ga_session_id`) | qualifying sessions | sessions with a view | session | Clean | 03 C |
| Product view → purchase | Product viewers who bought that product | purchasers of item | viewers of item | product | Clean | 04c |
| Weekly retention (week N) | Cohort users active N weeks after first observed week | active users in week N | cohort size | cohort × week | Full | 05 |
| Repeat purchase rate | Purchasers who purchased again in a later week | repeat purchasers | all purchasers | user | Full | 05b |

## Decisions log
| Date | Decision | Reason |
|---|---|---|
| 2026-11-10 | Assign each user the device / traffic medium of their **first** event | ~4.2k users appear on >1 device (query 1e); summing segments would over-count. Validated: device sum = medium sum = 193,303 users. |
| 2026-11-10 | Treat `transaction_id = '(not set)'` as missing (`NULLIF`) | Found on 10% of sampled purchases (query 1f); otherwise counted as one fake transaction per day. |
| 2026-11-10 | Ecommerce metrics use 2020-11-26 → 2021-01-25 (61 days); traffic/user metrics use all 92 days | Tracking-gap check (6e): `add_to_cart` not tracked on 23 days before 26 Nov (0 carts vs 100+ checkouts); transaction IDs missing 1–10 Nov and collapsing 26–31 Jan (0 of 19 on 31 Jan). 30 Dec has partial IDs (21/37) — kept, noted. |
| 2026-11-10 | User-level **closed** funnel is the headline funnel; session funnel shown as supporting view | Easiest for stakeholders; session view reveals multi-visit behaviour and tracking gaps. |
| 2026-11-10 | Category revenue from **purchase events only**; removed `HAVING viewers >= 200` | View and purchase events use different category labels (impossible 161.7% conversion); HAVING filter hid $41,772 (16.8%) of revenue. |
| 2026-11-10 | Measure view → purchase at **product** level, not category level | `item_name` is consistent across events (all rates ≤ 100%); category labels are not. |
| 2026-11-10 | Exclude segments with < 500 users and products with < 300 viewers | Small denominators give unstable rates. |
| 2026-11-10 | Exclude `(data deleted)` from channel conclusions | Obfuscation bucket with anomalous ~15% conversion; not a real channel. |
| 2026-11-10 | Exclude first cohort (week of 26 Oct 2020) from retention averages | Covers 1 day only and mixes existing users first seen in the sample (inflated 10.8% week-1). |
