-- 03_analysis_queries.sql  (PostgreSQL)
-- Business questions answered in SQL. Each query is self-contained.
SET search_path TO olist;

-- Q1. How is revenue trending month over month? -------------------------------------
WITH monthly AS (
    SELECT purchase_month,
           COUNT(*)                         AS orders,
           SUM(items_revenue)               AS revenue,
           ROUND(AVG(order_value), 2)       AS aov
    FROM v_orders_clean
    WHERE order_status = 'delivered'
    GROUP BY purchase_month
)
SELECT purchase_month, orders, revenue, aov,
       ROUND(100.0 * (revenue - LAG(revenue) OVER (ORDER BY purchase_month))
             / NULLIF(LAG(revenue) OVER (ORDER BY purchase_month), 0), 1) AS revenue_mom_pct
FROM monthly
ORDER BY purchase_month;

-- Q2. Which categories drive revenue, and how concentrated is it? ---------------------
WITH cat AS (
    SELECT category, SUM(price) AS revenue, COUNT(DISTINCT order_id) AS orders
    FROM v_items_clean
    GROUP BY category
)
SELECT category, revenue, orders,
       ROUND(100.0 * revenue / SUM(revenue) OVER (), 2)                              AS pct_of_total,
       ROUND(100.0 * SUM(revenue) OVER (ORDER BY revenue DESC) / SUM(revenue) OVER (), 2) AS cumulative_pct
FROM cat
ORDER BY revenue DESC
LIMIT 15;

-- Q3. What share of orders arrive late, and how does it vary by state? ----------------
SELECT customer_state,
       COUNT(*)                                        AS delivered_orders,
       ROUND(100.0 * AVG(is_late::int), 1)             AS late_pct,
       ROUND(AVG(delivery_days), 1)                    AS avg_delivery_days
FROM v_orders_clean
WHERE order_status = 'delivered' AND delivered_date IS NOT NULL
GROUP BY customer_state
HAVING COUNT(*) >= 200
ORDER BY late_pct DESC;

-- Q4. What is the cost of late delivery in customer satisfaction? ---------------------
SELECT CASE
           WHEN days_vs_estimate <= -7 THEN '1. 7+ days early'
           WHEN days_vs_estimate <= 0  THEN '2. on time (0-6 days early)'
           WHEN days_vs_estimate <= 7  THEN '3. 1-7 days late'
           ELSE                             '4. 8+ days late'
       END                                  AS delivery_bucket,
       COUNT(*)                             AS orders,
       ROUND(AVG(review_score), 2)          AS avg_review_score,
       ROUND(100.0 * AVG((review_score <= 2)::int), 1) AS pct_bad_reviews
FROM v_orders_clean
WHERE order_status = 'delivered' AND review_score IS NOT NULL AND delivered_date IS NOT NULL
GROUP BY 1
ORDER BY 1;

-- Q5. Which sellers combine high volume with poor service? (ranked within state) ------
WITH seller_stats AS (
    SELECT seller_id, seller_state,
           COUNT(DISTINCT order_id)                 AS orders,
           SUM(price)                               AS revenue,
           ROUND(100.0 * AVG(is_late::int), 1)      AS late_pct,
           ROUND(AVG(review_score), 2)              AS avg_review
    FROM v_items_clean
    GROUP BY seller_id, seller_state
    HAVING COUNT(DISTINCT order_id) >= 50
)
SELECT *,
       RANK() OVER (PARTITION BY seller_state ORDER BY late_pct DESC) AS late_rank_in_state
FROM seller_stats
WHERE late_pct > 15 AND avg_review < 3.8
ORDER BY revenue DESC
LIMIT 20;

-- Q6. How many customers buy more than once? -----------------------------------------
WITH per_customer AS (
    SELECT customer_unique_id, COUNT(*) AS orders
    FROM v_orders_clean
    WHERE order_status = 'delivered'
    GROUP BY customer_unique_id
)
SELECT orders AS orders_placed,
       COUNT(*) AS customers,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct_of_customers
FROM per_customer
GROUP BY orders
ORDER BY orders;

-- Q7. Payment-method mix and instalment behaviour -------------------------------------
SELECT payment_type,
       COUNT(DISTINCT order_id)                         AS orders,
       ROUND(SUM(payment_value), 0)                     AS total_value,
       ROUND(AVG(payment_value), 2)                     AS avg_payment,
       ROUND(AVG(payment_installments), 1)              AS avg_installments
FROM order_payments
GROUP BY payment_type
ORDER BY total_value DESC;
