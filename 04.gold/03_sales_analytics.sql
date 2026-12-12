
-- ============================================
-- GREEN SHOP: SALES ANALYTICS
-- Source: FACT_ORDERS, FACT_ORDER_ITEMS
-- ============================================


-- 1. OVERALL SALES PERFORMANCE
-- Tổng quan hiệu quả kinh doanh

SELECT
    COUNT(*) AS total_orders,
    SUM(order_units) AS total_units_sold,
    SUM(distinct_products) AS total_product_occurrences,
    SUM(order_revenue) AS total_revenue,
    SUM(order_profit) AS total_profit,

    AVG(order_revenue) AS average_order_value,

    SUM(order_profit) / NULLIF(SUM(order_revenue), 0)
        AS profit_margin

FROM FACT_ORDERS;


-- 2. YEARLY SALES PERFORMANCE
-- Hiệu quả kinh doanh theo năm

SELECT
    EXTRACT(YEAR FROM order_datetime) AS year,
    COUNT(*) AS total_orders,
    SUM(order_units) AS total_units_sold,
    SUM(order_revenue) AS total_revenue,
    SUM(order_profit) AS total_profit,

    AVG(order_revenue) AS average_order_value,

    SUM(order_profit) / NULLIF(SUM(order_revenue), 0)
        AS profit_margin

FROM FACT_ORDERS
GROUP BY year
ORDER BY year;


-- 3. MONTHLY SALES PERFORMANCE
-- Hiệu quả kinh doanh theo tháng

SELECT
    EXTRACT(YEAR FROM order_datetime) AS year,
    EXTRACT(MONTH FROM order_datetime) AS month,

    COUNT(*) AS total_orders,
    SUM(order_units) AS total_units_sold,
    SUM(order_revenue) AS total_revenue,
    SUM(order_profit) AS total_profit,

    AVG(order_revenue) AS average_order_value,

    SUM(order_profit) / NULLIF(SUM(order_revenue), 0)
        AS profit_margin

FROM FACT_ORDERS
GROUP BY year, month
ORDER BY year, month;


-- 4. MONTHLY REVENUE GROWTH
-- Tăng trưởng doanh thu so với tháng trước

WITH monthly_sales AS (
    SELECT
        DATE_TRUNC('month', order_datetime) AS sales_month,
        SUM(order_revenue) AS monthly_revenue
    FROM FACT_ORDERS
    GROUP BY sales_month
),

sales_growth AS (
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

    (monthly_revenue - previous_month_revenue)
        / NULLIF(previous_month_revenue, 0)
        AS revenue_growth_rate

FROM sales_growth
ORDER BY sales_month;


-- 5. DAILY SALES PERFORMANCE
-- Hiệu quả kinh doanh theo thứ trong tuần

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


-- 6. SALES BY ORDER VALUE
-- Phân nhóm đơn hàng theo giá trị đơn

WITH order_segments AS (
    SELECT
        order_id,
        order_revenue,

        CASE
            WHEN order_revenue < 100000 THEN 'Under 100K'
            WHEN order_revenue < 300000 THEN '100K - 300K'
            WHEN order_revenue < 500000 THEN '300K - 500K'
            WHEN order_revenue < 1000000 THEN '500K - 1M'
            ELSE 'Over 1M'
        END AS order_value_segment

    FROM FACT_ORDERS
)

SELECT
    order_value_segment,
    COUNT(*) AS total_orders,
    SUM(order_revenue) AS total_revenue,

    AVG(order_revenue) AS average_order_value,

    COUNT(*) * 100.0
        / SUM(COUNT(*)) OVER ()
        AS order_percentage

FROM order_segments
GROUP BY order_value_segment
ORDER BY
    CASE order_value_segment
        WHEN 'Under 100K' THEN 1
        WHEN '100K - 300K' THEN 2
        WHEN '300K - 500K' THEN 3
        WHEN '500K - 1M' THEN 4
        ELSE 5
    END;


-- 7. SALES BY PRODUCT CATEGORY
-- Doanh thu và lợi nhuận theo nhóm hàng

SELECT
    c.category_id,
    c.category_name,

    COUNT(DISTINCT i.order_id) AS total_orders,
    SUM(i.quantity) AS total_units_sold,

    SUM(i.quantity * i.unit_price) AS total_revenue,
    SUM(i.quantity * (i.unit_price - i.unit_cost))
        AS estimated_profit

FROM FACT_ORDER_ITEMS i

JOIN DIM_PRODUCTS p
    ON i.product_id = p.product_id

JOIN DIM_CATEGORIES c
    ON p.category_id = c.category_id

GROUP BY
    c.category_id,
    c.category_name

ORDER BY total_revenue DESC;
