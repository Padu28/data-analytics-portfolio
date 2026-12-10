# DAX measures — Project 3

```DAX
Users = COUNTROWS ( ab_users )
Conversions = SUM ( ab_users[converted] )
Conversion Rate = DIVIDE ( [Conversions], [Users] )

Control Rate   = CALCULATE ( [Conversion Rate], ab_users[variant_group] = "control" )
Treatment Rate = CALCULATE ( [Conversion Rate], ab_users[variant_group] = "treatment" )
Control Users   = CALCULATE ( [Users], ab_users[variant_group] = "control" )
Treatment Users = CALCULATE ( [Users], ab_users[variant_group] = "treatment" )

Absolute Lift pp = ( [Treatment Rate] - [Control Rate] ) * 100
Relative Lift %  = DIVIDE ( [Treatment Rate] - [Control Rate], [Control Rate] )

Treatment Share % = DIVIDE ( [Treatment Users], [Users] )
```

## 95% CI per variant (for error bars)
```DAX
SE Rate = SQRT ( DIVIDE ( [Conversion Rate] * ( 1 - [Conversion Rate] ), [Users] ) )
CI Lower = [Conversion Rate] - 1.96 * [SE Rate]
CI Upper = [Conversion Rate] + 1.96 * [SE Rate]
```

## Cumulative conversion (ab_daily)
```DAX
Cumulative Conversion % =
VAR d = MAX ( ab_daily[assignment_date] )
RETURN
DIVIDE (
    CALCULATE ( SUM ( ab_daily[conversions] ), ab_daily[assignment_date] <= d ),
    CALCULATE ( SUM ( ab_daily[users] ),       ab_daily[assignment_date] <= d )
)
```
Put `assignment_date` on the x-axis and `variant_group` in the legend; the filter on variant comes from the legend.

## Summary values from the notebook (ab_summary has columns metric, value)
```DAX
P Value  = CALCULATE ( VALUES ( ab_summary[value] ), ab_summary[metric] = "p_value" )
Decision = CALCULATE ( VALUES ( ab_summary[value] ), ab_summary[metric] = "decision" )
```
(Set `value` to Text in Power Query because the column mixes numbers and the decision text; convert with `VALUE()` where needed.)
