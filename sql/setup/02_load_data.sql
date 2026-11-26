-- =============================================================================
-- 02_load_data.sql : load the CSV files (runs automatically on first start)
-- =============================================================================
-- The docker-compose file mounts ./data at /data inside the container.
-- Empty fields in the CSVs become NULL.

\copy retail.dim_customers FROM '/data/dim_customers.csv' WITH (FORMAT csv, HEADER true, NULL '')
\copy retail.dim_products  FROM '/data/dim_products.csv'  WITH (FORMAT csv, HEADER true, NULL '')
\copy retail.fact_sales    FROM '/data/fact_sales.csv'    WITH (FORMAT csv, HEADER true, NULL '')

-- Indexes on the join and filter columns used by the analysis queries
CREATE INDEX idx_sales_customer ON retail.fact_sales (customer_key);
CREATE INDEX idx_sales_product  ON retail.fact_sales (product_key);
CREATE INDEX idx_sales_date     ON retail.fact_sales (order_date);

ANALYZE retail.dim_customers;
ANALYZE retail.dim_products;
ANALYZE retail.fact_sales;

SELECT 'dim_customers' AS table_name, COUNT(*) AS row_count FROM retail.dim_customers
UNION ALL SELECT 'dim_products', COUNT(*) FROM retail.dim_products
UNION ALL SELECT 'fact_sales',   COUNT(*) FROM retail.fact_sales;
