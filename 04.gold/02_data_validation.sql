
-- ============================================
-- GREEN SHOP: GOLD DATA VALIDATION
-- Engine: DuckDB
-- Source: Silver Layer + Gold Tables
-- ============================================


-- 1. TABLE ROW COUNTS
-- Kiểm tra số lượng bản ghi của các bảng

SELECT 'DIM_SEGMENTS' AS table_name, COUNT(*) AS total_rows
FROM DIM_SEGMENTS

UNION ALL

SELECT 'DIM_CATEGORIES', COUNT(*)
FROM DIM_CATEGORIES

UNION ALL

SELECT 'DIM_CUSTOMERS_PRIVATE', COUNT(*)
FROM DIM_CUSTOMERS_PRIVATE

UNION ALL

SELECT 'DIM_PRODUCTS', COUNT(*)
FROM DIM_PRODUCTS

UNION ALL

SELECT 'FACT_ORDERS', COUNT(*)
FROM FACT_ORDERS

UNION ALL

SELECT 'FACT_ORDER_ITEMS', COUNT(*)
FROM FACT_ORDER_ITEMS;


-- 2. PRIMARY KEY VALIDATION
-- Kiểm tra khóa chính bị NULL hoặc trùng

SELECT
    'DIM_SEGMENTS' AS table_name,
    COUNT(*) FILTER (WHERE segment_id IS NULL) AS null_keys,
    COUNT(*) - COUNT(DISTINCT segment_id) AS duplicate_keys
FROM DIM_SEGMENTS

UNION ALL

SELECT
    'DIM_CATEGORIES',
    COUNT(*) FILTER (WHERE category_id IS NULL),
    COUNT(*) - COUNT(DISTINCT category_id)
FROM DIM_CATEGORIES

UNION ALL

SELECT
    'DIM_CUSTOMERS_PRIVATE',
    COUNT(*) FILTER (WHERE customer_id IS NULL),
    COUNT(*) - COUNT(DISTINCT customer_id)
FROM DIM_CUSTOMERS_PRIVATE

UNION ALL

SELECT
    'DIM_PRODUCTS',
    COUNT(*) FILTER (WHERE product_id IS NULL),
    COUNT(*) - COUNT(DISTINCT product_id)
FROM DIM_PRODUCTS

UNION ALL

SELECT
    'FACT_ORDERS',
    COUNT(*) FILTER (WHERE order_id IS NULL),
    COUNT(*) - COUNT(DISTINCT order_id)
FROM FACT_ORDERS;


-- 3. FOREIGN KEY VALIDATION
-- Kiểm tra các khóa ngoại không tìm thấy bản ghi tương ứng

SELECT
    'CUSTOMER -> SEGMENT' AS relationship,
    COUNT(*) AS orphan_rows
FROM DIM_CUSTOMERS_PRIVATE c
LEFT JOIN DIM_SEGMENTS s
    ON c.segment_id = s.segment_id
WHERE s.segment_id IS NULL

UNION ALL

SELECT
    'PRODUCT -> CATEGORY',
    COUNT(*)
FROM DIM_PRODUCTS p
LEFT JOIN DIM_CATEGORIES c
    ON p.category_id = c.category_id
WHERE c.category_id IS NULL

UNION ALL

SELECT
    'ORDER -> CUSTOMER',
    COUNT(*)
FROM FACT_ORDERS o
LEFT JOIN DIM_CUSTOMERS_PRIVATE c
    ON o.customer_id = c.customer_id
WHERE c.customer_id IS NULL

UNION ALL

SELECT
    'ORDER ITEM -> ORDER',
    COUNT(*)
FROM FACT_ORDER_ITEMS i
LEFT JOIN FACT_ORDERS o
    ON i.order_id = o.order_id
WHERE o.order_id IS NULL

UNION ALL

SELECT
    'ORDER ITEM -> PRODUCT',
    COUNT(*)
FROM FACT_ORDER_ITEMS i
LEFT JOIN DIM_PRODUCTS p
    ON i.product_id = p.product_id
WHERE p.product_id IS NULL;


-- 4. FACT_ORDER_ITEMS GRAIN VALIDATION
-- Một dòng tương ứng một sản phẩm trong một đơn hàng

SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT (order_id, product_id)) AS unique_order_product_pairs,
    COUNT(*) - COUNT(DISTINCT (order_id, product_id))
        AS duplicate_pairs
FROM FACT_ORDER_ITEMS;


-- 5. FACT_ORDERS GRAIN VALIDATION
-- Kiểm tra mỗi đơn hàng chỉ thuộc một khách hàng
-- và có một thời điểm tạo đơn

SELECT
    COUNT(*) AS total_orders,
    COUNT(*) FILTER (
        WHERE customer_count > 1
    ) AS orders_with_multiple_customers,
    COUNT(*) FILTER (
        WHERE datetime_count > 1
    ) AS orders_with_multiple_datetimes
FROM (
    SELECT
        "Mã đơn hàng",
        COUNT(DISTINCT "Mã khách hàng") AS customer_count,
        COUNT(DISTINCT "Thời gian tạo đơn") AS datetime_count
    FROM read_parquet('03.silver/silver_data.parquet')
    GROUP BY "Mã đơn hàng"
);


-- 6. SOURCE VS GOLD RECONCILIATION
-- Đối soát tổng số dòng, số đơn, doanh thu và lợi nhuận

WITH source_metrics AS (
    SELECT
        COUNT(*) AS source_rows,
        COUNT(DISTINCT "Mã đơn hàng") AS source_orders,
        SUM("Thành tiền") AS source_revenue,
        SUM("Tổng lợi nhuận") AS source_profit,
        SUM("SL") AS source_units
    FROM read_parquet('03.silver/silver_data.parquet')
),

gold_metrics AS (
    SELECT
        (SELECT COUNT(*) FROM FACT_ORDER_ITEMS) AS gold_rows,
        (SELECT COUNT(*) FROM FACT_ORDERS) AS gold_orders,
        (SELECT SUM(order_revenue) FROM FACT_ORDERS) AS gold_revenue,
        (SELECT SUM(order_profit) FROM FACT_ORDERS) AS gold_profit,
        (SELECT SUM(order_units) FROM FACT_ORDERS) AS gold_units
)

SELECT
    s.source_rows,
    g.gold_rows,
    s.source_orders,
    g.gold_orders,
    s.source_revenue,
    g.gold_revenue,
    s.source_profit,
    g.gold_profit,
    s.source_units,
    g.gold_units
FROM source_metrics s
CROSS JOIN gold_metrics g;


-- 7. NULL VALIDATION IN FACT TABLES

SELECT
    'FACT_ORDERS' AS table_name,
    COUNT(*) FILTER (WHERE order_id IS NULL) AS null_order_id,
    COUNT(*) FILTER (WHERE customer_id IS NULL) AS null_customer_id,
    COUNT(*) FILTER (WHERE order_datetime IS NULL) AS null_datetime
FROM FACT_ORDERS

UNION ALL

SELECT
    'FACT_ORDER_ITEMS',
    COUNT(*) FILTER (WHERE order_id IS NULL),
    COUNT(*) FILTER (WHERE product_id IS NULL),
    COUNT(*) FILTER (WHERE quantity IS NULL)
FROM FACT_ORDER_ITEMS;
