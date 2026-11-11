# Data dictionary — GA4 sample ecommerce (`events_*`)

**Table grain:** one row per event · **Date range:** 2020-11-01 to 2021-01-31 (92 daily tables) ·
**Source:** [GA4 BigQuery export schema](https://support.google.com/analytics/answer/7029846) ·
**Explored with:** `sql/01_explore_schema.sql`

| Field | Type | Meaning | Null / odd values observed | Used in |
|---|---|---|---|---|
| `event_date` | STRING | Event date as `YYYYMMDD` → convert with `PARSE_DATE('%Y%m%d', event_date)` | None observed; 92 days | 02–07 |
| `event_timestamp` | INT64 | Event time in **microseconds** since 1970 (UTC) | — | 03 C/D, 04 |
| `event_name` | STRING | Event type, e.g. `session_start`, `view_item`, `add_to_cart`, `begin_checkout`, `purchase` | 17 distinct values; `add_to_cart` missing on 23 days before 26 Nov | all |
| `user_pseudo_id` | STRING | Pseudonymous ID for a browser/device (cookie) — **not** a person | 270,154 distinct | all |
| `event_params` | ARRAY<STRUCT<key, value>> | Extra event details. `value` has `string_value`, `int_value`, `double_value` | 33 distinct keys (2021-01-01); ~20 keys per purchase event; numeric keys split across `int_value` / `double_value` | 03 C/D |
| `event_params.ga_session_id` | INT64 (in `int_value`) | Session identifier; unique only **together with** `user_pseudo_id` | Present on 22,096 of 22,096 events (100%, checked on 2021-01-01) | 03 C/D |
| `device.category` | STRING | `desktop`, `mobile`, `tablet` | 3 values; ~4.2k users appear on >1 device | 04, 07 |
| `geo.country` | STRING | Country of the user | Not explored | optional |
| `traffic_source.medium` | STRING | Medium of the user's **first** acquisition (e.g. `organic`, `referral`, `cpc`) | `<Other>` = obfuscated (18.9% of users); `(data deleted)`; some users have >1 value | 04, 07 |
| `traffic_source.source` | STRING | Source of first acquisition (e.g. `google`) | `<Other>` = obfuscated; `(direct)` for direct traffic | 01 |
| `ecommerce.transaction_id` | STRING | Order ID on purchase events | `(not set)` on 5 of 50 sampled purchases (2020-12-15); missing 1–10 Nov and 26–31 Jan → `NULLIF` | 02, 06, 07 |
| `ecommerce.purchase_revenue_in_usd` | FLOAT64 | Purchase revenue in USD | `0.0` when `transaction_id` is `(not set)` | 02, 06, 07 |
| `items` | ARRAY<STRUCT> | Products in the event (one event can hold many items) | One item line per transaction in the 2020-12-15 sample | 04b, 04c, 06 |
| `items.item_name` | STRING | Product name | Consistent across view and purchase events (product conversion ≤ 100%) | 04c |
| `items.item_category` | STRING | Product category | **Different labels on view events (page paths) vs purchase events (flat names)**; `(not set)` and blank present | 04b |
| `items.price_in_usd` | FLOAT64 | Unit price (USD) | Same product has different prices ($63 vs $79); NULL on `(not set)` rows | 01 |
| `items.quantity` | INT64 | Units | Up to 10 in sample; NULL on `(not set)` rows | 04b |
| `items.item_revenue_in_usd` | FLOAT64 | Revenue for that item line (USD) | ≠ price × quantity (e.g. 19 × 9 = 171 vs 173) → obfuscation; use as-is | 04b, 04c, 06 |

## Notes from exploration

### 1. Dataset size (query 1a)
| Metric | Value | Note |
|---|---|---|
| Date range | 2020-11-01 → 2021-01-31 | 92 days, covers the holiday season |
| Total events | 4,295,584 | Every tracked interaction |
| Total users | 270,154 | Distinct `user_pseudo_id` = browsers/devices, not people |
| Events per user | ~15.9 | 4,295,584 ÷ 270,154 |

### 2. Event types (query 1b)
- Number of distinct `event_name` values: **17**
- `first_visit` users (257,314) ≈ 95% of all users → most users are new in this window, so retention will look low.

### 3. Open user funnel, all 92 days (query 1b) — superseded
| Step | Users | Conversion from previous step |
|---|---|---|
| view_item | 61,252 | — |
| add_to_cart | 12,545 | 20.5% |
| begin_checkout | 9,715 | 77.4% |
| purchase | 4,419 | 45.5% |

⚠️ Biased: `add_to_cart` was not tracked before 26 Nov. The corrected funnel (clean window) is in `findings_and_recommendations.md` (F1).

### 4. Nested event_params (query 1c — purchase events on 2021-01-01)
- Each purchase event has ~20 params → UNNEST multiplies rows ~20×. Never count events after UNNEST.
- `ga_session_id` is stored in `int_value`.
- Numeric params (`value`, `tax`) are split between `int_value` and `double_value` → read with `COALESCE(int_value, double_value)`.
- `session_engaged` is a string ('1'); `engaged_session_event` is an integer.
- `coupon` values are obfuscated numeric strings.

### 5. event_params keys (query 1d — 2021-01-01)
- 33 distinct keys on this day. `ga_session_id` on 22,096 of 22,096 events (100%).
- Purchase-only keys (`transaction_id`, `value`, `tax`, `payment_type`, `shipping_tier`) appear 14 times → 14 purchases that day.
- A missing key ≠ a NULL value: extracting an absent key returns NULL.

### 6. Devices & traffic sources (query 1e, all 92 days)
| Device | Users | % of 270,154 |
|---|---|---|
| desktop | 158,917 | 58.8% |
| mobile | 109,195 | 40.4% |
| tablet | 6,250 | 2.3% |
| **Sum** | **274,362** | **101.6%** → ~4.2k users on >1 device |

| Medium / source | Users | % of users |
|---|---|---|
| organic / google | 103,487 | 38.3% |
| (none) / (direct) | 75,951 | 28.1% |
| `<Other>` / `<Other>` | 51,037 | 18.9% |
| referral / `<Other>` | 32,880 | 12.2% |
| referral / shop.googlemerchandisestore.com | 26,065 | 9.6% |

### 7. Items array (query 1f — purchases on 2020-12-15)
- Each transaction has one item line in this sample; `purchase_revenue` = `item_revenue` per row.
- `price × quantity ≠ item_revenue` → always use `item_revenue_in_usd`.
- The same product has different prices and categories → category analysis is approximate.
- 5 of 50 purchase rows have `transaction_id = '(not set)'`, revenue 0 and no items.

### 8. Obfuscated / placeholder values found
| Value | Where | Handling |
|---|---|---|
| `<Other>` | `traffic_source.medium`, `.source` | Kept as its own group; reported as a limitation |
| `(data deleted)` | `traffic_source.medium` | Excluded from channel conclusions (anomalous ~15% conversion) |
| `(not set)` | `ecommerce.transaction_id`, `items.*` | Converted to NULL for transaction counts |
| Random numeric strings | `event_params.coupon` | Not used |
| Altered amounts | `items.item_revenue_in_usd` vs price × qty | Use item revenue as-is |

### 9. Tracking gaps (sql/06, query 6e) — evidence in `tracking_gaps.csv`
- 1–25 Nov: `add_to_cart` missing and/or transaction IDs missing (23 days).
- 30 Dec: partial transaction IDs (21 of 37).
- 26–31 Jan: transaction IDs collapse (0 of 19 on 31 Jan).
- → Clean ecommerce window: 2020-11-26 → 2021-01-25.
