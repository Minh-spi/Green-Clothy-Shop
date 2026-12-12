
-- ============================================
-- GREEN SHOP: SEASONALITY ANALYTICS
-- Source: FACT_ORDERS
-- Engine: DuckDB
-- ============================================


-- 1. YEARLY SALES TREND
-- Xu hướng doanh thu và lợi nhuận theo năm

SELECT
    EXTRACT(YEAR FROM order_datetime) AS year,

    COUNT(*) AS total_orders,
    SUM(order_units) AS total_units_sold,
    SUM(order_revenue) AS total_revenue,
    SUM(order_profit) AS total_profit,

    AVG(order_revenue) AS average_order_value,

    SUM(order_profit)
        / NULLIF(SUM(order_revenue), 0)
        AS profit_margin

FROM FACT_ORDERS

GROUP BY year
ORDER BY year;


-- 2. MONTHLY SALES TREND
-- Xu hướng kinh doanh theo từng tháng

SELECT
    EXTRACT(YEAR FROM order_datetime) AS year,
    EXTRACT(MONTH FROM order_datetime) AS month,

    COUNT(*) AS total_orders,
    SUM(order_units) AS total_units_sold,
    SUM(order_revenue) AS total_revenue,
    SUM(order_profit) AS total_profit

FROM FACT_ORDERS

GROUP BY year, month
ORDER BY year, month;


-- 3. MONTH-OVER-MONTH REVENUE GROWTH
-- Tăng trưởng doanh thu tháng liền trước

WITH monthly_sales AS (
    SELECT
        DATE_TRUNC('month', order_datetime) AS sales_month,
        SUM(order_revenue) AS monthly_revenue

    FROM FACT_ORDERS
    GROUP BY sales_month
),

monthly_growth AS (
    SELECT
        sales_month,
        monthly_revenue,

        LAG(monthly_revenue) OVER (
            ORDER BY sales_month
        ) AS previous_month_revenue

    FROM monthly_sales
)

SELECT
    sales_month,
    monthly_revenue,
    previous_month_revenue,

    (
        monthly_revenue - previous_month_revenue
    ) / NULLIF(previous_month_revenue, 0)
        AS revenue_growth_rate

FROM monthly_growth
ORDER BY sales_month;


-- 4. YEAR-OVER-YEAR MONTHLY COMPARISON
-- So sánh cùng tháng giữa các năm

WITH monthly_sales AS (
    SELECT
        EXTRACT(YEAR FROM order_datetime) AS year,
        EXTRACT(MONTH FROM order_datetime) AS month,
        SUM(order_revenue) AS monthly_revenue

    FROM FACT_ORDERS
    GROUP BY year, month
),

yearly_comparison AS (
    SELECT
        year,
        month,
        monthly_revenue,

        LAG(monthly_revenue, 1) OVER (
            PARTITION BY month
            ORDER BY year
        ) AS previous_year_revenue

    FROM monthly_sales
)

SELECT
    year,
    month,
    monthly_revenue,
    previous_year_revenue,

    (
        monthly_revenue - previous_year_revenue
    ) / NULLIF(previous_year_revenue, 0)
        AS yoy_growth_rate

FROM yearly_comparison
ORDER BY year, month;


-- 5. MONTHLY SEASONALITY
-- Tổng hợp hiệu quả theo tháng trong năm,
-- không phân biệt năm

SELECT
    EXTRACT(MONTH FROM order_datetime) AS month,

    COUNT(*) AS total_orders,
    SUM(order_units) AS total_units_sold,

    SUM(order_revenue) AS total_revenue,
    SUM(order_profit) AS total_profit,

    AVG(order_revenue) AS average_order_value,

    SUM(order_revenue) * 100.0
        / SUM(SUM(order_revenue)) OVER ()
        AS revenue_share

FROM FACT_ORDERS

GROUP BY month
ORDER BY month;


-- 6. WEEKDAY PERFORMANCE
-- So sánh hiệu quả kinh doanh theo thứ trong tuần

SELECT
    DAYOFWEEK(order_datetime) AS weekday_number,
    DAYNAME(order_datetime) AS weekday_name,

    COUNT(*) AS total_orders,
    SUM(order_units) AS total_units_sold,

    SUM(order_revenue) AS total_revenue,
    SUM(order_profit) AS total_profit,

    AVG(order_revenue) AS average_order_value

FROM FACT_ORDERS

GROUP BY weekday_number, weekday_name
ORDER BY weekday_number;


-- 7. DAILY SALES PERFORMANCE
-- Phân tích doanh thu theo ngày trong tháng

SELECT
    EXTRACT(DAY FROM order_datetime) AS day_of_month,

    COUNT(*) AS total_orders,
    SUM(order_units) AS total_units_sold,

    SUM(order_revenue) AS total_revenue,
    SUM(order_profit) AS total_profit

FROM FACT_ORDERS

GROUP BY day_of_month
ORDER BY day_of_month;
