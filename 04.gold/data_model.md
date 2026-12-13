
# Data Model – Green Shop

## 1. Tổng quan

Green Shop sử dụng mô hình dữ liệu **Star Schema** tại tầng Gold để phục vụ phân tích kinh doanh và trực quan hóa dữ liệu trên Tableau.

Mô hình được thiết kế nhằm:
- Tổ chức dữ liệu giao dịch theo cấu trúc phù hợp cho phân tích.
- Tách dữ liệu mô tả (Dimension) và dữ liệu đo lường (Fact).
- Hỗ trợ phân tích doanh thu, lợi nhuận, đơn hàng, khách hàng và sản phẩm.
- Hạn chế việc tính toán lặp lại giữa các truy vấn phân tích.
- Đảm bảo tính nhất quán của các chỉ số kinh doanh.

**Công nghệ:** DuckDB, SQL, Tableau.

**Database:** `04.gold/green_shop.duckdb`

## 2. Kiến trúc mô hình dữ liệu

Mô hình gồm 4 bảng Dimension và 2 bảng Fact:

| Loại bảng | Tên bảng | Vai trò |
|---|---|---|
| Dimension | `DIM_SEGMENTS` | Lưu thông tin phân khúc khách hàng |
| Dimension | `DIM_CATEGORIES` | Lưu thông tin nhóm hàng |
| Dimension | `DIM_CUSTOMERS_PRIVATE` | Lưu thông tin định danh khách hàng phục vụ phân tích nội bộ |
| Dimension | `DIM_PRODUCTS` | Lưu thông tin sản phẩm |
| Fact | `FACT_ORDER_ITEMS` | Lưu dữ liệu giao dịch ở cấp mặt hàng trong đơn hàng |
| Fact | `FACT_ORDERS` | Lưu dữ liệu tổng hợp ở cấp đơn hàng |

### 2.1. Entity Relationship Diagram (ERD)

```mermaid
erDiagram
    DIM_SEGMENTS ||--o{ DIM_CUSTOMERS_PRIVATE : classifies
    DIM_CUSTOMERS_PRIVATE ||--o{ FACT_ORDERS : places
    DIM_PRODUCTS ||--o{ FACT_ORDER_ITEMS : appears_in
    FACT_ORDERS ||--|{ FACT_ORDER_ITEMS : contains

    DIM_SEGMENTS {
        VARCHAR segment_id PK
    }

    DIM_CUSTOMERS_PRIVATE {
        VARCHAR customer_id PK
        VARCHAR segment_id FK
    }

    DIM_CATEGORIES {
        VARCHAR category_id PK
    }

    DIM_PRODUCTS {
        VARCHAR product_id PK
        VARCHAR category_id FK
    }

    FACT_ORDERS {
        VARCHAR order_id PK
        DECIMAL order_revenue
        DECIMAL order_profit
        BIGINT order_units
        BIGINT distinct_products
    }

    FACT_ORDER_ITEMS {
        VARCHAR order_id FK
        VARCHAR product_id FK
        DECIMAL line_revenue
        DECIMAL line_profit
        BIGINT quantity
    }
```

*Lưu ý: ERD thể hiện các khóa và chỉ tiêu chính của mô hình. Không phải danh sách đầy đủ tất cả các cột vật lý trong từng bảng.*

## 3. Dimension Tables

### 3.1. DIM_SEGMENTS

Lưu thông tin phân khúc khách hàng.

**Vai trò:**
- Phân loại khách hàng theo phân khúc.
- Hỗ trợ phân tích doanh thu và lợi nhuận theo phân khúc.
- Là cơ sở để so sánh hành vi mua sắm giữa các nhóm khách hàng.

### 3.2. DIM_CATEGORIES

Lưu thông tin nhóm hàng.

**Vai trò:**
- Phân loại sản phẩm theo nhóm hàng.
- Hỗ trợ phân tích cơ cấu doanh thu và lợi nhuận theo nhóm.
- Phục vụ phân tích sản phẩm và hành vi mua kèm.

### 3.3. DIM_CUSTOMERS_PRIVATE

Lưu thông tin định danh khách hàng phục vụ phân tích nội bộ.

**Vai trò:**
- Xác định khách hàng trong các giao dịch.
- Hỗ trợ tổng hợp số đơn hàng, giá trị mua hàng và tần suất mua.
- Kết nối dữ liệu khách hàng với phân khúc khách hàng.

**Quy tắc bảo mật:**
- Không lưu tên khách hàng cá nhân trong dữ liệu Silver và các đầu ra phân tích được chia sẻ.
- Sử dụng mã định danh khách hàng thay cho thông tin nhận diện trực tiếp.
- Không đưa thông tin cá nhân của khách hàng vào README, báo cáo hoặc ví dụ minh họa.

### 3.4. DIM_PRODUCTS

Lưu thông tin sản phẩm.

**Vai trò:**
- Quản lý định danh và thông tin mô tả sản phẩm.
- Kết nối sản phẩm với nhóm hàng.
- Hỗ trợ phân tích doanh thu, lợi nhuận, đơn giá và hiệu quả kinh doanh theo sản phẩm.

## 4. Fact Tables

### 4.1. FACT_ORDER_ITEMS

**Grain:** Một dòng dữ liệu tương ứng với một mặt hàng trong một đơn hàng.

Đây là bảng Fact ở cấp độ chi tiết giao dịch, được sử dụng để phân tích hiệu quả kinh doanh ở cấp sản phẩm.

**Các chỉ tiêu chính:**

| Cột | Kiểu dữ liệu | Ý nghĩa |
|---|---|---|
| `order_id` | VARCHAR | Mã đơn hàng |
| `product_id` | VARCHAR | Mã sản phẩm |
| `quantity` | BIGINT | Số lượng sản phẩm |
| `line_revenue` | DECIMAL(18,2) | Doanh thu thực tế của dòng giao dịch |
| `line_profit` | DECIMAL(18,2) | Lợi nhuận thực tế của dòng giao dịch |

Các khóa ngoại và những cột mô tả khác được quản lý theo schema SQL thực tế.

**Quy tắc tính toán:**

- `line_revenue` lấy trực tiếp từ trường `Thành tiền` trong dữ liệu nguồn.
- `line_profit` lấy trực tiếp từ trường `Tổng lợi nhuận` trong dữ liệu nguồn.
- Không tính lại doanh thu bằng `quantity * unit_price`.
- Không tính lại lợi nhuận bằng `quantity * (unit_price - unit_cost)`.

Việc sử dụng trực tiếp các giá trị doanh thu và lợi nhuận từ nguồn giúp bảo toàn kết quả giao dịch thực tế, tránh sai lệch do chiết khấu hoặc quy tắc làm tròn.

### 4.2. FACT_ORDERS

**Grain:** Một dòng dữ liệu tương ứng với một đơn hàng.

Bảng được tổng hợp từ `FACT_ORDER_ITEMS`, cung cấp các chỉ tiêu ở cấp độ đơn hàng.

**Các chỉ tiêu chính:**

| Cột | Kiểu dữ liệu | Ý nghĩa |
|---|---|---|
| `order_id` | VARCHAR | Mã đơn hàng |
| `order_revenue` | DECIMAL(18,2) | Tổng doanh thu của đơn hàng |
| `order_profit` | DECIMAL(18,2) | Tổng lợi nhuận của đơn hàng |
| `order_units` | BIGINT | Tổng số lượng sản phẩm trong đơn |
| `distinct_products` | BIGINT | Số sản phẩm khác nhau trong đơn |

**Quy tắc tổng hợp:**

```sql
order_revenue = SUM(line_revenue)

order_profit = SUM(line_profit)

order_units = SUM(quantity)

distinct_products = COUNT(DISTINCT product_id)
```

Bảng này hỗ trợ phân tích:
- Tổng số đơn hàng.
- Giá trị đơn hàng trung bình (AOV).
- Tổng số lượng sản phẩm được bán.
- Lợi nhuận theo đơn hàng.
- Số lượng sản phẩm khác nhau trong mỗi đơn.

## 5. Quan hệ giữa các bảng

| Quan hệ | Kiểu quan hệ | Ý nghĩa |
|---|---|---|
| `DIM_SEGMENTS` → `DIM_CUSTOMERS_PRIVATE` | 1:N | Một phân khúc có thể gồm nhiều khách hàng |
| `DIM_CUSTOMERS_PRIVATE` → `FACT_ORDERS` | 1:N | Một khách hàng có thể phát sinh nhiều đơn hàng |
| `FACT_ORDERS` → `FACT_ORDER_ITEMS` | 1:N | Một đơn hàng có thể gồm nhiều dòng sản phẩm |
| `DIM_PRODUCTS` → `FACT_ORDER_ITEMS` | 1:N | Một sản phẩm có thể xuất hiện trong nhiều dòng giao dịch |
| `DIM_CATEGORIES` → `DIM_PRODUCTS` | 1:N | Một nhóm hàng có thể gồm nhiều sản phẩm |

## 6. Data Type Conventions

Các kiểu dữ liệu được chuẩn hóa để đảm bảo tính nhất quán giữa các bảng.

| Nhóm dữ liệu | Kiểu dữ liệu | Mục đích |
|---|---|---|
| ID | VARCHAR | Lưu mã đơn hàng, khách hàng, sản phẩm và các mã định danh |
| Số lượng | BIGINT | Lưu số lượng sản phẩm và các chỉ tiêu đếm |
| Giá trị tiền tệ | DECIMAL(18,2) | Lưu doanh thu và lợi nhuận |
| Ngày giờ | TIMESTAMP | Lưu thời điểm phát sinh giao dịch |

**Lưu ý:** Các cột tiền tệ và số lượng được chuẩn hóa về kiểu dữ liệu phù hợp, tránh sử dụng kiểu `HUGEINT` không cần thiết cho các chỉ tiêu phân tích.

## 7. Data Quality & Design Decisions

### 7.1. Data Quality

Các nguyên tắc xử lý dữ liệu chính:

- Loại bỏ các cột không có giá trị trên toàn bộ dữ liệu.
- Chuẩn hóa kiểu dữ liệu cho các trường mã định danh.
- Chuẩn hóa trường ngày giờ về kiểu TIMESTAMP.
- Kiểm tra tính nhất quán của schema giữa các bảng.
- Kiểm tra các quan hệ khóa và tính hợp lệ của dữ liệu.
- Không tự ý loại bỏ các giao dịch chỉ dựa trên giả định trùng lặp.
- Loại bỏ thông tin tên khách hàng cá nhân khỏi dữ liệu Silver để bảo vệ quyền riêng tư.

### 7.2. Design Decisions

**Tách FACT_ORDER_ITEMS và FACT_ORDERS**

Hai bảng Fact được thiết kế ở hai mức độ chi tiết khác nhau:
- `FACT_ORDER_ITEMS`: phục vụ phân tích ở cấp sản phẩm trong đơn hàng.
- `FACT_ORDERS`: phục vụ phân tích ở cấp đơn hàng.

Cách thiết kế này giúp tránh việc tổng hợp sai cấp độ khi phân tích các chỉ tiêu kinh doanh.

**Lưu doanh thu và lợi nhuận thực tế**

Các chỉ tiêu `line_revenue` và `line_profit` được lấy trực tiếp từ dữ liệu nguồn. Không tính lại bằng số lượng nhân với đơn giá hoặc chênh lệch giữa đơn giá và giá vốn.

**Không xây dựng DIM_DATE**

Mô hình hiện tại sử dụng trường thời gian trong dữ liệu giao dịch để phục vụ phân tích theo tháng, quý và năm. Chưa triển khai bảng Dimension ngày riêng.

**Tách dữ liệu khách hàng**

Thông tin định danh khách hàng được tổ chức riêng trong `DIM_CUSTOMERS_PRIVATE`, đồng thời loại bỏ tên khách hàng cá nhân khỏi các dữ liệu được chia sẻ.

## 8. Database Information

| Thuộc tính | Giá trị |
|---|---|
| Database Engine | DuckDB |
| Database File | `green_shop.duckdb` |
| Data Warehouse Layer | Gold |
| Data Modeling | Star Schema |
| Dimension Tables | 4 |
| Fact Tables | 2 |
| BI Tool | Tableau Public |

**SQL scripts liên quan:**
- `01_build_star_schema.sql`: Xây dựng mô hình dữ liệu.
- `02_data_validation.sql`: Kiểm tra schema và chất lượng dữ liệu.
- `03_sales_analytics.sql`: Phân tích kinh doanh.
- `04_customer_analytics.sql`: Phân tích khách hàng.
- `05_product_analytics.sql`: Phân tích sản phẩm.
- `06_seasonality_analytics.sql`: Phân tích mùa vụ.
