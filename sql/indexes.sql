-- ================================================================
--  Sales & Revenue Analytics Pipeline — Performance Indexes
--  Run AFTER schema.sql and after data has been loaded
-- ================================================================

USE sales_db;

-- Composite indexes for the most common analytics join patterns
CREATE INDEX idx_fact_date_product
    ON fact_sales(order_date_key, product_key);

CREATE INDEX idx_fact_date_customer
    ON fact_sales(order_date_key, customer_key);

-- Covering index for profit analysis queries
CREATE INDEX idx_fact_profit
    ON fact_sales(is_loss, profit);

-- Covering index for discount analysis
CREATE INDEX idx_fact_discount
    ON fact_sales(discount, sales, profit);

-- Ship mode performance analysis
CREATE INDEX idx_fact_shipmode
    ON fact_sales(ship_mode, days_to_ship);
