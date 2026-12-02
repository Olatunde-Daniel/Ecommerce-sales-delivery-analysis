# Dashboard specification

Build in Power BI Desktop, connect to PostgreSQL views `v_orders_clean` and `v_items_clean` (or import `data/processed/orders_clean.csv`).

## Page 1: Executive overview
- **KPI cards (top row):** Total Revenue, Total Orders, Avg Order Value, Late Delivery %, Avg Review Score
- **Line chart:** Revenue by month with Revenue MoM % as tooltip
- **Bar chart:** Top 10 categories by revenue
- **Filled map or bar:** Revenue by customer state
- **Slicers:** Year, Month, Customer State

## Page 2: Delivery performance
- **KPI cards:** Late Delivery %, Avg Delivery Days, Avg Review Score
- **Bar chart:** Late % by state (sorted, conditional colour)
- **Column chart:** Avg review score by delivery bucket (early / on time / late / very late)
- **Table:** Worst 15 sellers by Late % with orders, revenue, avg review (min. 50 orders)
- **Slicers:** State, Category

## Page 3: Customers and payments
- **Donut:** Payment type share
- **Column chart:** Customers by number of orders placed (shows the repeat-purchase problem)
- **KPI:** Repeat Customer %

## Design rules
- One colour for "good" (blue), one for "problem" (orange). Don't use more than 3 colours.
- Titles state the takeaway, e.g. "Late deliveries cut review scores by more than 1 point".
- Export a PDF to `powerbi/dashboard.pdf` and screenshots to `images/`.
- Optional: publish to Power BI Service and add the public link in the README.
