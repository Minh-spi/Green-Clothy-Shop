
# Green Shop – Tài liệu mô hình dữ liệu Gold Layer

## 1. Tổng quan

Gold Layer được thiết kế theo mô hình Star Schema, phục vụ phân tích hiệu quả kinh doanh, khách hàng, sản phẩm và xu hướng doanh thu.

Mô hình gồm:
- 4 Dimension Tables.
- 2 Fact Tables.
- DuckDB là hệ quản trị cơ sở dữ liệu phân tích.

**Nguồn dữ liệu:** `03.silver/silver_data.parquet`

## 2. Sơ đồ quan hệ thực thể (ERD)

```mermaid
erDiagram
    DIM_SEGMENTS ||--o{ DIM_CUSTOMERS_PRIVATE : "phân loại"
    DIM_CUSTOMERS_PRIVATE ||--o{ FACT_ORDERS : "phát sinh"
    FACT_ORDERS ||--|{ FACT_ORDER_ITEMS : "bao gồm"
    DIM_PRODUCTS ||--o{ FACT_ORDER_ITEMS : "được bán"
    DIM_CATEGORIES ||--o{ DIM_PRODUCTS : "phân nhóm"

    DIM_SEGMENTS {
        VARCHAR segment_id PK
        VARCHAR segment_description
    }

    DIM_CUSTOMERS_PRIVATE {
        VARCHAR customer_id PK
        VARCHAR segment_id FK
    }

    DIM_CATEGORIES {
        VARCHAR category_id PK
        VARCHAR category_name
    }

    DIM_PRODUCTS {
        VARCHAR product_id PK
        VARCHAR product_name
        VARCHAR category_id FK
    }

    FACT_ORDERS {
        VARCHAR order_id PK
        VARCHAR customer_id FK
        TIMESTAMP order_datetime
        DECIMAL order_revenue
        DECIMAL order_profit
        BIGINT order_units
        BIGINT distinct_products
    }

    FACT_ORDER_ITEMS {
        VARCHAR order_id PK
        VARCHAR product_id PK
        BIGINT quantity
        DECIMAL unit_price
        DECIMAL unit_cost
        DECIMAL line_revenue
        DECIMAL line_profit
    }
```

## 3. Chi tiết các bảng dữ liệu

### 3.1. Dimension Tables

#### DIM_SEGMENTS

| Cột | Kiểu dữ liệu | Mô tả |
|---|---|---|
| `segment_id` | VARCHAR | Khóa chính, mã phân khúc |
| `segment_description` | VARCHAR | Mô tả phân khúc khách hàng |

#### DIM_CUSTOMERS_PRIVATE

Không lưu tên khách hàng nhằm bảo vệ thông tin cá nhân.

| Cột | Kiểu dữ liệu | Mô tả |
|---|---|---|
| `customer_id` | VARCHAR | Khóa chính, mã khách hàng |
| `segment_id` | VARCHAR | Khóa ngoại tham chiếu `DIM_SEGMENTS` |

#### DIM_CATEGORIES

| Cột | Kiểu dữ liệu | Mô tả |
|---|---|---|
| `category_id` | VARCHAR | Khóa chính, mã nhóm hàng |
| `category_name` | VARCHAR | Tên nhóm hàng |

#### DIM_PRODUCTS

| Cột | Kiểu dữ liệu | Mô tả |
|---|---|---|
| `product_id` | VARCHAR | Khóa chính, mã sản phẩm |
| `product_name` | VARCHAR | Tên sản phẩm |
| `category_id` | VARCHAR | Khóa ngoại tham chiếu `DIM_CATEGORIES` |

### 3.2. Fact Tables

#### FACT_ORDERS

**Grain:** Một dòng đại diện cho một đơn hàng.

| Cột | Kiểu dữ liệu | Mô tả |
|---|---|---|
| `order_id` | VARCHAR | Khóa chính |
| `customer_id` | VARCHAR | Khóa ngoại tham chiếu `DIM_CUSTOMERS_PRIVATE` |
| `order_datetime` | TIMESTAMP | Thời gian tạo đơn |
| `order_revenue` | DECIMAL(18,2) | Tổng doanh thu đơn hàng |
| `order_profit` | DECIMAL(18,2) | Tổng lợi nhuận đơn hàng |
| `order_units` | BIGINT | Tổng số lượng sản phẩm |
| `distinct_products` | BIGINT | Số sản phẩm khác nhau trong đơn |

#### FACT_ORDER_ITEMS

**Grain:** Một dòng đại diện cho một cặp đơn hàng – sản phẩm.

| Cột | Kiểu dữ liệu | Mô tả |
|---|---|---|
| `order_id` | VARCHAR | Thành phần khóa chính ghép |
| `product_id` | VARCHAR | Thành phần khóa chính ghép |
| `quantity` | BIGINT | Số lượng sản phẩm |
| `unit_price` | DECIMAL(18,2) | Đơn giá bán |
| `unit_cost` | DECIMAL(18,2) | Giá nhập đơn vị |
| `line_revenue` | DECIMAL(18,2) | Doanh thu dòng hàng lấy từ nguồn |
| `line_profit` | DECIMAL(18,2) | Lợi nhuận dòng hàng lấy từ nguồn |

**Composite Primary Key:** (`order_id`, `product_id`).

## 4. Quan hệ giữa các bảng

| Bảng cha | Bảng con | Quan hệ |
|---|---|---|
| `DIM_SEGMENTS` | `DIM_CUSTOMERS_PRIVATE` | 1:N |
| `DIM_CUSTOMERS_PRIVATE` | `FACT_ORDERS` | 1:N |
| `FACT_ORDERS` | `FACT_ORDER_ITEMS` | 1:N |
| `DIM_PRODUCTS` | `FACT_ORDER_ITEMS` | 1:N |
| `DIM_CATEGORIES` | `DIM_PRODUCTS` | 1:N |

## 5. Quy ước tính toán chỉ tiêu

### Cấp đơn hàng

Nguồn: `FACT_ORDERS`.

| Chỉ tiêu | Công thức |
|---|---|
| Tổng doanh thu | `SUM(order_revenue)` |
| Tổng lợi nhuận | `SUM(order_profit)` |
| Tổng đơn hàng | `COUNT(order_id)` |
| Tổng số lượng bán | `SUM(order_units)` |
| Giá trị đơn hàng trung bình | `AVG(order_revenue)` |
| Biên lợi nhuận | `SUM(order_profit) / SUM(order_revenue)` |

### Cấp sản phẩm

Nguồn: `FACT_ORDER_ITEMS`.

| Chỉ tiêu | Công thức |
|---|---|
| Doanh thu | `SUM(line_revenue)` |
| Lợi nhuận | `SUM(line_profit)` |
| Tổng giá vốn ước tính | `SUM(quantity * unit_cost)` |
| Biên lợi nhuận | `SUM(line_profit) / SUM(line_revenue)` |

**Lưu ý thiết kế:**

- `line_revenue` và `line_profit` được lấy trực tiếp từ dữ liệu nguồn, không tính lại bằng số lượng nhân đơn giá.
- `FACT_ORDERS` được tổng hợp từ cùng hai chỉ tiêu này để bảo đảm khả năng đối soát giữa hai Fact Tables.
- `SUM(quantity * unit_cost)` là giá vốn ước tính theo đơn giá nhập, không thay thế chỉ tiêu lợi nhuận nguồn.
- `average_row_margin` là trung bình không trọng số của biên lợi nhuận từng dòng, không đồng nghĩa với biên lợi nhuận tổng thể.

## 6. Kiểm soát chất lượng dữ liệu

Các kiểm tra được thực hiện trong `02_data_validation.sql` và `run_sql.py`:

- NULL và trùng khóa chính.
- Trùng khóa ghép đơn hàng – sản phẩm.
- Tính toàn vẹn khóa ngoại.
- Tính nhất quán khách hàng và thời gian trong từng đơn hàng.
- NULL ở các chỉ tiêu quan trọng.
- Đối soát số dòng và số đơn giữa Silver và Gold.
- Đối soát doanh thu, lợi nhuận và số lượng giữa nguồn, `FACT_ORDER_ITEMS` và `FACT_ORDERS`.
- Kiểm tra kiểu dữ liệu theo quy ước mô hình.

Kết quả được phân loại `PASS` hoặc `FAIL`. Pipeline chỉ được xem là hoàn tất khi tất cả kiểm tra bắt buộc đều đạt.

## 7. Các quyết định thiết kế

- Loại bỏ tên khách hàng khỏi mô hình dữ liệu.
- Lưu mã định danh ở kiểu `VARCHAR`.
- Sử dụng `DECIMAL(18,2)` cho các chỉ tiêu tiền tệ.
- Sử dụng `BIGINT` cho các chỉ tiêu số lượng.
- Tách Fact Tables theo hai grain: đơn hàng và dòng sản phẩm.
- Sử dụng khóa ghép (`order_id`, `product_id`) cho `FACT_ORDER_ITEMS`.
- Chưa bổ sung Dimension ngày; sử dụng trực tiếp `order_datetime`.

## 8. Thông tin database

| Thành phần | Giá trị |
|---|---|
| Database Engine | DuckDB |
| Database File | `green_shop.duckdb` |
| Build Script | `01_build_star_schema.sql` |
| Validation Script | `02_data_validation.sql` |
| Source Dataset | `silver_data.parquet` |
