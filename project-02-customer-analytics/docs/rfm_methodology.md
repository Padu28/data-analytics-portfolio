# RFM methodology — Project 2

## Definitions
| Item | Definition used |
|---|---|
| Customer | `customer_unique_id` |
| Orders included | `order_status = 'delivered'` with a payment record (96,477 orders) |
| Customers scored | **93,357** |
| Snapshot date | Last purchase date + 1 day = **2018-08-30** |
| Recency | Days from last delivered order to snapshot |
| Frequency | Distinct delivered orders (whole period) |
| Monetary | Sum of `payment_value` of delivered orders (R$) |

## Scoring
| Score | Method | Why |
|---|---|---|
| R (1–5) | Quintiles (`NTILE(5)`), most recent = 5 | Recency is continuous and spread out |
| M (1–5) | Quintiles, highest spend = 5 | Spend is continuous |
| F | Rule: 1 order → 1 · 2 orders → 4 · 3+ orders → 5 | **97% of customers have exactly one order**, so quintiles would split identical customers at random |

### Score ranges (from `sql/04`, query 4b)
| R score | Recency (days) | Customers |
|---|---|---|
| 5 | 1 – 93 | 18,671 |
| 4 | 93 – 178 | 18,671 |
| 3 | 178 – 269 | 18,671 |
| 2 | 269 – 383 | 18,672 |
| 1 | 383 – 696 | 18,672 |

| M score | Monetary (R$) | Customers |
|---|---|---|
| 5 | 208.55 – 13,664.08 | 18,671 |
| 4 | 132.70 – 208.55 | 18,671 |
| 3 | 87.36 – 132.70 | 18,671 |
| 2 | 55.26 – 87.36 | 18,672 |
| 1 | 9.59 – 55.26 | 18,672 |

## Segment rules (evaluated top to bottom) and results
| Segment | Rule | Customers | % customers | % revenue | Business meaning |
|---|---|---|---|---|---|
| Champions | F ≥ 4, R ≥ 4 | 1,201 | 1.29% | 2.51% | Repeat buyers who bought recently |
| Loyal | F ≥ 4, R = 3 | 605 | 0.65% | 1.19% | Repeat buyers, moderately recent |
| At Risk | F ≥ 4, R ≤ 2 | 995 | 1.07% | 1.90% | Former repeat buyers gone quiet |
| New High-Value | F = 1, R ≥ 4, M ≥ 4 | 14,393 | 15.42% | **28.20%** | One recent, large order → nurture to 2nd order |
| New | F = 1, R ≥ 4 | 21,748 | 23.30% | 10.28% | One recent order |
| Needs Attention | F = 1, R = 3 | 18,066 | 19.35% | 17.79% | One order, fading |
| Can't Lose (one-time high value) | F = 1, R ≤ 2, M ≥ 4 | 13,763 | 14.74% | **27.47%** | Old, large single order → win-back |
| Hibernating | everything else | 22,586 | 24.19% | 10.65% | Old, small single order |

**Takeaway:** the two one-time, high-value segments hold **30.2% of customers but 55.7% of revenue**. All repeat-buyer segments together are only **3.0% of customers and 5.6% of revenue**.

## Validation
The same RFM logic in Pandas (`notebooks/02_rfm_segmentation.ipynb`) gives identical recency, frequency and monetary values for all 93,357 customers, and the same segment for **99.87%** of them. The differences come only from how ties at quintile boundaries are broken.

## Limitations
- Quintile boundaries are specific to this dataset.
- Frequency covers the whole period, so customers who joined late have had less time to repeat.
- Monetary uses `payment_value`, which includes freight and installment interest.
