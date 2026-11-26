-- =============================================================================
-- 01_schema.sql : create the star schema (runs automatically on first start)
-- =============================================================================
-- Star schema = one fact table of sales events + dimension tables that
-- describe them. Keys link fact_sales to the two dimensions.

DROP SCHEMA IF EXISTS retail CASCADE;
CREATE SCHEMA retail;

CREATE TABLE retail.dim_customers (
    customer_key     INTEGER PRIMARY KEY,
    customer_id      INTEGER      NOT NULL,
    customer_number  VARCHAR(20)  NOT NULL,
    first_name       VARCHAR(50),
    last_name        VARCHAR(50),
    country          VARCHAR(50),
    marital_status   VARCHAR(20),
    gender           VARCHAR(10),
    birthdate        DATE,
    create_date      DATE
);

CREATE TABLE retail.dim_products (
    product_key      INTEGER PRIMARY KEY,
    product_id       INTEGER      NOT NULL,
    product_number   VARCHAR(30)  NOT NULL,
    product_name     VARCHAR(100) NOT NULL,
    category_id      VARCHAR(10),
    category         VARCHAR(50),
    subcategory      VARCHAR(50),
    maintenance      VARCHAR(10),
    cost             NUMERIC(10,2),
    product_line     VARCHAR(20),
    start_date       DATE
);

CREATE TABLE retail.fact_sales (
    order_number     VARCHAR(20)  NOT NULL,
    product_key      INTEGER      NOT NULL REFERENCES retail.dim_products (product_key),
    customer_key     INTEGER      NOT NULL REFERENCES retail.dim_customers (customer_key),
    order_date       DATE,
    shipping_date    DATE,
    due_date         DATE,
    sales_amount     NUMERIC(12,2) NOT NULL,
    quantity         INTEGER       NOT NULL,
    price            NUMERIC(12,2) NOT NULL,
    PRIMARY KEY (order_number, product_key)
);
