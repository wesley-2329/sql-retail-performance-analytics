-- =============================================================================
-- 03  Sales trends over time
-- Business question: is revenue growing, and how fast?
-- Concepts: DATE_TRUNC, EXTRACT, window functions LAG / SUM OVER / AVG OVER
--           with ROWS BETWEEN (moving average), CTE
-- =============================================================================

-- 1. Yearly revenue and year-over-year growth.
--    LAG() reads the previous row's value in the window (the previous year).
WITH yearly AS (
    SELECT EXTRACT(YEAR FROM order_date)::int AS order_year,
           SUM(sales_amount)                  AS revenue,
           COUNT(DISTINCT customer_key)       AS customers,
           COUNT(DISTINCT DATE_TRUNC('month', order_date)) AS months_with_sales
    FROM retail.fact_sales
    WHERE order_date IS NOT NULL
    GROUP BY 1
)
-- Note: 2010 (1 month) and 2014 (1 month) are partial years, so compare 2011-2013 only.
SELECT order_year, months_with_sales, revenue, customers,
       LAG(revenue) OVER (ORDER BY order_year) AS previous_year_revenue,
       ROUND(100.0 * (revenue - LAG(revenue) OVER (ORDER BY order_year))
             / LAG(revenue) OVER (ORDER BY order_year), 1) AS yoy_growth_pct
FROM yearly
ORDER BY order_year;

-- 2. Monthly revenue with month-over-month change, 3-month moving average
--    and a running total that restarts every year.
WITH monthly AS (
    SELECT DATE_TRUNC('month', order_date)::date AS month,
           SUM(sales_amount)                     AS revenue
    FROM retail.fact_sales
    WHERE order_date IS NOT NULL
    GROUP BY 1
)
SELECT month,
       revenue,
       ROUND(100.0 * (revenue - LAG(revenue) OVER w) / LAG(revenue) OVER w, 1)      AS mom_change_pct,
       ROUND(AVG(revenue) OVER (ORDER BY month ROWS BETWEEN 2 PRECEDING AND CURRENT ROW), 0)
                                                                                   AS moving_avg_3m,
       SUM(revenue) OVER (PARTITION BY EXTRACT(YEAR FROM month) ORDER BY month)    AS ytd_revenue
FROM monthly
WINDOW w AS (ORDER BY month)
ORDER BY month;
