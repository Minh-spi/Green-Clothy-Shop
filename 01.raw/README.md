# 01 – Raw Data Layer

## Overview

Thư mục `01.raw/` lưu trữ dữ liệu nguồn ban đầu được sử dụng trong dự án Green Shop.

Đây là lớp dữ liệu đầu vào của toàn bộ pipeline. Dữ liệu tại Raw Layer được giữ nguyên trước khi thực hiện các bước khám phá, làm sạch và biến đổi.

## Files

| File | Description |
|---|---|
| `data_25-26_HK1_DV-105.csv` | Dataset nguồn chứa dữ liệu giao dịch bán lẻ Green Shop |

## Dataset Overview

| Attribute | Value |
|---|---:|
| Records | 1,514,207 |
| Original columns | 31 |
| Time range | 2022-01-01 – 2024-12-31 |
| Orders | 212,088 |
| Customers | 112,567 |
| Products | 50 |
| Categories | 10 |

## Data Grain

Một dòng dữ liệu nguồn đại diện cho một sản phẩm thuộc một đơn hàng của một khách hàng.

Tổ hợp `Mã đơn hàng` + `Mã mặt hàng` được sử dụng để kiểm tra tính duy nhất của dòng giao dịch.

## Data Handling

- Giữ nguyên dữ liệu nguồn để đảm bảo khả năng truy xuất.
- Các mã định danh được xử lý dưới dạng chuỗi ở những lớp tiếp theo.
- Không tự ý loại bỏ bản ghi trùng khi chưa có căn cứ nghiệp vụ.
- Trường `Tên khách hàng` được loại khỏi dữ liệu xử lý nhằm bảo vệ thông tin cá nhân.
- Trường `Box` có tỷ lệ thiếu dữ liệu 100% và được loại ở bước xử lý tiếp theo.

## Output

Dữ liệu nguồn được sử dụng làm đầu vào cho:

`02.bronze/01_EDA.ipynb`
