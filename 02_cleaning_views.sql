-- 02_cleaning_views.sql  (PostgreSQL)
-- Builds clean, analysis-ready views. Power BI connects to these views.
SET search_path TO olist;

-- Data-quality checks (run and record the results in the README) -----------------
-- 1) Delivered orders with no delivery date
SELECT COUNT(*) AS delivered_without_date
FROM orders
WHERE order_status = 'delivered' AND order_delivered_customer_date IS NULL;

-- 2) Orders with no items
SELECT COUNT(*) AS orders_without_items
FROM orders o
LEFT JOIN order_items i USING (order_id)
WHERE i.order_id IS NULL;

-- 3) Products with no English category
SELECT COUNT(*) AS products_without_translation
FROM products p
LEFT JOIN category_translation t USING (product_category_name)
WHERE t.product_category_name IS NULL;

-- Clean order-level fact view -----------------------------------------------------
CREATE OR REPLACE VIEW v_orders_clean AS
WITH item_totals AS (
    SELECT order_id,
           COUNT(*)            AS items,
           SUM(price)          AS items_revenue,
           SUM(freight_value)  AS freight
    FROM order_items
    GROUP BY order_id
),
review AS (
    -- some orders have several reviews; keep the latest
    SELECT DISTINCT ON (order_id) order_id, review_score
    FROM order_reviews
    ORDER BY order_id, review_answer_timestamp DESC
)
SELECT
    o.order_id,
    c.customer_unique_id,
    c.customer_state,
    c.customer_city,
    o.order_status,
    o.order_purchase_timestamp::date                                    AS purchase_date,
    DATE_TRUNC('month', o.order_purchase_timestamp)::date               AS purchase_month,
    it.items,
    it.items_revenue,
    it.freight,
    it.items_revenue + it.freight                                       AS order_value,
    o.order_delivered_customer_date::date                               AS delivered_date,
    o.order_estimated_delivery_date::date                               AS estimated_date,
    EXTRACT(DAY FROM o.order_delivered_customer_date - o.order_purchase_timestamp)       AS delivery_days,
    EXTRACT(DAY FROM o.order_delivered_customer_date - o.order_estimated_delivery_date)  AS days_vs_estimate,
    (o.order_delivered_customer_date > o.order_estimated_delivery_date)                  AS is_late,
    r.review_score
FROM orders o
JOIN customers c   USING (customer_id)
JOIN item_totals it USING (order_id)
LEFT JOIN review r  USING (order_id)
WHERE o.order_status NOT IN ('canceled', 'unavailable');

-- Clean item-level view (for category / seller analysis) ----------------------------
CREATE OR REPLACE VIEW v_items_clean AS
SELECT
    i.order_id,
    i.order_item_id,
    i.price,
    i.freight_value,
    COALESCE(t.product_category_name_english, 'unknown') AS category,
    s.seller_id,
    s.seller_state,
    o.purchase_month,
    o.is_late,
    o.review_score
FROM order_items i
JOIN products p              USING (product_id)
LEFT JOIN category_translation t ON t.product_category_name = p.product_category_name
JOIN sellers s               USING (seller_id)
JOIN v_orders_clean o        USING (order_id);
