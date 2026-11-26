-- =============================================================================
-- 06  RFM customer segmentation
-- Business question: which customers should marketing reward, win back or nurture?
-- RFM = Recency (days since last order), Frequency (orders), Monetary (spend).
-- Concepts: multiple CTEs, NTILE() scoring, CASE rules, aggregate per segment
-- =============================================================================

WITH as_of AS (
    SELECT MAX(order_date) + 1 AS d FROM retail.fact_sales      -- day after the last order
),
rfm_raw AS (
    SELECT f.customer_key,
           (SELECT d FROM as_of) - MAX(f.order_date)  AS recency_days,
           COUNT(DISTINCT f.order_number)             AS frequency,
           SUM(f.sales_amount)                        AS monetary
    FROM retail.fact_sales f
    WHERE f.order_date IS NOT NULL
    GROUP BY f.customer_key
),
rfm_scores AS (
    -- Score 1-5 for each dimension (5 = best). Recent = small recency, so order DESC.
    SELECT *,
           NTILE(5) OVER (ORDER BY recency_days DESC)            AS r_score,
           NTILE(5) OVER (ORDER BY frequency, monetary)          AS f_score,
           NTILE(5) OVER (ORDER BY monetary)                     AS m_score
    FROM rfm_raw
),
segments AS (
    SELECT *,
           CASE
               WHEN r_score >= 4 AND f_score >= 4 AND m_score >= 4 THEN 'Champions'
               WHEN f_score >= 4 AND m_score >= 3                  THEN 'Loyal'
               WHEN r_score >= 4 AND f_score <= 2                  THEN 'New / promising'
               WHEN r_score <= 2 AND m_score >= 4                  THEN 'At risk (high value)'
               WHEN r_score <= 2                                   THEN 'Lapsed'
               ELSE                                                     'Needs attention'
           END AS segment
    FROM rfm_scores
)
SELECT segment,
       COUNT(*)                                             AS customers,
       ROUND(AVG(recency_days), 0)                          AS avg_recency_days,
       ROUND(AVG(frequency), 2)                             AS avg_orders,
       ROUND(AVG(monetary), 0)                              AS avg_spend,
       SUM(monetary)                                        AS revenue,
       ROUND(100.0 * SUM(monetary) / SUM(SUM(monetary)) OVER (), 1) AS revenue_share_pct
FROM segments
GROUP BY segment
ORDER BY revenue DESC;
