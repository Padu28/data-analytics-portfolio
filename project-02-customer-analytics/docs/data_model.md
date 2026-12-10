# Data model — Olist

GitHub renders the Mermaid diagram below automatically. You can also export it as an image from [mermaid.live](https://mermaid.live) into `../screenshots/er_diagram.png`.

```mermaid
erDiagram
    CUSTOMERS ||--|| ORDERS : "customer_id (1 per order!)"
    ORDERS ||--|{ ORDER_ITEMS : order_id
    ORDERS ||--|{ ORDER_PAYMENTS : order_id
    ORDERS ||--o{ ORDER_REVIEWS : order_id
    PRODUCTS ||--o{ ORDER_ITEMS : product_id
    SELLERS ||--o{ ORDER_ITEMS : seller_id
    CATEGORY_TRANSLATION ||--o{ PRODUCTS : product_category_name

    CUSTOMERS {
        text customer_id PK
        text customer_unique_id "real person"
        text customer_state
    }
    ORDERS {
        text order_id PK
        text customer_id FK
        text order_status
        timestamp order_purchase_timestamp
        timestamp order_delivered_customer_date
        timestamp order_estimated_delivery_date
    }
    ORDER_ITEMS {
        text order_id PK
        int order_item_id PK
        text product_id FK
        text seller_id FK
        numeric price
        numeric freight_value
    }
    ORDER_PAYMENTS {
        text order_id PK
        int payment_sequential PK
        text payment_type
        numeric payment_value
    }
    ORDER_REVIEWS {
        text review_id
        text order_id FK
        int review_score
    }
    PRODUCTS {
        text product_id PK
        text product_category_name FK
    }
    SELLERS {
        text seller_id PK
        text seller_state
    }
```

## Grain of each table
| Table | One row per… | Primary key |
|---|---|---|
| customers | customer_id (≈ one per order) | customer_id |
| orders | order | order_id |
| order_items | item line in an order | (order_id, order_item_id) |
| order_payments | payment part of an order | (order_id, payment_sequential) |
| order_reviews | review (an order may have >1) | none reliable — dedupe by order_id |
| products | product | product_id |
| sellers | seller | seller_id |

## Analytical layer (`analytics` schema)
| View | Grain | Built from |
|---|---|---|
| `orders_enriched` | order | orders + customers + items_agg + payments_agg + latest review |
| `items_enriched` | item line | order_items + products + translation |
| `customer_rfm` | customer_unique_id | orders_enriched (delivered) |

## Key modelling answers
- **Why `customer_id` is not a customer:** Olist creates a new `customer_id` for every order. 99,441 IDs map to only 96,096 people (2,997 people have several IDs). Using `customer_id` would make every customer look like a one-time buyer, and the repeat-purchase rate would be close to 0%.
- **Why payments are aggregated before joining:** an order can have several payment rows *and* several item rows. Joining both directly multiplies rows (e.g. 2 payments × 3 items = 6 rows) and double-counts `payment_value`. Aggregating each to one row per order first keeps 99,441 rows, which is verified in `sql/02` (2e).
