-- =============================================================================
-- 07  Cohort retention
-- Business question: after their first purchase, do customers come back?
-- A cohort = all customers whose first order was in the same quarter.
-- Concepts: CTEs, MIN() OVER (PARTITION BY), DATE_TRUNC, AGE(), conditional
--           aggregation with FILTER
-- =============================================================================

WITH orders AS (
    SELECT DISTINCT customer_key, order_number, order_date
    FROM retail.fact_sales
    WHERE order_date IS NOT NULL
),
with_cohort AS (
    SELECT customer_key, order_date,
           DATE_TRUNC('quarter', MIN(order_date) OVER (PARTITION BY customer_key))::date AS cohort_quarter
    FROM orders
),
with_offset AS (
    -- quarters between the cohort quarter and the quarter of this order
    SELECT customer_key, cohort_quarter,
           (EXTRACT(YEAR FROM AGE(DATE_TRUNC('quarter', order_date), cohort_quarter)) * 4
            + EXTRACT(MONTH FROM AGE(DATE_TRUNC('quarter', order_date), cohort_quarter)) / 3)::int AS quarter_offset
    FROM with_cohort
)
-- Reading tip: the data ends in January 2014, so recent cohorts have had less time to return
-- (right-censoring). Compare cohorts at the same age, not across the whole column.
SELECT cohort_quarter,
       COUNT(DISTINCT customer_key)                                                        AS cohort_size,
       ROUND(100.0 * COUNT(DISTINCT customer_key) FILTER (WHERE quarter_offset = 1) / COUNT(DISTINCT customer_key), 1) AS q1_retention_pct,
       ROUND(100.0 * COUNT(DISTINCT customer_key) FILTER (WHERE quarter_offset = 2) / COUNT(DISTINCT customer_key), 1) AS q2_retention_pct,
       ROUND(100.0 * COUNT(DISTINCT customer_key) FILTER (WHERE quarter_offset = 4) / COUNT(DISTINCT customer_key), 1) AS q4_retention_pct,
       ROUND(100.0 * COUNT(DISTINCT customer_key) FILTER (WHERE quarter_offset >= 1) / COUNT(DISTINCT customer_key), 1) AS ever_returned_pct
FROM with_offset
GROUP BY cohort_quarter
ORDER BY cohort_quarter;
