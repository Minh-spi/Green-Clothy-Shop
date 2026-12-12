# 04 – Gold Layer

## Overview

Gold Layer là lớp dữ liệu phục vụ phân tích nghiệp vụ. Dữ liệu Silver được tổ chức thành mô hình Star Schema, sau đó sử dụng SQL để kiểm tra chất lượng và xây dựng các tập truy vấn phân tích.

Database engine: **DuckDB**.

## Files

| File | Description |
|---|---|
| `01_build_star_schema.sql` | Xây dựng 4 Dimension tables và 2 Fact tables |
| `02_data_validation.sql` | Kiểm tra cấu trúc, khóa và đối soát dữ liệu |
| `03_sales_analytics.sql` | Truy vấn phân tích doanh thu và hiệu quả kinh doanh |
| `04_customer_analytics.sql` | Truy vấn phân tích khách hàng |
| `05_product_analytics.sql` | Truy vấn phân tích sản phẩm và nhóm hàng |
| `06_seasonality_analytics.sql` | Truy vấn phân tích xu hướng và tính mùa vụ |
| `data_model.md` | Tài liệu mô tả mô hình dữ liệu |
| `green_shop.duckdb` | Database chứa các bảng Gold được tạo từ pipeline |

## Data Model

### Dimension Tables

| Table | Description |
|---|---|
| `DIM_SEGMENTS` | Mã và mô tả phân khúc khách hàng |
| `DIM_CUSTOMERS_PRIVATE` | Mã khách hàng và mã phân khúc |
| `DIM_PRODUCTS` | Mã sản phẩm, tên sản phẩm và mã nhóm hàng |
| `DIM_CATEGORIES` | Mã và tên nhóm hàng |

### Fact Tables

| Table | Grain | Main Measures |
|---|---|---|
| `FACT_ORDERS` | Một dòng cho mỗi đơn hàng | Revenue, Profit, Units, Distinct Products |
| `FACT_ORDER_ITEMS` | Một dòng cho mỗi cặp đơn hàng – sản phẩm | Quantity, Unit Price, Unit Cost |

## SQL Modules

### 01 – Build Star Schema

Đọc dữ liệu từ `03.silver/silver_data.parquet` và tạo các bảng Dimension, Fact.

### 02 – Data Validation

Thực hiện các kiểm tra:

- Table row counts.
- Primary key NULL và duplicate.
- Foreign key và orphan records.
- Grain của Fact tables.
- Một đơn hàng chỉ thuộc một khách hàng và một thời điểm tạo đơn.
- Đối soát dữ liệu nguồn Silver với Gold.
- NULL validation tại các trường quan trọng.

### 03 – Sales Analytics

Phân tích:

- Overall sales performance.
- Yearly và monthly sales performance.
- Month-over-month revenue growth.
- Sales performance theo thứ trong tuần.
- Phân nhóm đơn hàng theo giá trị.
- Doanh thu và lợi nhuận theo nhóm hàng.

### 04 – Customer Analytics

Phân tích:

- Tổng quan khách hàng.
- Repeat customers và one-time customers.
- Hiệu quả theo phân khúc.
- Hành vi và tần suất mua hàng.
- Top customers theo doanh thu.
- Revenue contribution và cumulative revenue contribution.

### 05 – Product Analytics

Phân tích:

- Hiệu suất sản phẩm tổng thể.
- Hiệu suất nhóm hàng.
- Hiệu suất từng sản phẩm.
- Top 10 sản phẩm theo doanh thu.
- Product revenue contribution.
- Giá bán, giá nhập và khả năng sinh lợi.

### 06 – Seasonality Analytics

Phân tích:

- Xu hướng doanh thu theo năm.
- Xu hướng theo tháng.
- MoM revenue growth.
- YoY monthly comparison.
- Monthly seasonality.
- Hiệu suất theo thứ trong tuần.
- Doanh thu theo ngày trong tháng.

## Database

Database được tạo tại:

`04.gold/green_shop.duckdb`

Các bảng được tạo lại thông qua `run_sql.py`.

## Validation Results

Các kiểm tra đã chạy thành công:

- Không phát hiện NULL hoặc duplicate ở các khóa chính đã kiểm tra.
- Không phát hiện orphan records ở các quan hệ khóa ngoại.
- Không phát hiện duplicate order-product pairs.
- Không phát hiện đơn hàng có nhiều khách hàng hoặc nhiều thời điểm tạo đơn.
- Tổng số dòng, đơn hàng, doanh thu, lợi nhuận và số lượng được đối soát giữa Silver và Gold.

## Important Metric Notes

- Profit Margin tổng thể được tính bằng tổng lợi nhuận chia tổng doanh thu.
- Lợi nhuận ước tính từ `FACT_ORDER_ITEMS` được tính bằng `quantity × (unit_price − unit_cost)`.
- `average_profit_margin` trong truy vấn phân tích sản phẩm là trung bình cộng margin theo dòng giao dịch, không phải weighted profit margin.
- Phân tích `day_of_month` tổng hợp các ngày 1–31 qua nhiều tháng, không đại diện cho chuỗi thời gian theo ngày liên tục.

## Rebuild Gold Layer

Từ thư mục gốc dự án:

```bash
python run_sql.py
```

Script sẽ:
1. Kết nối hoặc tạo DuckDB database.
2. Xóa các bảng Gold cũ.
3. Chạy lần lượt 6 file SQL.
4. In kết quả truy vấn để kiểm tra.
5. Đóng kết nối database sau khi hoàn tất.

**Caution:** Không chạy lại nếu cần giữ nguyên trạng thái các bảng Gold hiện tại.

## Next Step

Gold Layer cung cấp dữ liệu đã mô hình hóa cho các hoạt động phân tích và trực quan hóa trong thư mục `dashboards/`.