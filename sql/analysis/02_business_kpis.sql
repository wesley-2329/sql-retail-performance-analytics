-- =============================================================================
-- 02  Business KPI overview
-- Business question: how big is the business?
-- Concepts: aggregate functions, COUNT(DISTINCT), CTE, scalar subqueries
-- =============================================================================

WITH order_totals AS (               -- one row per order
    SELECT order_number, customer_key, SUM(sales_amount) AS order_value
    FROM retail.fact_sales
    GROUP BY order_number, customer_key
)
SELECT
    (SELECT SUM(sales_amount) FROM retail.fact_sales)                       AS total_revenue,
    (SELECT SUM(quantity)     FROM retail.fact_sales)                       AS units_sold,
    COUNT(*)                                                                AS total_orders,
    COUNT(DISTINCT customer_key)                                            AS buying_customers,
    (SELECT COUNT(*) FROM retail.dim_customers)                             AS registered_customers,
    ROUND(AVG(order_value), 2)                                              AS avg_order_value,
    ROUND(COUNT(*)::numeric / COUNT(DISTINCT customer_key), 2)              AS orders_per_customer,
    (SELECT COUNT(DISTINCT product_key) FROM retail.fact_sales)             AS products_sold,
    (SELECT COUNT(*) FROM retail.dim_products)                              AS products_in_catalogue
FROM order_totals;
