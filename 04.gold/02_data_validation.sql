
-- ============================================================
-- GREEN SHOP: DATA QUALITY GATE
-- Source: Silver Layer
-- Target: Gold Star Schema
-- Engine: DuckDB
--
-- Output:
--   check_name | actual_value | status
--
-- PASS: Check passed
-- FAIL: Check failed
-- ============================================================

WITH
-- ------------------------------------------------------------
-- 1. SOURCE METRICS
-- ------------------------------------------------------------
source_metrics AS (
    SELECT
        COUNT(*) AS row_count,
        COUNT(DISTINCT "Mã đơn hàng") AS order_count,
        SUM("Thành tiền") AS revenue,
        SUM("Tổng lợi nhuận") AS profit,
        SUM("SL") AS units,

        COUNT(*) FILTER (
            WHERE "Mã đơn hàng" IS NULL
               OR "Mã mặt hàng" IS NULL
        ) AS null_grain_keys,

        COUNT(*) FILTER (
            WHERE "Thành tiền" IS NULL
               OR "Tổng lợi nhuận" IS NULL
               OR "SL" IS NULL
        ) AS null_measures

    FROM read_parquet('03.silver/silver_data.parquet')
),

-- ------------------------------------------------------------
-- 2. SOURCE GRAIN & ORDER METADATA
-- ------------------------------------------------------------
source_duplicate_items AS (
    SELECT COUNT(*) AS duplicate_groups
    FROM (
        SELECT
            "Mã đơn hàng",
            "Mã mặt hàng"
        FROM read_parquet('03.silver/silver_data.parquet')
        GROUP BY
            "Mã đơn hàng",
            "Mã mặt hàng"
        HAVING COUNT(*) > 1
    ) t
),

source_order_metadata AS (
    SELECT
        COUNT(*) FILTER (
            WHERE customer_count > 1
        ) AS multiple_customers,

        COUNT(*) FILTER (
            WHERE datetime_count > 1
        ) AS multiple_datetimes

    FROM (
        SELECT
            "Mã đơn hàng",
            COUNT(DISTINCT "Mã khách hàng") AS customer_count,
            COUNT(DISTINCT "Thời gian tạo đơn") AS datetime_count
        FROM read_parquet('03.silver/silver_data.parquet')
        GROUP BY "Mã đơn hàng"
    ) t
),

-- ------------------------------------------------------------
-- 3. GOLD METRICS
-- ------------------------------------------------------------
item_metrics AS (
    SELECT
        COUNT(*) AS row_count,
        SUM(line_revenue) AS revenue,
        SUM(line_profit) AS profit,
        SUM(quantity) AS units
    FROM FACT_ORDER_ITEMS
),

order_metrics AS (
    SELECT
        COUNT(*) AS order_count,
        SUM(order_revenue) AS revenue,
        SUM(order_profit) AS profit,
        SUM(order_units) AS units
    FROM FACT_ORDERS
),

-- ------------------------------------------------------------
-- 4. PRIMARY KEY DUPLICATES
-- ------------------------------------------------------------
dimension_pk_duplicates AS (
    SELECT
        (SELECT COUNT(*) FROM (
            SELECT segment_id
            FROM DIM_SEGMENTS
            GROUP BY segment_id
            HAVING COUNT(*) > 1
        ) t) AS segments,

        (SELECT COUNT(*) FROM (
            SELECT category_id
            FROM DIM_CATEGORIES
            GROUP BY category_id
            HAVING COUNT(*) > 1
        ) t) AS categories,

        (SELECT COUNT(*) FROM (
            SELECT customer_id
            FROM DIM_CUSTOMERS_PRIVATE
            GROUP BY customer_id
            HAVING COUNT(*) > 1
        ) t) AS customers,

        (SELECT COUNT(*) FROM (
            SELECT product_id
            FROM DIM_PRODUCTS
            GROUP BY product_id
            HAVING COUNT(*) > 1
        ) t) AS products
),

-- ------------------------------------------------------------
-- 5. PRIMARY KEY NULL COUNTS
-- ------------------------------------------------------------
dimension_pk_nulls AS (
    SELECT
        (SELECT COUNT(*) FROM DIM_SEGMENTS
         WHERE segment_id IS NULL) AS segments,

        (SELECT COUNT(*) FROM DIM_CATEGORIES
         WHERE category_id IS NULL) AS categories,

        (SELECT COUNT(*) FROM DIM_CUSTOMERS_PRIVATE
         WHERE customer_id IS NULL) AS customers,

        (SELECT COUNT(*) FROM DIM_PRODUCTS
         WHERE product_id IS NULL) AS products
),

fact_pk_checks AS (
    SELECT
        (SELECT COUNT(*) FROM FACT_ORDERS
         WHERE order_id IS NULL) AS order_nulls,

        (SELECT COUNT(*) FROM (
            SELECT order_id
            FROM FACT_ORDERS
            GROUP BY order_id
            HAVING COUNT(*) > 1
        ) t) AS order_duplicates
),

-- ------------------------------------------------------------
-- 6. FACT ORDER ITEMS COMPOSITE KEY CHECKS
-- ------------------------------------------------------------
item_key_checks AS (
    SELECT
        COUNT(*) FILTER (
            WHERE order_id IS NULL OR product_id IS NULL
        ) AS null_keys,

        (
            SELECT COUNT(*)
            FROM (
                SELECT order_id, product_id
                FROM FACT_ORDER_ITEMS
                GROUP BY order_id, product_id
                HAVING COUNT(*) > 1
            ) t
        ) AS duplicate_keys

    FROM FACT_ORDER_ITEMS
),

-- ------------------------------------------------------------
-- 7. FOREIGN KEY CHECKS
-- ------------------------------------------------------------
foreign_key_checks AS (
    SELECT
        (
            SELECT COUNT(*)
            FROM DIM_CUSTOMERS_PRIVATE c
            LEFT JOIN DIM_SEGMENTS s
                ON c.segment_id = s.segment_id
            WHERE c.segment_id IS NOT NULL
              AND s.segment_id IS NULL
        ) AS customer_segment_orphans,

        (
            SELECT COUNT(*)
            FROM DIM_PRODUCTS p
            LEFT JOIN DIM_CATEGORIES c
                ON p.category_id = c.category_id
            WHERE p.category_id IS NOT NULL
              AND c.category_id IS NULL
        ) AS product_category_orphans,

        (
            SELECT COUNT(*)
            FROM FACT_ORDERS f
            LEFT JOIN DIM_CUSTOMERS_PRIVATE c
                ON f.customer_id = c.customer_id
            WHERE f.customer_id IS NOT NULL
              AND c.customer_id IS NULL
        ) AS order_customer_orphans,

        (
            SELECT COUNT(*)
            FROM FACT_ORDER_ITEMS f
            LEFT JOIN DIM_PRODUCTS p
                ON f.product_id = p.product_id
            WHERE f.product_id IS NOT NULL
              AND p.product_id IS NULL
        ) AS item_product_orphans,

        (
            SELECT COUNT(*)
            FROM FACT_ORDER_ITEMS f
            LEFT JOIN FACT_ORDERS o
                ON f.order_id = o.order_id
            WHERE f.order_id IS NOT NULL
              AND o.order_id IS NULL
        ) AS item_order_orphans

),

-- ------------------------------------------------------------
-- 8. FACT NULL MEASURES
-- ------------------------------------------------------------
fact_null_checks AS (
    SELECT
        (
            SELECT COUNT(*)
            FROM FACT_ORDER_ITEMS
            WHERE quantity IS NULL
               OR unit_price IS NULL
               OR unit_cost IS NULL
               OR line_revenue IS NULL
               OR line_profit IS NULL
        ) AS item_null_measures,

        (
            SELECT COUNT(*)
            FROM FACT_ORDERS
            WHERE customer_id IS NULL
               OR order_datetime IS NULL
               OR order_revenue IS NULL
               OR order_profit IS NULL
               OR order_units IS NULL
               OR distinct_products IS NULL
        ) AS order_null_measures
),

-- ------------------------------------------------------------
-- 9. ORDER HEADER CONSISTENCY IN GOLD
-- ------------------------------------------------------------
gold_order_metadata AS (
    SELECT
        COUNT(*) AS invalid_orders
    FROM (
        SELECT order_id
        FROM FACT_ORDER_ITEMS
        GROUP BY order_id
        HAVING COUNT(DISTINCT order_id) > 1
    ) t
),

-- ------------------------------------------------------------
-- 10. QUALITY CHECK RESULTS
-- ------------------------------------------------------------
checks AS (

    -- Source availability
    SELECT
        'SOURCE_NOT_EMPTY' AS check_name,
        CAST(row_count AS VARCHAR) || ' rows' AS actual_value,
        row_count > 0 AS passed
    FROM source_metrics

    UNION ALL

    -- Source grain
    SELECT
        'SOURCE_GRAIN_KEYS_NOT_NULL',
        CAST(null_grain_keys AS VARCHAR),
        null_grain_keys = 0
    FROM source_metrics

    UNION ALL

    SELECT
        'SOURCE_ITEM_GRAIN_DUPLICATES',
        CAST(duplicate_groups AS VARCHAR),
        duplicate_groups = 0
    FROM source_duplicate_items

    UNION ALL

    -- Source order metadata
    SELECT
        'SOURCE_ORDER_CUSTOMER_CONSISTENCY',
        CAST(multiple_customers AS VARCHAR),
        multiple_customers = 0
    FROM source_order_metadata

    UNION ALL

    SELECT
        'SOURCE_ORDER_DATETIME_CONSISTENCY',
        CAST(multiple_datetimes AS VARCHAR),
        multiple_datetimes = 0
    FROM source_order_metadata

    UNION ALL

    SELECT
        'SOURCE_MEASURES_NOT_NULL',
        CAST(null_measures AS VARCHAR),
        null_measures = 0
    FROM source_metrics

    UNION ALL

    -- Dimension primary keys
    SELECT
        'DIM_SEGMENTS_PK_NULL',
        CAST(segments AS VARCHAR),
        segments = 0
    FROM dimension_pk_nulls

    UNION ALL

    SELECT
        'DIM_CATEGORIES_PK_NULL',
        CAST(categories AS VARCHAR),
        categories = 0
    FROM dimension_pk_nulls

    UNION ALL

    SELECT
        'DIM_CUSTOMERS_PK_NULL',
        CAST(customers AS VARCHAR),
        customers = 0
    FROM dimension_pk_nulls

    UNION ALL

    SELECT
        'DIM_PRODUCTS_PK_NULL',
        CAST(products AS VARCHAR),
        products = 0
    FROM dimension_pk_nulls

    UNION ALL

    SELECT
        'DIM_SEGMENTS_PK_DUPLICATES',
        CAST(segments AS VARCHAR),
        segments = 0
    FROM dimension_pk_duplicates

    UNION ALL

    SELECT
        'DIM_CATEGORIES_PK_DUPLICATES',
        CAST(categories AS VARCHAR),
        categories = 0
    FROM dimension_pk_duplicates

    UNION ALL

    SELECT
        'DIM_CUSTOMERS_PK_DUPLICATES',
        CAST(customers AS VARCHAR),
        customers = 0
    FROM dimension_pk_duplicates

    UNION ALL

    SELECT
        'DIM_PRODUCTS_PK_DUPLICATES',
        CAST(products AS VARCHAR),
        products = 0
    FROM dimension_pk_duplicates

    UNION ALL

    -- Fact primary keys
    SELECT
        'FACT_ORDERS_PK_NULL',
        CAST(order_nulls AS VARCHAR),
        order_nulls = 0
    FROM fact_pk_checks

    UNION ALL

    SELECT
        'FACT_ORDERS_PK_DUPLICATES',
        CAST(order_duplicates AS VARCHAR),
        order_duplicates = 0
    FROM fact_pk_checks

    UNION ALL

    SELECT
        'FACT_ORDER_ITEMS_COMPOSITE_KEY_NULL',
        CAST(null_keys AS VARCHAR),
        null_keys = 0
    FROM item_key_checks

    UNION ALL

    SELECT
        'FACT_ORDER_ITEMS_COMPOSITE_KEY_DUPLICATES',
        CAST(duplicate_keys AS VARCHAR),
        duplicate_keys = 0
    FROM item_key_checks

    UNION ALL

    -- Foreign keys
    SELECT
        'FK_CUSTOMER_SEGMENT_ORPHANS',
        CAST(customer_segment_orphans AS VARCHAR),
        customer_segment_orphans = 0
    FROM foreign_key_checks

    UNION ALL

    SELECT
        'FK_PRODUCT_CATEGORY_ORPHANS',
        CAST(product_category_orphans AS VARCHAR),
        product_category_orphans = 0
    FROM foreign_key_checks

    UNION ALL

    SELECT
        'FK_ORDER_CUSTOMER_ORPHANS',
        CAST(order_customer_orphans AS VARCHAR),
        order_customer_orphans = 0
    FROM foreign_key_checks

    UNION ALL

    SELECT
        'FK_ITEM_PRODUCT_ORPHANS',
        CAST(item_product_orphans AS VARCHAR),
        item_product_orphans = 0
    FROM foreign_key_checks

    UNION ALL

    SELECT
        'FK_ITEM_ORDER_ORPHANS',
        CAST(item_order_orphans AS VARCHAR),
        item_order_orphans = 0
    FROM foreign_key_checks

    UNION ALL

    -- Fact null checks
    SELECT
        'FACT_ORDER_ITEMS_MEASURES_NOT_NULL',
        CAST(item_null_measures AS VARCHAR),
        item_null_measures = 0
    FROM fact_null_checks

    UNION ALL

    SELECT
        'FACT_ORDERS_MEASURES_NOT_NULL',
        CAST(order_null_measures AS VARCHAR),
        order_null_measures = 0
    FROM fact_null_checks

    UNION ALL

    -- Source vs Gold row count
    SELECT
        'SOURCE_VS_GOLD_ITEM_ROW_COUNT',
        'Source: ' || CAST(s.row_count AS VARCHAR)
            || ' / Gold: ' || CAST(i.row_count AS VARCHAR),
        s.row_count = i.row_count
    FROM source_metrics s
    CROSS JOIN item_metrics i

    UNION ALL

    SELECT
        'SOURCE_VS_GOLD_ORDER_COUNT',
        'Source: ' || CAST(s.order_count AS VARCHAR)
            || ' / Gold: ' || CAST(o.order_count AS VARCHAR),
        s.order_count = o.order_count
    FROM source_metrics s
    CROSS JOIN order_metrics o

    UNION ALL

    -- Source vs Gold revenue
    SELECT
        'SOURCE_VS_GOLD_ITEM_REVENUE',
        'Difference: ' ||
            CAST(ABS(COALESCE(s.revenue, 0) - COALESCE(i.revenue, 0)) AS VARCHAR),
        ABS(COALESCE(s.revenue, 0) - COALESCE(i.revenue, 0)) <= 0.01
    FROM source_metrics s
    CROSS JOIN item_metrics i

    UNION ALL

    SELECT
        'SOURCE_VS_GOLD_ORDER_REVENUE',
        'Difference: ' ||
            CAST(ABS(COALESCE(s.revenue, 0) - COALESCE(o.revenue, 0)) AS VARCHAR),
        ABS(COALESCE(s.revenue, 0) - COALESCE(o.revenue, 0)) <= 0.01
    FROM source_metrics s
    CROSS JOIN order_metrics o

    UNION ALL

    -- Source vs Gold profit
    SELECT
        'SOURCE_VS_GOLD_ITEM_PROFIT',
        'Difference: ' ||
            CAST(ABS(COALESCE(s.profit, 0) - COALESCE(i.profit, 0)) AS VARCHAR),
        ABS(COALESCE(s.profit, 0) - COALESCE(i.profit, 0)) <= 0.01
    FROM source_metrics s
    CROSS JOIN item_metrics i

    UNION ALL

    SELECT
        'SOURCE_VS_GOLD_ORDER_PROFIT',
        'Difference: ' ||
            CAST(ABS(COALESCE(s.profit, 0) - COALESCE(o.profit, 0)) AS VARCHAR),
        ABS(COALESCE(s.profit, 0) - COALESCE(o.profit, 0)) <= 0.01
    FROM source_metrics s
    CROSS JOIN order_metrics o

    UNION ALL

    -- Source vs Gold units
    SELECT
        'SOURCE_VS_GOLD_ITEM_UNITS',
        'Source: ' || CAST(s.units AS VARCHAR)
            || ' / Gold: ' || CAST(i.units AS VARCHAR),
        s.units = i.units
    FROM source_metrics s
    CROSS JOIN item_metrics i

    UNION ALL

    SELECT
        'SOURCE_VS_GOLD_ORDER_UNITS',
        'Source: ' || CAST(s.units AS VARCHAR)
            || ' / Gold: ' || CAST(o.units AS VARCHAR),
        s.units = o.units
    FROM source_metrics s
    CROSS JOIN order_metrics o

    UNION ALL

    -- Fact items vs Fact orders
    SELECT
        'FACT_ITEMS_VS_ORDERS_REVENUE',
        'Difference: ' ||
            CAST(ABS(COALESCE(i.revenue, 0) - COALESCE(o.revenue, 0)) AS VARCHAR),
        ABS(COALESCE(i.revenue, 0) - COALESCE(o.revenue, 0)) <= 0.01
    FROM item_metrics i
    CROSS JOIN order_metrics o

    UNION ALL

    SELECT
        'FACT_ITEMS_VS_ORDERS_PROFIT',
        'Difference: ' ||
            CAST(ABS(COALESCE(i.profit, 0) - COALESCE(o.profit, 0)) AS VARCHAR),
        ABS(COALESCE(i.profit, 0) - COALESCE(o.profit, 0)) <= 0.01
    FROM item_metrics i
    CROSS JOIN order_metrics o

    UNION ALL

    SELECT
        'FACT_ITEMS_VS_ORDERS_UNITS',
        'Items: ' || CAST(i.units AS VARCHAR)
            || ' / Orders: ' || CAST(o.units AS VARCHAR),
        i.units = o.units
    FROM item_metrics i
    CROSS JOIN order_metrics o
)

-- ------------------------------------------------------------
-- FINAL QUALITY GATE OUTPUT
-- ------------------------------------------------------------
SELECT
    check_name,
    actual_value,
    CASE
        WHEN passed THEN 'PASS'
        ELSE 'FAIL'
    END AS status
FROM checks
ORDER BY
    CASE WHEN passed THEN 1 ELSE 0 END,
    check_name;
