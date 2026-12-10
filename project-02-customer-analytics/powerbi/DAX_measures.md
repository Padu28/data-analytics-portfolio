# DAX measures — Project 2

Put measures in a blank `_Measures` table.

## Date table
```DAX
dim_date =
ADDCOLUMNS (
    CALENDAR ( MIN ( fact_orders[purchase_date] ), MAX ( fact_orders[purchase_date] ) ),
    "Year", YEAR ( [Date] ),
    "Month", FORMAT ( [Date], "MMM YYYY" ),
    "MonthSort", YEAR ( [Date] ) * 100 + MONTH ( [Date] )
)
```

## Core KPIs
```DAX
Orders = COUNTROWS ( fact_orders )

Delivered Orders = CALCULATE ( [Orders], fact_orders[order_status] = "delivered" )

Revenue = CALCULATE ( SUM ( fact_orders[payment_value] ), fact_orders[order_status] = "delivered" )

AOV = DIVIDE ( [Revenue], [Delivered Orders] )

Customers = DISTINCTCOUNT ( fact_orders[customer_unique_id] )

Cancel Rate % = DIVIDE ( CALCULATE ( [Orders], fact_orders[order_status] = "canceled" ), [Orders] )
```

## Repeat purchase (customer-level logic with SUMX / FILTER)
```DAX
Repeat Customers =
COUNTROWS (
    FILTER (
        VALUES ( fact_orders[customer_unique_id] ),
        [Delivered Orders] >= 2          -- measure evaluated per customer (context transition)
    )
)

Delivering Customers =
COUNTROWS ( FILTER ( VALUES ( fact_orders[customer_unique_id] ), [Delivered Orders] >= 1 ) )

Repeat Purchase Rate % = DIVIDE ( [Repeat Customers], [Delivering Customers] )
```
> **Context transition:** inside `FILTER`, calling a *measure* evaluates it for each customer row — that's how we count customers with 2+ orders.

## RFM (from dim_customer)
```DAX
RFM Customers = COUNTROWS ( dim_customer )
Segment Revenue = SUM ( dim_customer[monetary] )
% of Customers = DIVIDE ( [RFM Customers], CALCULATE ( [RFM Customers], ALL ( dim_customer[segment] ) ) )
% of Revenue  = DIVIDE ( [Segment Revenue], CALCULATE ( [Segment Revenue], ALL ( dim_customer[segment] ) ) )
Avg Recency Days = AVERAGE ( dim_customer[recency_days] )
```

## Delivery & reviews
```DAX
Reviewed Delivered Orders =
CALCULATE ( [Orders], NOT ISBLANK ( fact_orders[delivery_days] ), NOT ISBLANK ( fact_orders[review_score] ) )

Late Rate % =
DIVIDE (
    CALCULATE ( [Orders], fact_orders[is_late] = 1 ),
    CALCULATE ( [Orders], NOT ISBLANK ( fact_orders[delivery_days] ) )
)

Avg Review = AVERAGE ( fact_orders[review_score] )

Low Review % =
DIVIDE ( CALCULATE ( [Reviewed Delivered Orders], fact_orders[review_score] <= 2 ), [Reviewed Delivered Orders] )

Avg Delivery Days = AVERAGE ( fact_orders[delivery_days] )
```

## Delay band
`fact_orders[delay_band]` is already exported by `sql/07`, so no calculated column is needed. Use it on the axis of the reviews chart.

## Time intelligence
```DAX
Revenue PM = CALCULATE ( [Revenue], DATEADD ( dim_date[Date], -1, MONTH ) )
Revenue MoM % = DIVIDE ( [Revenue] - [Revenue PM], [Revenue PM] )
Revenue YTD = TOTALYTD ( [Revenue], dim_date[Date] )
```

## Expected values (reconcile with SQL before publishing)
| Measure | Expected |
|---|---|
| Revenue | R$ 15,422,461.77 |
| Delivered Orders | 96,478 |
| AOV | R$ 159.86 |
| Customers | 96,096 |
| Repeat Purchase Rate % | 3.00% |
| Late Rate % | 6.77% |
| Low Review % (8+ days late) | 79.3% |
