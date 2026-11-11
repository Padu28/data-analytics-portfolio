# DAX measures — Project 1

Create a blank table called **`_Measures`** (Home → Enter data → OK) and put all measures there — it keeps the model tidy.
Copy each block into *New measure*. Adjust table/column names if yours differ.

## Date table (Modeling → New table)
```DAX
dim_date =
ADDCOLUMNS (
    CALENDAR ( DATE ( 2020, 11, 1 ), DATE ( 2021, 1, 31 ) ),
    "Year", YEAR ( [Date] ),
    "Month", FORMAT ( [Date], "MMM YYYY" ),
    "MonthSort", YEAR ( [Date] ) * 100 + MONTH ( [Date] ),
    "Weekday", FORMAT ( [Date], "ddd" ),
    "WeekStart", [Date] - WEEKDAY ( [Date], 3 )
)
```
Then: *Mark as date table* → `dim_date[Date]`; sort `Month` by `MonthSort`; relate to `fact_daily[event_date]`.

## Core KPIs
```DAX
Revenue USD = SUM ( fact_daily[revenue_usd] )

Transactions = SUM ( fact_daily[transactions] )

-- ⚠️ User counts in fact_daily are distinct WITHIN each row (day × device × medium).
-- Summing them gives "user-days", not unique users. Label the card honestly, e.g. "User-days".
User Days = SUM ( fact_daily[active_users] )

Purchaser Days = SUM ( fact_daily[purchasers] )

Purchase Rate % = DIVIDE ( [Purchaser Days], [User Days] )      -- format as %

Revenue per Transaction = DIVIDE ( [Revenue USD], [Transactions] )
```
> **Why DIVIDE instead of `/`?** It returns BLANK instead of an error when the denominator is 0.

## Funnel (from fact_funnel_overall)
```DAX
Viewers = CALCULATE ( SUM ( fact_funnel_overall[closed_users] ), fact_funnel_overall[step_order] = 1 )
Carted = CALCULATE ( SUM ( fact_funnel_overall[closed_users] ), fact_funnel_overall[step_order] = 2 )
Checked Out = CALCULATE ( SUM ( fact_funnel_overall[closed_users] ), fact_funnel_overall[step_order] = 3 )
Purchased = CALCULATE ( SUM ( fact_funnel_overall[closed_users] ), fact_funnel_overall[step_order] = 4 )

View to Cart % = DIVIDE ( [Carted], [Viewers] )
Cart to Checkout % = DIVIDE ( [Checked Out], [Carted] )
Checkout to Purchase % = DIVIDE ( [Purchased], [Checked Out] )
Overall Conversion % = DIVIDE ( [Purchased], [Viewers] )
```
> **CALCULATE** changes the filter context: "sum closed_users, but only where step_order = 1".

## Time intelligence
```DAX
Revenue 7D Rolling =
CALCULATE ( [Revenue USD], DATESINPERIOD ( dim_date[Date], MAX ( dim_date[Date] ), -7, DAY ) )

Revenue Prev Week =
CALCULATE ( [Revenue USD], DATEADD ( dim_date[Date], -7, DAY ) )

Revenue WoW % = DIVIDE ( [Revenue USD] - [Revenue Prev Week], [Revenue Prev Week] )
```

## Retention
```DAX
Avg Week-1 Retention % =
DIVIDE (
    CALCULATE ( SUM ( fact_cohort[active_users] ), fact_cohort[week_number] = 1 ),
    CALCULATE ( SUM ( fact_cohort[active_users] ), fact_cohort[week_number] = 0 )
)
```
(Week-0 active users = cohort size, so this is a cohort-size-weighted average.)

## Dynamic title (nice touch recruiters notice)
```DAX
Overview Title =
"Product funnel · " & FORMAT ( MIN ( dim_date[Date] ), "d MMM yyyy" ) & " – " & FORMAT ( MAX ( dim_date[Date] ), "d MMM yyyy" )
```
Use it in a card or as a visual title via *fx* conditional formatting.
