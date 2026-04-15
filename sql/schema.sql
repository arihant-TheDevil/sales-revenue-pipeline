-- ================================================================
--  Sales & Revenue Analytics Pipeline — MySQL Star Schema
--  Arihant Pawar  |  github.com/arihantpawar
-- ================================================================

DROP DATABASE IF EXISTS sales_db;
CREATE DATABASE sales_db CHARACTER SET utf8mb4;
USE sales_db;

-- ── DIMENSION: Date ───────────────────────────────────────────────
-- Pre-populated by Python (all dates in dataset range)
CREATE TABLE IF NOT EXISTS dim_date (
    date_key        INT          PRIMARY KEY,   -- YYYYMMDD integer
    full_date       DATE         NOT NULL,
    day_of_week     TINYINT,                    -- 1=Mon ... 7=Sun
    day_name        VARCHAR(10),
    day_of_month    TINYINT,
    week_of_year    TINYINT,
    month_num       TINYINT,
    month_name      VARCHAR(12),
    quarter         TINYINT,
    year            SMALLINT,
    is_weekend      TINYINT DEFAULT 0,
    fiscal_quarter  VARCHAR(8)                  -- e.g. 'FY24-Q3'
);

-- ── DIMENSION: Geography ──────────────────────────────────────────
CREATE TABLE IF NOT EXISTS dim_geography (
    geo_key         INT AUTO_INCREMENT PRIMARY KEY,
    country         VARCHAR(60),
    region          VARCHAR(30),
    state           VARCHAR(60),
    city            VARCHAR(80),
    postal_code     VARCHAR(20),
    UNIQUE KEY uq_geo (country, state, city, postal_code)
);

-- ── DIMENSION: Customers ──────────────────────────────────────────
CREATE TABLE IF NOT EXISTS dim_customers (
    customer_key    INT AUTO_INCREMENT PRIMARY KEY,
    customer_id     VARCHAR(20)  NOT NULL UNIQUE,
    customer_name   VARCHAR(120),
    segment         VARCHAR(30),  -- Consumer / Corporate / Home Office
    geo_key         INT,
    FOREIGN KEY (geo_key) REFERENCES dim_geography(geo_key)
);

-- ── DIMENSION: Products ───────────────────────────────────────────
CREATE TABLE IF NOT EXISTS dim_products (
    product_key     INT AUTO_INCREMENT PRIMARY KEY,
    product_id      VARCHAR(30)  NOT NULL UNIQUE,
    product_name    VARCHAR(255),
    category        VARCHAR(60),   -- Furniture / Office Supplies / Technology
    sub_category    VARCHAR(60),
    FULLTEXT KEY ft_product_name (product_name)
);

-- ── FACT: Sales ───────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS fact_sales (
    sale_id         INT AUTO_INCREMENT PRIMARY KEY,
    order_id        VARCHAR(30)  NOT NULL,
    order_date_key  INT          NOT NULL,   -- FK -> dim_date
    ship_date_key   INT,                     -- FK -> dim_date
    customer_key    INT          NOT NULL,
    product_key     INT          NOT NULL,
    ship_mode       VARCHAR(30),
    quantity        INT,
    unit_price      DECIMAL(10,4),           -- derived: sales / quantity
    discount        DECIMAL(5,4),
    sales           DECIMAL(12,4),
    profit          DECIMAL(12,4),
    profit_margin   DECIMAL(8,6),            -- derived: profit / sales
    days_to_ship    TINYINT,                 -- derived: ship_date - order_date
    is_loss         TINYINT DEFAULT 0,       -- 1 if profit < 0
    FOREIGN KEY (order_date_key) REFERENCES dim_date(date_key),
    FOREIGN KEY (customer_key)  REFERENCES dim_customers(customer_key),
    FOREIGN KEY (product_key)   REFERENCES dim_products(product_key),
    INDEX idx_order_date (order_date_key),
    INDEX idx_customer   (customer_key),
    INDEX idx_product    (product_key),
    INDEX idx_order_id   (order_id)
);

-- ── INDEXES for analytics query performance ────────────────────────
CREATE INDEX idx_fact_category
    ON fact_sales(product_key, order_date_key);

CREATE INDEX idx_fact_region
    ON fact_sales(customer_key, order_date_key);
