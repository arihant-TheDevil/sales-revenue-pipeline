-- ================================================================
--  Sales & Revenue Analytics Pipeline — 10 Business Analytics Queries
--  Arihant Pawar  |  github.com/arihantpawar
--
--  Concepts covered: aggregation, GROUP BY, window functions
--  (RANK, DENSE_RANK, LAG, SUM OVER, NTILE), CTEs, HAVING,
--  ROLLUP, subqueries, date arithmetic, CASE expressions.
-- ================================================================

USE sales_db;

-- ─────────────────────────────────────────────────────────────────
-- Q1: Executive overview KPIs
--     Concept: Aggregation
-- ─────────────────────────────────────────────────────────────────
SELECT
    COUNT(DISTINCT order_id)                          AS total_orders,
    COUNT(*)                                           AS total_line_items,
    ROUND(SUM(sales), 2)                               AS total_revenue,
    ROUND(SUM(profit), 2)                              AS total_profit,
    ROUND(SUM(profit) / NULLIF(SUM(sales),0)*100, 2)  AS overall_margin_pct,
    ROUND(AVG(days_to_ship), 1)                        AS avg_ship_days
FROM fact_sales;


-- ─────────────────────────────────────────────────────────────────
-- Q2: Month-over-Month revenue trend
--     Concept: Window Function · LAG
-- ─────────────────────────────────────────────────────────────────
WITH monthly AS (
    SELECT
        d.year,
        d.month_num,
        d.month_name,
        ROUND(SUM(f.sales), 2)  AS revenue
    FROM fact_sales f
    JOIN dim_date  d ON f.order_date_key = d.date_key
    GROUP BY d.year, d.month_num, d.month_name
)
SELECT
    year, month_name,
    revenue,
    LAG(revenue) OVER (ORDER BY year, month_num)  AS prev_month_revenue,
    ROUND(
        (revenue - LAG(revenue) OVER (ORDER BY year, month_num))
        / NULLIF(LAG(revenue) OVER (ORDER BY year, month_num), 0) * 100,
    2)                                             AS mom_growth_pct
FROM monthly
ORDER BY year, month_num;


-- ─────────────────────────────────────────────────────────────────
-- Q3: Year-over-Year revenue by product category (pivot-style)
--     Concept: CASE · Pivot
-- ─────────────────────────────────────────────────────────────────
SELECT
    p.category,
    ROUND(SUM(CASE WHEN d.year = 2021 THEN f.sales ELSE 0 END), 2) AS rev_2021,
    ROUND(SUM(CASE WHEN d.year = 2022 THEN f.sales ELSE 0 END), 2) AS rev_2022,
    ROUND(SUM(CASE WHEN d.year = 2023 THEN f.sales ELSE 0 END), 2) AS rev_2023,
    ROUND(SUM(CASE WHEN d.year = 2024 THEN f.sales ELSE 0 END), 2) AS rev_2024,
    ROUND(SUM(f.sales), 2)                                          AS total_revenue
FROM fact_sales    f
JOIN dim_products  p ON f.product_key   = p.product_key
JOIN dim_date      d ON f.order_date_key = d.date_key
GROUP BY p.category
ORDER BY total_revenue DESC;


-- ─────────────────────────────────────────────────────────────────
-- Q4: Top products by revenue + independent profit rank
--     Concept: Window Function · DENSE_RANK
-- ─────────────────────────────────────────────────────────────────
SELECT
    p.product_name,
    p.category,
    p.sub_category,
    ROUND(SUM(f.sales), 2)   AS total_revenue,
    ROUND(SUM(f.profit), 2)  AS total_profit,
    DENSE_RANK() OVER (ORDER BY SUM(f.sales)  DESC) AS revenue_rank,
    DENSE_RANK() OVER (ORDER BY SUM(f.profit) DESC) AS profit_rank
FROM fact_sales   f
JOIN dim_products p ON f.product_key = p.product_key
GROUP BY p.product_key, p.product_name, p.category, p.sub_category
ORDER BY revenue_rank
LIMIT 10;


-- ─────────────────────────────────────────────────────────────────
-- Q5: Rolling 90-day revenue per calendar day
--     Concept: Window Function · Frames (ROWS BETWEEN)
-- ─────────────────────────────────────────────────────────────────
WITH daily_rev AS (
    SELECT
        d.full_date,
        ROUND(SUM(f.sales), 2) AS day_revenue
    FROM fact_sales f
    JOIN dim_date   d ON f.order_date_key = d.date_key
    GROUP BY d.full_date
)
SELECT
    full_date,
    day_revenue,
    ROUND(SUM(day_revenue) OVER (
        ORDER BY full_date
        ROWS BETWEEN 89 PRECEDING AND CURRENT ROW
    ), 2)  AS rolling_90d_revenue
FROM daily_rev
ORDER BY full_date;


-- ─────────────────────────────────────────────────────────────────
-- Q6: Revenue breakdown by region × customer segment
--     Concept: GROUP BY · ROLLUP (subtotals/grand total)
-- ─────────────────────────────────────────────────────────────────
SELECT
    g.region,
    c.segment,
    COUNT(DISTINCT f.order_id)            AS orders,
    ROUND(SUM(f.sales),  2)               AS revenue,
    ROUND(SUM(f.profit), 2)               AS profit,
    ROUND(AVG(f.profit_margin) * 100, 2)  AS avg_margin_pct
FROM fact_sales     f
JOIN dim_customers  c ON f.customer_key = c.customer_key
JOIN dim_geography  g ON c.geo_key      = g.geo_key
GROUP BY g.region, c.segment WITH ROLLUP
ORDER BY g.region, c.segment;


-- ─────────────────────────────────────────────────────────────────
-- Q7: Loss-making order analysis
--     Concept: CTE · HAVING · Subquery
-- ─────────────────────────────────────────────────────────────────
WITH loss_orders AS (
    SELECT
        f.order_id,
        p.category,
        p.sub_category,
        f.discount,
        f.sales,
        f.profit
    FROM fact_sales   f
    JOIN dim_products p ON f.product_key = p.product_key
    WHERE f.is_loss = 1
)
SELECT
    sub_category,
    COUNT(*)                          AS loss_orders,
    ROUND(SUM(profit), 2)             AS total_loss,
    ROUND(AVG(discount) * 100, 1)     AS avg_discount_pct,
    ROUND(AVG(sales), 2)              AS avg_order_value
FROM loss_orders
GROUP BY sub_category
HAVING COUNT(*) > 5              -- only sub-categories with systemic losses
ORDER BY total_loss ASC;         -- most negative first


-- ─────────────────────────────────────────────────────────────────
-- Q8: Customer lifetime value with revenue percentile ranking
--     Concept: CTE · Window · NTILE · RANK
-- ─────────────────────────────────────────────────────────────────
WITH clv AS (
    SELECT
        c.customer_id,
        c.customer_name,
        c.segment,
        COUNT(DISTINCT f.order_id)    AS total_orders,
        ROUND(SUM(f.sales),  2)       AS lifetime_revenue,
        ROUND(SUM(f.profit), 2)       AS lifetime_profit,
        MIN(d.full_date)              AS first_order_date,
        MAX(d.full_date)              AS last_order_date
    FROM fact_sales    f
    JOIN dim_customers c ON f.customer_key   = c.customer_key
    JOIN dim_date      d ON f.order_date_key = d.date_key
    GROUP BY c.customer_id, c.customer_name, c.segment
)
SELECT
    customer_name, segment, total_orders,
    lifetime_revenue, lifetime_profit,
    first_order_date, last_order_date,
    NTILE(4) OVER (ORDER BY lifetime_revenue DESC) AS revenue_quartile,
    -- Quartile 1 = Top 25% highest-value customers
    RANK()   OVER (ORDER BY lifetime_revenue DESC) AS clv_rank
FROM clv
ORDER BY clv_rank
LIMIT 20;


-- ─────────────────────────────────────────────────────────────────
-- Q9: Quarter-over-Quarter revenue change per product category
--     Concept: Multi-CTE · QoQ · LAG with PARTITION
-- ─────────────────────────────────────────────────────────────────
WITH quarterly AS (
    SELECT
        p.category,
        d.year,
        d.quarter,
        CONCAT(d.year, '-Q', d.quarter)  AS period,
        ROUND(SUM(f.sales), 2)           AS revenue
    FROM fact_sales   f
    JOIN dim_products p ON f.product_key   = p.product_key
    JOIN dim_date     d ON f.order_date_key = d.date_key
    GROUP BY p.category, d.year, d.quarter
),
with_prev AS (
    SELECT
        category, period, revenue,
        LAG(revenue) OVER (
            PARTITION BY category
            ORDER BY year, quarter
        ) AS prev_quarter_revenue
    FROM quarterly
)
SELECT
    category, period, revenue, prev_quarter_revenue,
    ROUND(
        (revenue - prev_quarter_revenue)
        / NULLIF(prev_quarter_revenue, 0) * 100,
    2) AS qoq_growth_pct
FROM with_prev
ORDER BY category, period;


-- ─────────────────────────────────────────────────────────────────
-- Q10: Shipping SLA analysis — which ship modes breach delivery targets?
--      Concept: Date arithmetic · CASE · SLA thresholds
-- ─────────────────────────────────────────────────────────────────
SELECT
    f.ship_mode,
    COUNT(*)                              AS total_shipments,
    ROUND(AVG(f.days_to_ship), 1)         AS avg_days_to_ship,
    MAX(f.days_to_ship)                   AS max_days,
    -- SLA definition: Standard=5d, Second Class=3d, First Class=2d, Same Day=0d
    SUM(CASE
        WHEN f.ship_mode = 'Standard Class' AND f.days_to_ship > 5 THEN 1
        WHEN f.ship_mode = 'Second Class'   AND f.days_to_ship > 3 THEN 1
        WHEN f.ship_mode = 'First Class'    AND f.days_to_ship > 2 THEN 1
        WHEN f.ship_mode = 'Same Day'       AND f.days_to_ship > 0 THEN 1
        ELSE 0
    END)                                  AS sla_breaches,
    ROUND(
        SUM(CASE
            WHEN f.ship_mode = 'Standard Class' AND f.days_to_ship > 5 THEN 1
            WHEN f.ship_mode = 'Second Class'   AND f.days_to_ship > 3 THEN 1
            WHEN f.ship_mode = 'First Class'    AND f.days_to_ship > 2 THEN 1
            WHEN f.ship_mode = 'Same Day'       AND f.days_to_ship > 0 THEN 1
            ELSE 0
        END) / COUNT(*) * 100, 2
    )                                     AS breach_rate_pct
FROM fact_sales f
GROUP BY f.ship_mode
ORDER BY breach_rate_pct DESC;
