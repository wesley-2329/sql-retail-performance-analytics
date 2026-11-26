-- =============================================================================
-- 04  Product and category performance
-- Business question: what sells, what earns, and what never sells?
-- Concepts: INNER JOIN, GROUP BY + HAVING, SUM() OVER () for share of total,
--           DENSE_RANK() OVER (PARTITION BY ...), NOT EXISTS, CASE
-- =============================================================================

-- 1. Revenue, estimated gross profit and share of total by category.
--    INNER JOIN: only sales whose product exists (all of them, see script 01).
--    Profit uses the catalogue cost per unit, so it is an estimate.
SELECT p.category,
       SUM(f.sales_amount)                                            AS revenue,
       SUM(f.sales_amount - f.quantity * p.cost)                      AS est_gross_profit,
       ROUND(100.0 * SUM(f.sales_amount - f.quantity * p.cost) / SUM(f.sales_amount), 1) AS est_margin_pct,
       ROUND(100.0 * SUM(f.sales_amount) / SUM(SUM(f.sales_amount)) OVER (), 2)          AS revenue_share_pct
FROM retail.fact_sales f
INNER JOIN retail.dim_products p ON p.product_key = f.product_key
GROUP BY p.category
ORDER BY revenue DESC;

-- 2. Sub-categories that earn more than $100,000 (HAVING filters the groups).
SELECT p.category, p.subcategory, SUM(f.sales_amount) AS revenue, SUM(f.quantity) AS units
FROM retail.fact_sales f
INNER JOIN retail.dim_products p ON p.product_key = f.product_key
GROUP BY p.category, p.subcategory
HAVING SUM(f.sales_amount) > 100000
ORDER BY revenue DESC;

-- 3. Top 3 products inside each category.
--    PARTITION BY restarts the ranking for every category;
--    DENSE_RANK gives ties the same rank without gaps.
WITH product_revenue AS (
    SELECT p.category, p.product_name, SUM(f.sales_amount) AS revenue
    FROM retail.fact_sales f
    INNER JOIN retail.dim_products p ON p.product_key = f.product_key
    GROUP BY p.category, p.product_name
),
ranked AS (
    SELECT *, DENSE_RANK() OVER (PARTITION BY category ORDER BY revenue DESC) AS rank_in_category
    FROM product_revenue
)
SELECT category, rank_in_category, product_name, revenue
FROM ranked
WHERE rank_in_category <= 3
ORDER BY category, rank_in_category;

-- 4. Products in the catalogue that never sold.
--    NOT EXISTS is true when the subquery finds no matching sale.
SELECT COALESCE(p.category, 'Unassigned') AS category, COUNT(*) AS products_never_sold
FROM retail.dim_products p
WHERE NOT EXISTS (SELECT 1 FROM retail.fact_sales f WHERE f.product_key = p.product_key)
GROUP BY p.category
ORDER BY products_never_sold DESC;

-- 5. Product revenue tiers (CASE turns a number into a label).
WITH product_revenue AS (
    SELECT product_key, SUM(sales_amount) AS revenue
    FROM retail.fact_sales
    GROUP BY product_key
)
SELECT CASE
           WHEN revenue >= 500000 THEN '1. Star (>= $500k)'
           WHEN revenue >= 100000 THEN '2. Strong ($100k-$500k)'
           WHEN revenue >= 10000  THEN '3. Moderate ($10k-$100k)'
           ELSE                        '4. Tail (< $10k)'
       END                     AS revenue_tier,
       COUNT(*)                AS products,
       SUM(revenue)            AS revenue
FROM product_revenue
GROUP BY 1
ORDER BY 1;
