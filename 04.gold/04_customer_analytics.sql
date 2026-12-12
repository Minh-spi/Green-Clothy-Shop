
-- ============================================
-- GREEN SHOP: CUSTOMER ANALYTICS
-- Source: DIM_CUSTOMERS_PRIVATE,
--         DIM_SEGMENTS, FACT_ORDERS
-- ============================================


-- 1. OVERALL CUSTOMER PERFORMANCE
-- Tổng quan hiệu quả khách hàng

SELECT
    COUNT(*) AS total_customers,
    COUNT(*) FILTER (
        WHERE order_count > 1
    ) AS repeat_customers,

    COUNT(*) FILTER (
        WHERE order_count = 1
    ) AS one_time_customers,

    SUM(total_revenue) AS total_revenue,
    AVG(total_revenue) AS average_customer_revenue,
    AVG(order_count) AS average_orders_per_customer

FROM (
    SELECT
        customer_id,
        COUNT(*) AS order_count,
        SUM(order_revenue) AS total_revenue
    FROM FACT_ORDERS
    GROUP BY customer_id
);


-- 2. CUSTOMER SEGMENT PERFORMANCE
-- Hiệu quả theo phân khúc khách hàng

SELECT
    s.segment_id,
    s.segment_description,

    COUNT(DISTINCT c.customer_id) AS total_customers,
    COUNT(DISTINCT o.order_id) AS total_orders,

    SUM(o.order_revenue) AS total_revenue,
    SUM(o.order_profit) AS total_profit,
    SUM(o.order_units) AS total_units_sold,

    AVG(o.order_revenue) AS average_order_value,

    SUM(o.order_profit)
        / NULLIF(SUM(o.order_revenue), 0)
        AS profit_margin

FROM DIM_SEGMENTS s

JOIN DIM_CUSTOMERS_PRIVATE c
    ON s.segment_id = c.segment_id

JOIN FACT_ORDERS o
    ON c.customer_id = o.customer_id

GROUP BY
    s.segment_id,
    s.segment_description

ORDER BY total_revenue DESC;


-- 3. CUSTOMER PURCHASE BEHAVIOR
-- Tần suất và giá trị mua hàng của từng khách hàng

SELECT
    c.customer_id,
    c.segment_id,

    COUNT(o.order_id) AS total_orders,
    SUM(o.order_units) AS total_units,

    SUM(o.order_revenue) AS total_revenue,
    SUM(o.order_profit) AS total_profit,

    AVG(o.order_revenue) AS average_order_value,

    MIN(o.order_datetime) AS first_order_date,
    MAX(o.order_datetime) AS last_order_date

FROM DIM_CUSTOMERS_PRIVATE c

JOIN FACT_ORDERS o
    ON c.customer_id = o.customer_id

GROUP BY
    c.customer_id,
    c.segment_id

ORDER BY total_revenue DESC;


-- 4. CUSTOMER PURCHASE FREQUENCY
-- Phân nhóm khách hàng theo số lần mua

WITH customer_orders AS (
    SELECT
        customer_id,
        COUNT(*) AS total_orders,
        SUM(order_revenue) AS total_revenue

    FROM FACT_ORDERS
    GROUP BY customer_id
),

customer_groups AS (
    SELECT
        customer_id,
        total_orders,
        total_revenue,

        CASE
            WHEN total_orders = 1 THEN 'One-time'
            WHEN total_orders BETWEEN 2 AND 5 THEN '2-5 Orders'
            WHEN total_orders BETWEEN 6 AND 10 THEN '6-10 Orders'
            ELSE 'Over 10 Orders'
        END AS purchase_frequency

    FROM customer_orders
)

SELECT
    purchase_frequency,

    COUNT(*) AS total_customers,
    SUM(total_orders) AS total_orders,
    SUM(total_revenue) AS total_revenue,

    AVG(total_revenue) AS average_customer_revenue,

    COUNT(*) * 100.0
        / SUM(COUNT(*)) OVER ()
        AS customer_percentage

FROM customer_groups

GROUP BY purchase_frequency

ORDER BY
    CASE purchase_frequency
        WHEN 'One-time' THEN 1
        WHEN '2-5 Orders' THEN 2
        WHEN '6-10 Orders' THEN 3
        ELSE 4
    END;


-- 5. TOP 20 CUSTOMERS BY REVENUE
-- Xếp hạng khách hàng theo doanh thu

SELECT
    c.customer_id,
    c.segment_id,

    COUNT(o.order_id) AS total_orders,
    SUM(o.order_units) AS total_units,

    SUM(o.order_revenue) AS total_revenue,
    SUM(o.order_profit) AS total_profit,

    RANK() OVER (
        ORDER BY SUM(o.order_revenue) DESC
    ) AS revenue_rank

FROM DIM_CUSTOMERS_PRIVATE c

JOIN FACT_ORDERS o
    ON c.customer_id = o.customer_id

GROUP BY
    c.customer_id,
    c.segment_id

ORDER BY total_revenue DESC

LIMIT 20;


-- 6. CUSTOMER REVENUE CONTRIBUTION
-- Tỷ trọng và tỷ trọng lũy kế doanh thu khách hàng

WITH customer_revenue AS (
    SELECT
        customer_id,
        SUM(order_revenue) AS total_revenue

    FROM FACT_ORDERS
    GROUP BY customer_id
),

customer_contribution AS (
    SELECT
        customer_id,
        total_revenue,

        total_revenue * 100.0
            / SUM(total_revenue) OVER ()
            AS revenue_share,

        SUM(total_revenue) OVER (
            ORDER BY total_revenue DESC
            ROWS BETWEEN UNBOUNDED PRECEDING
            AND CURRENT ROW
        ) * 100.0
            / SUM(total_revenue) OVER ()
            AS cumulative_revenue_share

    FROM customer_revenue
)

SELECT *
FROM customer_contribution
ORDER BY total_revenue DESC;
