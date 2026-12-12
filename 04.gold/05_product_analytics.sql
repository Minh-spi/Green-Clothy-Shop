
-- ============================================
-- GREEN SHOP: PRODUCT ANALYTICS
-- Source: DIM_PRODUCTS, DIM_CATEGORIES,
--         FACT_ORDER_ITEMS, FACT_ORDERS
-- ============================================


-- 1. OVERALL PRODUCT PERFORMANCE

SELECT
    COUNT(DISTINCT product_id) AS total_products,
    COUNT(DISTINCT order_id) AS total_orders,
    SUM(quantity) AS total_units_sold,
    SUM(quantity * unit_price) AS total_revenue,
    SUM(quantity * unit_cost) AS total_cost,

    SUM(quantity * (unit_price - unit_cost))
        AS estimated_profit,

    SUM(quantity * (unit_price - unit_cost))
        / NULLIF(SUM(quantity * unit_price), 0)
        AS estimated_profit_margin

FROM FACT_ORDER_ITEMS;


-- 2. CATEGORY PERFORMANCE

SELECT
    c.category_id,
    c.category_name,

    COUNT(DISTINCT p.product_id) AS total_products,
    COUNT(DISTINCT i.order_id) AS total_orders,
    SUM(i.quantity) AS total_units_sold,

    SUM(i.quantity * i.unit_price) AS total_revenue,

    SUM(i.quantity * (i.unit_price - i.unit_cost))
        AS estimated_profit

FROM DIM_CATEGORIES c

JOIN DIM_PRODUCTS p
    ON c.category_id = p.category_id

JOIN FACT_ORDER_ITEMS i
    ON p.product_id = i.product_id

GROUP BY
    c.category_id,
    c.category_name

ORDER BY total_revenue DESC;


-- 3. PRODUCT PERFORMANCE

SELECT
    p.product_id,
    p.product_name,
    c.category_name,

    COUNT(DISTINCT i.order_id) AS total_orders,
    SUM(i.quantity) AS total_units_sold,

    SUM(i.quantity * i.unit_price) AS total_revenue,

    SUM(i.quantity * (i.unit_price - i.unit_cost))
        AS estimated_profit,

    AVG(i.unit_price) AS average_unit_price,
    AVG(i.unit_cost) AS average_unit_cost

FROM DIM_PRODUCTS p

JOIN DIM_CATEGORIES c
    ON p.category_id = c.category_id

JOIN FACT_ORDER_ITEMS i
    ON p.product_id = i.product_id

GROUP BY
    p.product_id,
    p.product_name,
    c.category_name

ORDER BY total_revenue DESC;


-- 4. TOP 10 PRODUCTS BY REVENUE

SELECT
    p.product_id,
    p.product_name,
    c.category_name,

    SUM(i.quantity) AS total_units_sold,
    SUM(i.quantity * i.unit_price) AS total_revenue,

    RANK() OVER (
        ORDER BY SUM(i.quantity * i.unit_price) DESC
    ) AS revenue_rank

FROM FACT_ORDER_ITEMS i

JOIN DIM_PRODUCTS p
    ON i.product_id = p.product_id

JOIN DIM_CATEGORIES c
    ON p.category_id = c.category_id

GROUP BY
    p.product_id,
    p.product_name,
    c.category_name

ORDER BY total_revenue DESC

LIMIT 10;


-- 5. PRODUCT REVENUE CONTRIBUTION

WITH product_revenue AS (
    SELECT
        product_id,
        SUM(quantity * unit_price) AS total_revenue

    FROM FACT_ORDER_ITEMS
    GROUP BY product_id
)

SELECT
    p.product_id,
    p.product_name,
    c.category_name,
    pr.total_revenue,

    pr.total_revenue * 100.0
        / SUM(pr.total_revenue) OVER ()
        AS revenue_share,

    SUM(pr.total_revenue) OVER (
        ORDER BY pr.total_revenue DESC
        ROWS BETWEEN UNBOUNDED PRECEDING
        AND CURRENT ROW
    ) * 100.0
        / SUM(pr.total_revenue) OVER ()
        AS cumulative_revenue_share

FROM product_revenue pr

JOIN DIM_PRODUCTS p
    ON pr.product_id = p.product_id

JOIN DIM_CATEGORIES c
    ON p.category_id = c.category_id

ORDER BY pr.total_revenue DESC;


-- 6. PRODUCT PRICING AND PROFITABILITY

SELECT
    p.product_id,
    p.product_name,
    c.category_name,

    AVG(i.unit_price) AS average_selling_price,
    AVG(i.unit_cost) AS average_unit_cost,

    AVG(i.unit_price - i.unit_cost)
        AS average_unit_profit,

    AVG(
        (i.unit_price - i.unit_cost)
        / NULLIF(i.unit_price, 0)
    ) AS average_profit_margin,

    SUM(i.quantity) AS total_units_sold

FROM FACT_ORDER_ITEMS i

JOIN DIM_PRODUCTS p
    ON i.product_id = p.product_id

JOIN DIM_CATEGORIES c
    ON p.category_id = c.category_id

GROUP BY
    p.product_id,
    p.product_name,
    c.category_name

ORDER BY average_profit_margin DESC;
