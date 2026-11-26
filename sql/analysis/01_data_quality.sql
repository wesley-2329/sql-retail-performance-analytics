-- =============================================================================
-- 01  Data quality checks
-- Business question: can we trust this data before we report on it?
-- Concepts: COUNT / COUNT(column), LEFT JOIN ... IS NULL, GROUP BY + HAVING,
--           UNION ALL, FILTER clause
-- =============================================================================

-- 1. Row counts and missing values per important column.
--    COUNT(*) counts rows; COUNT(col) skips NULLs, so the difference = NULLs.
SELECT 'fact_sales.order_date'      AS column_checked, COUNT(*) - COUNT(order_date) AS null_values FROM retail.fact_sales
UNION ALL
SELECT 'dim_customers.birthdate',  COUNT(*) - COUNT(birthdate) FROM retail.dim_customers
UNION ALL
SELECT 'dim_products.category',    COUNT(*) - COUNT(category)  FROM retail.dim_products;

-- 2. Placeholder values: 'n/a' is stored instead of NULL for unknown country/gender.
SELECT
    COUNT(*) FILTER (WHERE country = 'n/a') AS unknown_country,
    COUNT(*) FILTER (WHERE gender  = 'n/a') AS unknown_gender
FROM retail.dim_customers;

-- 3. Orphan keys: sales that point to a customer or product that does not exist.
--    A LEFT JOIN keeps every sale; if the dimension side is NULL, there was no match.
SELECT COUNT(*) AS sales_without_customer
FROM retail.fact_sales f
LEFT JOIN retail.dim_customers c ON c.customer_key = f.customer_key
WHERE c.customer_key IS NULL;

SELECT COUNT(*) AS sales_without_product
FROM retail.fact_sales f
LEFT JOIN retail.dim_products p ON p.product_key = f.product_key
WHERE p.product_key IS NULL;

-- 4. Duplicate business keys: the same customer_id loaded twice?
--    HAVING filters groups after GROUP BY (WHERE cannot use COUNT).
SELECT customer_id, COUNT(*) AS copies
FROM retail.dim_customers
GROUP BY customer_id
HAVING COUNT(*) > 1;

-- 5. Logic checks on the sales lines.
SELECT
    COUNT(*) FILTER (WHERE sales_amount <> quantity * price)  AS amount_not_qty_x_price,
    COUNT(*) FILTER (WHERE quantity <= 0 OR price <= 0)        AS non_positive_values,
    COUNT(*) FILTER (WHERE shipping_date < order_date)         AS shipped_before_ordered,
    COUNT(*) FILTER (WHERE due_date < shipping_date)           AS due_before_shipped
FROM retail.fact_sales;

-- 6. Date coverage
SELECT MIN(order_date) AS first_order, MAX(order_date) AS last_order,
       (MAX(order_date) - MIN(order_date)) AS days_covered
FROM retail.fact_sales;
