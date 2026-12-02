# DAX measures

Create a dedicated `_Measures` table and add these. Model: `v_orders_clean` (fact) and `v_items_clean` (fact) joined to a `Calendar` table on date.

```dax
-- Calendar table (Modeling > New table)
Calendar =
ADDCOLUMNS (
    CALENDAR ( DATE ( 2016, 9, 1 ), DATE ( 2018, 10, 31 ) ),
    "Year", YEAR ( [Date] ),
    "Month No", MONTH ( [Date] ),
    "Month", FORMAT ( [Date], "MMM yyyy" ),
    "Month Start", DATE ( YEAR ( [Date] ), MONTH ( [Date] ), 1 )
)
```

```dax
Total Revenue = SUM ( v_orders_clean[items_revenue] )

Total Orders = DISTINCTCOUNT ( v_orders_clean[order_id] )

Avg Order Value = DIVIDE ( [Total Revenue], [Total Orders] )

Revenue PM =
CALCULATE ( [Total Revenue], DATEADD ( 'Calendar'[Date], -1, MONTH ) )

Revenue MoM % = DIVIDE ( [Total Revenue] - [Revenue PM], [Revenue PM] )

Delivered Orders =
CALCULATE ( [Total Orders], v_orders_clean[order_status] = "delivered" )

Late Orders =
CALCULATE ( [Total Orders], v_orders_clean[is_late] = TRUE (), v_orders_clean[order_status] = "delivered" )

Late Delivery % = DIVIDE ( [Late Orders], [Delivered Orders] )

Avg Delivery Days = AVERAGE ( v_orders_clean[delivery_days] )

Avg Review Score = AVERAGE ( v_orders_clean[review_score] )

Repeat Customers =
COUNTROWS (
    FILTER (
        VALUES ( v_orders_clean[customer_unique_id] ),
        CALCULATE ( [Total Orders] ) > 1
    )
)

Repeat Customer % =
DIVIDE ( [Repeat Customers], DISTINCTCOUNT ( v_orders_clean[customer_unique_id] ) )

Revenue YTD = TOTALYTD ( [Total Revenue], 'Calendar'[Date] )
```

**Conditional-format rule:** colour `Late Delivery %` red above 10%, amber 5 to 10%, green below 5%.
