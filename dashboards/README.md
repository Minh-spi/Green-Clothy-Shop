# Dashboards – Tableau

## Overview

Thư mục `dashboards/` lưu trữ workbook Tableau phục vụ trực quan hóa kết quả phân tích từ Green Shop.

Dashboard tập trung vào bốn nhóm nội dung chính:

- Sales Analytics.
- Customer Analytics.
- Product Analytics.
- Sales Seasonality.

## Files

| File | Description |
|---|---|
| `[25-26_I] - [DV-105] - BaoCaoTongKet.twbx` | Tableau Packaged Workbook chứa dashboard và các thành phần liên quan |
| `README.md` | Tài liệu mô tả dashboard |

## Dashboard Sections

### 1. Sales Analytics

Phân tích hiệu quả kinh doanh tổng thể:

- Revenue.
- Profit.
- Orders.
- Units sold.
- Average Order Value.
- Profit Margin.
- Xu hướng doanh thu theo thời gian.
- Hiệu suất theo nhóm hàng và giá trị đơn hàng.

### 2. Customer Analytics

Phân tích khách hàng:

- Tổng số khách hàng.
- Khách hàng mua một lần và khách hàng mua lại.
- Phân khúc khách hàng.
- Tần suất mua hàng.
- Đóng góp doanh thu của khách hàng.

### 3. Product Analytics

Phân tích sản phẩm:

- Hiệu suất theo nhóm hàng.
- Doanh thu theo sản phẩm.
- Số lượng bán.
- Top sản phẩm theo doanh thu.
- Đóng góp doanh thu và lợi nhuận ước tính.

### 4. Sales Seasonality

Phân tích xu hướng kinh doanh:

- Doanh thu theo năm.
- Doanh thu theo tháng.
- Tăng trưởng MoM và YoY.
- Tỷ trọng doanh thu theo tháng trong năm.
- Hiệu suất theo thứ trong tuần.

## Dashboard Access

### Tableau Public

[CHÈN LINK TABLEAU PUBLIC TẠI ĐÂY]

### Packaged Workbook

`[25-26_I] - [DV-105] - BaoCaoTongKet.twbx`

## Data Source

Dashboard sử dụng dữ liệu đã xử lý và mô hình hóa trong Gold Layer.

Database và các bảng phân tích được xây dựng bằng DuckDB và SQL.

## How to View

1. Mở Tableau Public hoặc Tableau Desktop.
2. Truy cập link Tableau Public ở trên để xem dashboard trực tuyến.
3. Nếu sử dụng file `.twbx`, tải workbook về và mở bằng Tableau Desktop.

## Notes

- Workbook `.twbx` được quản lý bằng Git LFS do dung lượng lớn.
- Cần cài Git LFS và tải đầy đủ LFS objects nếu muốn lấy workbook thông qua Git clone.
- Link Tableau Public là cách truy cập thuận tiện để xem dashboard mà không cần tải workbook.