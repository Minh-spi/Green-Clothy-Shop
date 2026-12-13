
-- ============================================
-- GREEN SHOP: BUILD STAR SCHEMA
-- Source: Silver Layer
-- Engine: DuckDB
-- ============================================


-- 1. DIM_SEGMENTS
CREATE OR REPLACE TABLE DIM_SEGMENTS AS
SELECT DISTINCT
    CAST("Mã Pkkh" AS VARCHAR) AS segment_id,
    "Mô tả Phân Khúc Khách hàng" AS segment_description
FROM read_parquet('03.silver/silver_data.parquet');


-- 2. DIM_CATEGORIES
CREATE OR REPLACE TABLE DIM_CATEGORIES AS
SELECT DISTINCT
    CAST("Mã nhóm hàng" AS VARCHAR) AS category_id,
    "Tên nhóm hàng" AS category_name
FROM read_parquet('03.silver/silver_data.parquet');


-- 3. DIM_CUSTOMERS_PRIVATE
-- Không lưu tên khách hàng nhằm bảo vệ thông tin cá nhân.
CREATE OR REPLACE TABLE DIM_CUSTOMERS_PRIVATE AS
SELECT DISTINCT
    CAST("Mã khách hàng" AS VARCHAR) AS customer_id,
    CAST("Mã Pkkh" AS VARCHAR) AS segment_id
FROM read_parquet('03.silver/silver_data.parquet');


-- 4. DIM_PRODUCTS
CREATE OR REPLACE TABLE DIM_PRODUCTS AS
SELECT DISTINCT
    CAST("Mã mặt hàng" AS VARCHAR) AS product_id,
    "Tên mặt hàng" AS product_name,
    CAST("Mã nhóm hàng" AS VARCHAR) AS category_id
FROM read_parquet('03.silver/silver_data.parquet');


-- 5. FACT_ORDER_ITEMS
-- Grain: một dòng cho một cặp đơn hàng - sản phẩm.
-- Revenue và profit lấy trực tiếp từ dữ liệu nguồn.
CREATE OR REPLACE TABLE FACT_ORDER_ITEMS AS
SELECT
    CAST("Mã đơn hàng" AS VARCHAR) AS order_id,
    CAST("Mã mặt hàng" AS VARCHAR) AS product_id,

    CAST("SL" AS BIGINT) AS quantity,

    CAST("Đơn Giá" AS DECIMAL(18, 2)) AS unit_price,
    CAST("Giá nhập" AS DECIMAL(18, 2)) AS unit_cost,

    CAST("Thành tiền" AS DECIMAL(18, 2)) AS line_revenue,
    CAST("Tổng lợi nhuận" AS DECIMAL(18, 2)) AS line_profit

FROM read_parquet('03.silver/silver_data.parquet');


-- 6. FACT_ORDERS
-- Grain: một dòng cho một đơn hàng.
-- Aggregate từ các chỉ tiêu cùng nguồn với FACT_ORDER_ITEMS.
CREATE OR REPLACE TABLE FACT_ORDERS AS
WITH order_header AS (
    SELECT
        CAST("Mã đơn hàng" AS VARCHAR) AS order_id,
        CAST(MIN("Mã khách hàng") AS VARCHAR) AS customer_id,
        CAST(MIN("Thời gian tạo đơn") AS TIMESTAMP) AS order_datetime

    FROM read_parquet('03.silver/silver_data.parquet')
    GROUP BY "Mã đơn hàng"
),

order_metrics AS (
    SELECT
        order_id,

        CAST(SUM(line_revenue) AS DECIMAL(18, 2))
            AS order_revenue,

        CAST(SUM(line_profit) AS DECIMAL(18, 2))
            AS order_profit,

        CAST(SUM(quantity) AS BIGINT)
            AS order_units,

        CAST(COUNT(DISTINCT product_id) AS BIGINT)
            AS distinct_products

    FROM FACT_ORDER_ITEMS
    GROUP BY order_id
)

SELECT
    h.order_id,
    h.customer_id,
    h.order_datetime,
    m.order_revenue,
    m.order_profit,
    m.order_units,
    m.distinct_products

FROM order_header h
JOIN order_metrics m
    ON h.order_id = m.order_id;
