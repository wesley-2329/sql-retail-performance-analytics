-- =============================================================================
-- 08  Reporting views for BI tools (Power BI, Tableau, Excel)
-- Business question: give analysts one clean table per customer and per product.
-- Concepts: CREATE VIEW, CTEs, LEFT JOIN, CASE, NULLIF, COALESCE
-- A view stores the query, not the data, so it always reflects the latest tables.
-- =============================================================================

CREATE SCHEMA IF NOT EXISTS reporting;

-- Customer 360: one row per registered customer (including those who never bought)
CREATE OR REPLACE VIEW reporting.customer_360 AS
WITH as_of AS (SELECT MAX(order_date) AS d FROM retail.fact_sales),
activity AS (
    SELECT customer_key,
           COUNT(DISTINCT order_number)  AS orders,
           SUM(sales_amount)             AS revenue,
           SUM(quantity)                 AS units,
           COUNT(DISTINCT product_key)   AS distinct_products,
           MIN(order_date)               AS first_order,
           MAX(order_date)               AS last_order
    FROM retail.fact_sales
    GROUP BY customer_key
)
SELECT c.customer_key,
       c.customer_number,
       c.first_name || ' ' || c.last_name                                  AS customer_name,
       c.country,
       c.gender,
       EXTRACT(YEAR FROM AGE((SELECT d FROM as_of), c.birthdate))::int     AS age,
       COALESCE(a.orders, 0)                                               AS orders,
       COALESCE(a.revenue, 0)                                              AS revenue,
       COALESCE(a.units, 0)                                                AS units,
       a.first_order,
       a.last_order,
       (SELECT d FROM as_of) - a.last_order                                AS days_since_last_order,
       ROUND(a.revenue / NULLIF(a.orders, 0), 2)                           AS avg_order_value,
       CASE
           WHEN a.orders IS NULL                                   THEN 'No purchase'
           WHEN a.revenue >= 5000 AND a.last_order - a.first_order >= 365 THEN 'VIP'
           WHEN a.last_order - a.first_order >= 365                THEN 'Regular'
           ELSE                                                         'New'
       END                                                                 AS customer_segment
FROM retail.dim_customers c
LEFT JOIN activity a ON a.customer_key = c.customer_key;

-- Product performance: one row per catalogue product
CREATE OR REPLACE VIEW reporting.product_performance AS
WITH sales AS (
    SELECT product_key,
           COUNT(DISTINCT order_number)  AS orders,
           COUNT(DISTINCT customer_key)  AS customers,
           SUM(quantity)                 AS units,
           SUM(sales_amount)             AS revenue,
           MAX(order_date)               AS last_sold
    FROM retail.fact_sales
    GROUP BY product_key
)
SELECT p.product_key,
       p.product_name,
       COALESCE(p.category, 'Unassigned')                       AS category,
       p.subcategory,
       p.cost                                                   AS unit_cost,
       COALESCE(s.units, 0)                                     AS units,
       COALESCE(s.revenue, 0)                                   AS revenue,
       COALESCE(s.revenue, 0) - COALESCE(s.units, 0) * p.cost   AS est_gross_profit,
       ROUND(s.revenue / NULLIF(s.units, 0), 2)                 AS avg_selling_price,
       s.orders,
       s.customers,
       s.last_sold,
       CASE
           WHEN s.revenue IS NULL     THEN 'Never sold'
           WHEN s.revenue >= 500000   THEN 'Star'
           WHEN s.revenue >= 100000   THEN 'Strong'
           WHEN s.revenue >= 10000    THEN 'Moderate'
           ELSE                            'Tail'
       END                                                      AS performance_tier
FROM retail.dim_products p
LEFT JOIN sales s ON s.product_key = p.product_key;

-- Quick summaries from the views
SELECT customer_segment, COUNT(*) AS customers, SUM(revenue) AS revenue,
       ROUND(100.0 * SUM(revenue) / SUM(SUM(revenue)) OVER (), 1) AS revenue_share_pct
FROM reporting.customer_360
GROUP BY customer_segment
ORDER BY revenue DESC;

SELECT performance_tier, COUNT(*) AS products, SUM(revenue) AS revenue
FROM reporting.product_performance
GROUP BY performance_tier
ORDER BY revenue DESC;

SELECT * FROM reporting.customer_360 ORDER BY revenue DESC LIMIT 5;
