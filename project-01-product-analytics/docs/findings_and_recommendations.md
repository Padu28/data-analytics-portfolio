# Findings, validation log & recommendations — Project 1

**Data:** GA4 obfuscated sample ecommerce (Google Merchandise Store), 1 Nov 2020 – 31 Jan 2021.
**Ecommerce findings** use the clean window 26 Nov 2020 – 25 Jan 2021 (see `metric_definitions.md`).

## 1. Validation log
| Check | Method 1 | Method 2 | Match? | Note / decision |
|---|---|---|---|---|
| `ga_session_id` coverage (2021-01-01) | 22,096 events | 22,096 with session ID | ✅ | Session funnel is reliable |
| Segment totals (no double counting) | Device sum 193,303 | Medium sum 193,303 | ✅ | First-event assignment works |
| Closed funnel SQL vs Python | SQL: 27.6% → 12.2% → 6.3% | Notebook chart: same | ✅ | Cross-tool validation |
| Checkout sessions without cart | Session funnel logic: 1,604 | Follow-up query (03D): 1,604 | ✅ | |
| Product conversion ≤ 100% | All 20 products ≤ 100% | — | ✅ | `item_name` consistent across events |
| Category conversion ≤ 100% | Shop by Brand = 161.7% | — | ❌ | Category labels differ between events → purchase-only analysis |
| Category revenue v1 vs v2 | v1: $206,769 | v2: $248,541 | ❌ → fixed | HAVING filter hid $41,772 (16.8%) |
| Notebook assertions | All passed | — | ✅ | No negative counts; purchasers ≤ users; funnel non-increasing; week 0 = 100% |
| Daily users: summed rows vs unique (8 Dec) | Summed: ~7,400 | Unique (sql/02): 6,689 | ⚠️ | Summed rows = user-days; label accordingly in Power BI |
| Total users | 1a: 270,154 | 6a: ___ | ☐ | To run |
| Dashboard revenue = SQL revenue | ___ | ___ | ☐ | After Power BI |

## 2. Findings
| # | Finding | Evidence | Confidence & caveat |
|---|---|---|---|
| **F1** | Of **40,910** users who viewed a product, **27.6%** added to cart, **44.1%** of those began checkout and **51.9%** of those purchased — **6.32%** overall. View → cart is the largest drop-off (**72.4%**). | sql/03 A+B; notebook funnel chart | User-level closed funnel, clean window. Using all 92 days understated view → cart (20.5%) because `add_to_cart` wasn't tracked before 26 Nov. |
| **F2** | Session funnel (same visit, steps in order): **50,258** product-view sessions → 27.1% cart → **34.8%** checkout → 52.4% purchase = **4.94%** overall. Cart → checkout is ~9 pp lower than at user level. | sql/03 C | First occurrence of each step per session. |
| **F3** | **1,604** checkout sessions had no cart event in that visit. Only **312 (19.5%)** of those users had added to cart in an earlier session; **1,292 (80.5%)** had no `add_to_cart` at all beforehand. The share of checkouts missing a cart is **17–21% in every device and channel**. | sql/03 D; sql/04a | Multi-visit journeys explain a minority. Remaining gap is site-wide → likely a cart-skipping checkout path or incomplete cart tracking. Reported as a data limitation. |
| **F4** | Conversion does **not** differ meaningfully by device: view → purchase desktop **6.20%** (n = 23,910 viewers) vs mobile **6.51%** (n = 16,068), z = 1.24, **p = 0.22**. Step rates are within ~1.5 pp across devices. | sql/04a; notebook chart 4 | Users assigned to first-event device. |
| **F5** | Referral visitors converted best (**6.98%** vs 5.96% organic, **p = 0.005**); paid search (cpc, 5.35%) was not significantly different from organic (p = 0.27). | sql/04a; notebook chart 4 | Observational; several channels compared → suggestive only. ~18% of users have obfuscated medium (`<Other>`); `(data deleted)` (~15%) excluded as an anomaly. |
| **F6** | Product categories are labelled differently on view events (page paths, e.g. "Home/Apparel/Hats/") and purchase events (flat names, e.g. "Apparel"), producing impossible category conversion rates (e.g. **161.7%**). | sql/04b v1 vs v2 | Category analysis uses purchase events only; conversion measured at product level. |
| **F7** | **Apparel** generated **$112,806 — 45.4%** of $248,541 item revenue; Apparel, New and Bags together = **60.4%**. **6.8%** of revenue ($17,037) sits in Uncategorized/blank categories. | sql/04b (fixed) | Taxonomy mixes product types with merchandising labels (New, Clearance) → shares approximate. |
| **F8** | Product conversion varies ~**12×**: high-traffic items like Google Zip Hoodie F/C (9,951 viewers, **1.41%**) and Utility BackPack (3,382 viewers, **0.80%**) convert poorly, while NYC Campus Zip Hoodie (544 viewers, **9.56%**, 95% CI ≈ 7.1–12.0%) converts well. | sql/04c | Top 20 products by revenue, ≥ 300 viewers. Winter-season window. Page/price differences are hypotheses. |
| **F9** | Weekly retention is low: **5.1–6.7%** of November cohorts return in week 1 and **0.6–2.5%** in week 4. | sql/05; heatmap | 3-month sample → short-term retention only. First cohort (26 Oct) excluded. |
| **F10** | Strong holiday seasonality: revenue peaked on **Cyber Monday (30 Nov, ~$12k)** and **7–16 Dec ($8–11.5k/day)**, then fell to ~$0.5–2.5k/day from ~17 Dec to mid-Jan. Traffic (7-day avg) fell ~**47%** while revenue fell ~**80%+** → conversion dropped more than traffic. | notebook charts 1–2 | One holiday season; possible shipping-deadline effect — hypothesis only. |
| **F11** | Users first seen in **December retained about half as well**: week-1 retention **2.5–3.3%** (Dec cohorts) vs **5.1–6.7%** (Nov cohorts), recovering to **4.2%** by the 18 Jan cohort. A rebound in the week of 4 Jan is visible across cohorts. | sql/05; heatmap | The 7 Dec cohort's week 1 (14 Dec) is not a holiday week → not purely calendar-driven. Likely one-time gift shoppers — hypothesis. |

## 3. Recommendations
| # | Recommendation | Based on | Type | How to measure success |
|---|---|---|---|---|
| **R1** | Review product pages of high-traffic, low-conversion items (e.g. Utility BackPack, Zip Hoodie F/C) and **A/B test** improvements (images, price display, sizing info). | F1, F8 | Test | Primary: view → cart rate; guardrail: purchase rate |
| **R2** | **Test** giving more visibility (homepage / recommendations) to high-converting, low-traffic items such as NYC Campus Zip Hoodie. | F8 | Test | Revenue per visitor vs control |
| **R3** | **Fix tracking before the next analysis:** audit `add_to_cart` firing across checkout paths and align category labels between view and purchase events. | F3, F6, tracking gaps | Data quality | Checkout sessions without cart < 5%; category conversion ≤ 100% |
| **R4** | Plan for holiday dynamics: communicate shipping cut-offs clearly in mid-December and **test** a January re-engagement message for December first-time visitors (with a holdout group). | F10, F11 | Test | 30-day return rate vs holdout |
| **R5** | Investigate which referral sources drive the higher conversion before investing in partnerships (most referral sources are obfuscated in this sample). | F5 | Investigate | Conversion by named referral source (with real data) |

> Language check: every claim says "associated with" or "converted at", not "caused". Proposed changes are framed as tests.

## 4. Two-minute interview story (draft — practise out loud)
1. **Context:** "I analysed 4.3 million GA4 events from Google's sample merchandise store (Nov 2020 – Jan 2021) to find where shoppers drop out and which segments convert."
2. **What I did:** "I defined metrics first, built user- and session-level funnels in BigQuery with CTEs and window functions, and validated every number in Python. A data-quality check showed `add_to_cart` wasn't tracked for most of November, so I restricted ecommerce metrics to a clean 61-day window — which changed view-to-cart from 20.5% to 27.6%."
3. **Findings:** "72% of product viewers never add to cart; conversion is the same on mobile and desktop; and product-level conversion varies 12× — some high-traffic items convert at under 1.5%."
4. **So what:** "I recommended A/B testing product pages for those high-traffic items and fixing two tracking issues first."
5. **Limitation:** "It's one obfuscated holiday season, so I treated segment differences as associations and proposed tests rather than claiming impact."
