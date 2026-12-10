# Data quality report — Project 2 (Olist)

Source queries: `sql/00_create_raw_tables.sql`, `sql/01_data_quality_checks.sql`; reconciled in `notebooks/01_load_validate_eda.ipynb`.

## 1. Table inventory
| Table | Rows | Primary key candidate | Unique? | Notes |
|---|---|---|---|---|
| customers | 99,441 | customer_id | ✅ | Only **96,096** distinct `customer_unique_id` → **2,997 people** have more than one `customer_id` (Olist creates one per order) |
| orders | 99,441 | order_id | ✅ | One `customer_id` per order |
| order_items | 112,650 | (order_id, order_item_id) | ✅ | |
| order_payments | 103,886 | (order_id, payment_sequential) | ✅ | Some orders paid in several parts |
| order_reviews | 99,224 | review_id | ❌ | 98,410 distinct review_ids; **547 orders have more than one review** |
| products | 32,951 | product_id | ✅ | **610** products have no category |
| sellers | 3,095 | seller_id | ✅ | |
| category_translation | 71 | product_category_name | ✅ | |
| geolocation | 1,000,163 | — | — | Not used |

## 2. Issues found and decisions
| # | Check | Result | Decision | Rows affected |
|---|---|---|---|---|
| 1 | `customer_id` is per order, not per person | 99,441 IDs vs 96,096 people | Use `customer_unique_id` for every customer metric | 2,997 people |
| 2 | Orphan records | 0 orders without customer; 0 items without order/product | — | 0 |
| 3 | Orders without items | 775 (mostly canceled/unavailable) | Kept; excluded naturally from item analysis | 775 |
| 4 | Orders without payment | 1 | Excluded from revenue and RFM (RFM has 93,357 customers vs 93,358 delivering customers) | 1 |
| 5 | Delivered orders with no delivery date | 8 | Excluded from delivery-time analysis only | 8 |
| 6 | Delivered before purchase / approved before purchase | 0 / 0 | — | 0 |
| 7 | Carrier date after customer delivery date | 23 | Kept (doesn't affect customer delivery metrics); noted | 23 |
| 8 | Multiple reviews per order | 547 orders | Keep the **latest** review per order (tie-break by `review_id`) | 547 |
| 9 | Payment total ≠ items + freight by > R$1 | 249 of 98,665 orders (avg diff R$0.03) | Revenue = `payment_value` of delivered orders | 249 |
| 10 | Partial months | Sep 2016 (4 orders), Oct 2016 (324), **Nov 2016 (0)**, Dec 2016 (1), Sep 2018 (16), Oct 2018 (4) | Trend charts use **Jan 2017 – Aug 2018** | 349 orders outside window |
| 11 | Products without category | 610 products | Labelled `unknown` | 610 |
| 12 | Same-day "repeat" orders | 922 of 3,120 repeat orders (29.6%) are < 1 day after the previous order | Treated as split baskets when measuring time between purchases | 922 |

## 3. Reconciliation (SQL vs Python)
| Metric | SQL | Pandas | Match? |
|---|---|---|---|
| Orders after building the order-level table | 99,441 | 99,441 | ✅ no join fan-out |
| Delivered orders | 96,478 | 96,478 | ✅ |
| Delivered revenue (R$) | 15,422,461.77 | 15,422,461.77 | ✅ |
| Customers (unique) | 96,096 | 96,096 | ✅ |
| Repeat-purchase rate | 3.00% | 3.00% | ✅ |
| Low reviews among on-time deliveries | 8,286 | 8,286 | ✅ (after aligning the review tie-break) |
| RFM customers | 93,357 | 93,357 | ✅ recency, frequency, monetary identical (max diff 0) |
| RFM segment labels | — | 99.87% agreement | ✅ differences only from tie-breaking at quintile edges |
