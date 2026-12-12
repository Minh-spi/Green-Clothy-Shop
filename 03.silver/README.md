# 03 – Silver Layer

## Overview

Silver Layer thực hiện làm sạch và chuẩn hóa dữ liệu từ Bronze Layer để tạo dataset có cấu trúc nhất quán, sẵn sàng cho việc xây dựng mô hình phân tích.

## Files

| File | Description |
|---|---|
| `02_Cleaning.ipynb` | Notebook thực hiện data cleaning và standardization |
| `silver_data.parquet` | Dataset sau xử lý, lưu dưới định dạng Parquet |

## Data Cleaning & Transformation

Các bước xử lý chính:

1. Đọc dữ liệu từ `bronze_data.parquet`.
2. Loại bỏ cột `Box` do thiếu 100% dữ liệu.
3. Loại bỏ trường `Tên khách hàng` khỏi dữ liệu xử lý nhằm bảo vệ thông tin cá nhân.
4. Chuyển đổi `Thời gian tạo đơn` sang kiểu dữ liệu datetime.
5. Chuẩn hóa cột `Tháng` thành số nguyên từ 1 đến 12.
6. Giữ các mã định danh ở dạng chuỗi để tránh sai lệch định dạng.
7. Kiểm tra lại kiểu dữ liệu, NULL và tính nhất quán sau xử lý.

## Data Quality Checks

- Kiểm tra kiểu dữ liệu sau chuyển đổi.
- Kiểm tra phạm vi thời gian.
- Kiểm tra giá trị tháng hợp lệ.
- Đối chiếu tháng chuẩn hóa với tháng trích xuất từ thời gian tạo đơn.
- Kiểm tra các trường quan trọng trước khi xuất dữ liệu.

## Output

`silver_data.parquet`

Dataset Silver được sử dụng làm nguồn dữ liệu cho các truy vấn tạo bảng Dimension và Fact trong Gold Layer.

## Next Step

`04.gold/01_build_star_schema.sql`