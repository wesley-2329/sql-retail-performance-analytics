-- =============================================================================
-- 05  Customer analysis
-- Business question: who are the customers, and how concentrated is revenue?
-- Concepts: LEFT JOIN, GROUP BY + HAVING, CASE age bands, correlated subquery,
--           cumulative SUM() OVER for a Pareto curve, NTILE
-- =============================================================================

-- 1. Revenue and customers by country.
SELECT c.country,
       COUNT(DISTINCT f.customer_key)                     AS customers,
       SUM(f.sales_amount)                                AS revenue,
       ROUND(SUM(f.sales_amount) / COUNT(DISTINCT f.customer_key), 0) AS revenue_per_customer
FROM retail.fact_sales f
LEFT JOIN retail.dim_customers c ON c.customer_key = f.customer_key
GROUP BY c.country
ORDER BY revenue DESC;

-- 2. Age bands at the last date in the data (not today's date, so results never drift).
WITH as_of AS (SELECT MAX(order_date) AS d FROM retail.fact_sales),
customer_age AS (
    SELECT c.customer_key,
           EXTRACT(YEAR FROM AGE((SELECT d FROM as_of), c.birthdate))::int AS age
    FROM retail.dim_customers c
)
SELECT CASE
           WHEN age IS NULL THEN 'Unknown'
           WHEN age < 35    THEN 'Under 35'
           WHEN age < 50    THEN '35-49'
           WHEN age < 65    THEN '50-64'
           ELSE                  '65+'
       END                                AS age_band,
       COUNT(DISTINCT a.customer_key)     AS customers,
       SUM(f.sales_amount)                AS revenue
FROM customer_age a
INNER JOIN retail.fact_sales f ON f.customer_key = a.customer_key
GROUP BY 1
ORDER BY revenue DESC;

-- 3. How many customers placed 3 or more orders? (HAVING on a COUNT)
SELECT COUNT(*) AS customers_with_3_plus_orders
FROM (
    SELECT customer_key
    FROM retail.fact_sales
    GROUP BY customer_key
    HAVING COUNT(DISTINCT order_number) >= 3
) loyal;

-- 4. Customers who spend more than the average customer in their own country.
--    Correlated subquery: the inner query is re-evaluated for each outer row (each country).
WITH customer_spend AS (
    SELECT c.customer_key, c.country, SUM(f.sales_amount) AS spend
    FROM retail.fact_sales f
    INNER JOIN retail.dim_customers c ON c.customer_key = f.customer_key
    GROUP BY c.customer_key, c.country
)
SELECT o.country,
       COUNT(*)                                       AS above_country_average,
       ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM customer_spend x WHERE x.country = o.country), 1)
                                                      AS pct_of_country_customers
FROM customer_spend o
WHERE o.spend > (SELECT AVG(i.spend) FROM customer_spend i WHERE i.country = o.country)
GROUP BY o.country
ORDER BY above_country_average DESC;

-- 5. Pareto: what share of revenue comes from the top 10% / 20% / 50% of customers?
WITH customer_spend AS (
    SELECT customer_key, SUM(sales_amount) AS spend
    FROM retail.fact_sales
    GROUP BY customer_key
),
ranked AS (
    SELECT spend,
           NTILE(10) OVER (ORDER BY spend DESC)  AS decile,   -- 1 = top 10% of customers
           SUM(spend) OVER ()                    AS total
    FROM customer_spend
)
SELECT decile,
       ROUND(100.0 * SUM(spend) / MAX(total), 1)                                   AS revenue_share_pct,
       ROUND(100.0 * SUM(SUM(spend)) OVER (ORDER BY decile) / MAX(total), 1)       AS cumulative_share_pct
FROM ranked
GROUP BY decile
ORDER BY decile;
