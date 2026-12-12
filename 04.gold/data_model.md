# Green Shop – Tài liệu mô hình dữ liệu Gold Layer

## 1. Tổng quan

Gold Layer được thiết kế theo mô hình **Star Schema**, phục vụ các nhu cầu phân tích hiệu quả kinh doanh, khách hàng, sản phẩm và xu hướng doanh thu.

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
        HUGEINT order_revenue
        HUGEINT order_profit
        HUGEINT order_units
        BIGINT distinct_products
    }

    FACT_ORDER_ITEMS {
        VARCHAR order_id PK
        VARCHAR product_id PK
        INTEGER quantity
        DECIMAL unit_price
        DECIMAL unit_cost
    }
```

## 3. Chi tiết các bảng dữ liệu

### 3.1. Dimension Tables

#### DIM_SEGMENTS

Lưu trữ thông tin phân khúc khách hàng.

| Cột | Kiểu dữ liệu | Mô tả |
|---|---|---|
| `segment_id` | VARCHAR | Khóa chính, mã phân khúc |
| `segment_description` | VARCHAR | Mô tả phân khúc khách hàng |

#### DIM_CUSTOMERS_PRIVATE

Lưu trữ mã khách hàng và phân khúc tương ứng. Không lưu tên khách hàng nhằm bảo vệ thông tin cá nhân.

| Cột | Kiểu dữ liệu | Mô tả |
|---|---|---|
| `customer_id` | VARCHAR | Khóa chính, mã khách hàng |
| `segment_id` | VARCHAR | Khóa ngoại tham chiếu `DIM_SEGMENTS` |

#### DIM_CATEGORIES

Lưu trữ danh mục nhóm hàng.

| Cột | Kiểu dữ liệu | Mô tả |
|---|---|---|
| `category_id` | VARCHAR | Khóa chính, mã nhóm hàng |
| `category_name` | VARCHAR | Tên nhóm hàng |

#### DIM_PRODUCTS

Lưu trữ thông tin sản phẩm và nhóm hàng tương ứng.

| Cột | Kiểu dữ liệu | Mô tả |
|---|---|---|
| `product_id` | VARCHAR | Khóa chính, mã sản phẩm |
| `product_name` | VARCHAR | Tên sản phẩm |
| `category_id` | VARCHAR | Khóa ngoại tham chiếu `DIM_CATEGORIES` |

### 3.2. Fact Tables

#### FACT_ORDERS

**Grain:** Một dòng đại diện cho một đơn hàng.

Lưu trữ các chỉ số tổng hợp ở cấp độ đơn hàng.

| Cột | Kiểu dữ liệu | Mô tả |
|---|---|---|
| `order_id` | VARCHAR | Khóa chính, mã đơn hàng |
| `customer_id` | VARCHAR | Khóa ngoại tham chiếu `DIM_CUSTOMERS_PRIVATE` |
| `order_datetime` | TIMESTAMP | Thời gian tạo đơn |
| `order_revenue` | HUGEINT | Tổng doanh thu đơn hàng |
| `order_profit` | HUGEINT | Tổng lợi nhuận đơn hàng |
| `order_units` | HUGEINT | Tổng số lượng sản phẩm trong đơn |
| `distinct_products` | BIGINT | Số sản phẩm khác nhau trong đơn |

#### FACT_ORDER_ITEMS

**Grain:** Một dòng đại diện cho một cặp đơn hàng – sản phẩm.

Lưu trữ thông tin chi tiết từng sản phẩm trong đơn hàng.

| Cột | Kiểu dữ liệu | Mô tả |
|---|---|---|
| `order_id` | VARCHAR | Mã đơn hàng, thành phần khóa chính ghép |
| `product_id` | VARCHAR | Mã sản phẩm, thành phần khóa chính ghép |
| `quantity` | INTEGER | Số lượng sản phẩm |
| `unit_price` | DECIMAL(18,2) | Đơn giá bán |
| `unit_cost` | DECIMAL(18,2) | Giá vốn đơn vị |

**Composite Primary Key:** (`order_id`, `product_id`).

## 4. Quan hệ giữa các bảng

| Bảng cha | Bảng con | Quan hệ | Ý nghĩa |
|---|---|---|---|
| `DIM_SEGMENTS` | `DIM_CUSTOMERS_PRIVATE` | 1:N | Một phân khúc có thể gồm nhiều khách hàng |
| `DIM_CUSTOMERS_PRIVATE` | `FACT_ORDERS` | 1:N | Một khách hàng có thể phát sinh nhiều đơn hàng |
| `FACT_ORDERS` | `FACT_ORDER_ITEMS` | 1:N | Một đơn hàng có thể chứa nhiều sản phẩm |
| `DIM_PRODUCTS` | `FACT_ORDER_ITEMS` | 1:N | Một sản phẩm có thể xuất hiện trong nhiều đơn hàng |
| `DIM_CATEGORIES` | `DIM_PRODUCTS` | 1:N | Một nhóm hàng có thể chứa nhiều sản phẩm |

## 5. Các chỉ số phân tích

### Chỉ số cấp đơn hàng

Nguồn: `FACT_ORDERS`.

| Chỉ số | Công thức |
|---|---|
| Tổng doanh thu | `SUM(order_revenue)` |
| Tổng lợi nhuận | `SUM(order_profit)` |
| Tổng đơn hàng | `COUNT(order_id)` |
| Tổng số lượng bán | `SUM(order_units)` |
| Giá trị đơn hàng trung bình | `AVG(order_revenue)` |
| Biên lợi nhuận tổng thể | `SUM(order_profit) / SUM(order_revenue)` |

### Chỉ số cấp sản phẩm

Nguồn: `FACT_ORDER_ITEMS`.

| Chỉ số | Công thức |
|---|---|
| Doanh thu sản phẩm | `SUM(quantity * unit_price)` |
| Tổng giá vốn | `SUM(quantity * unit_cost)` |
| Lợi nhuận sản phẩm ước tính | `SUM(quantity * (unit_price - unit_cost))` |
| Biên lợi nhuận sản phẩm ước tính | `Lợi nhuận sản phẩm / Doanh thu sản phẩm` |

**Lưu ý:** Doanh thu và lợi nhuận cấp đơn hàng được lấy từ các chỉ số giao dịch đã tổng hợp. Lợi nhuận cấp sản phẩm được tính từ số lượng, đơn giá bán và giá vốn. Hai cấp độ được đối soát tổng hợp trong quá trình kiểm tra dữ liệu.

## 6. Kiểm tra chất lượng dữ liệu

Mô hình được kiểm tra bằng các truy vấn SQL:

- Kiểm tra NULL và trùng lặp khóa chính.
- Kiểm tra tính toàn vẹn khóa ngoại.
- Kiểm tra bản ghi mồ côi (orphan records).
- Kiểm tra trùng lặp tổ hợp đơn hàng – sản phẩm.
- Kiểm tra tính nhất quán khách hàng trong mỗi đơn hàng.
- Kiểm tra tính nhất quán thời gian tạo đơn.
- Đối soát dữ liệu Silver và Gold.

### Kết quả kiểm tra

| Hạng mục | Kết quả |
|---|---|
| NULL ở khóa chính | 0 |
| Trùng khóa chính | 0 |
| Bản ghi mồ côi | 0 |
| Trùng cặp đơn hàng – sản phẩm | 0 |
| Đối soát Silver – Gold | Khớp |

## 7. Các quyết định thiết kế

- Loại bỏ tên khách hàng khỏi mô hình dữ liệu nhằm bảo vệ thông tin cá nhân.
- Lưu các mã định danh ở kiểu `VARCHAR` để giữ nguyên định dạng.
- Tách `FACT_ORDERS` và `FACT_ORDER_ITEMS` để phục vụ phân tích ở hai cấp độ đơn hàng và sản phẩm.
- Sử dụng khóa chính ghép (`order_id`, `product_id`) cho bảng chi tiết đơn hàng.
- Không tạo Dimension ngày hoặc giờ riêng vì nhu cầu phân tích hiện tại có thể sử dụng trực tiếp `order_datetime`.

## 8. Thông tin database

| Thành phần | Giá trị |
|---|---|
| Database Engine | DuckDB |
| Database File | `green_shop.duckdb` |
| Build Script | `01_build_star_schema.sql` |
| Validation Script | `02_data_validation.sql` |
| Source Dataset | `silver_data.parquet` |