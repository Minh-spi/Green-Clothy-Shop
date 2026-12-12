# 02 – Bronze Layer

## Overview

Bronze Layer là lớp tiếp nhận và khám phá dữ liệu ban đầu sau khi đọc từ Raw Layer.

Mục tiêu là hiểu cấu trúc dataset, kiểm tra chất lượng dữ liệu và lưu lại phiên bản dữ liệu phục vụ các bước làm sạch tiếp theo.

## Files

| File | Description |
|---|---|
| `01_EDA.ipynb` | Notebook thực hiện Exploratory Data Analysis |
| `01_EDA_Report.xlsx` | Báo cáo kết quả khám phá dữ liệu |
| `bronze_data.parquet` | Dữ liệu Bronze được lưu ở định dạng Parquet |

## Exploratory Data Analysis

Các nội dung kiểm tra chính:

- Kích thước dataset và kiểu dữ liệu.
- Thống kê số lượng bản ghi và giá trị duy nhất.
- Kiểm tra tỷ lệ NULL và các cột thiếu dữ liệu.
- Kiểm tra duplicate theo tổ hợp mã đơn hàng và mã mặt hàng.
- Kiểm tra giá trị bất thường ở số lượng và các trường số.
- Phân tích phạm vi thời gian giao dịch.
- Kiểm tra tính nhất quán giữa cột tháng và thời gian tạo đơn.

## Key Findings

| Metric | Result |
|---|---:|
| Rows | 1,514,207 |
| Original columns | 31 |
| Customers | 112,567 |
| Products | 50 |
| Categories | 10 |
| Customer segments | 9 |
| Orders | 212,088 |
| Orders with multiple products | 210,534 |

Các phát hiện đáng chú ý:

- Cột `Box` thiếu 100% dữ liệu.
- Không phát hiện tổ hợp trùng `Mã đơn hàng` + `Mã mặt hàng`.
- Không phát hiện số lượng nhỏ hơn hoặc bằng 0 trong kiểm tra ban đầu.
- Thời gian tạo đơn nằm trong giai đoạn 2022–2024.
- Cột tháng có thể chuẩn hóa và đối chiếu với tháng trích xuất từ thời gian tạo đơn.

## Output

`bronze_data.parquet`

Định dạng Parquet giúp lưu trữ dữ liệu dạng cột, thuận tiện cho việc đọc và xử lý ở Silver Layer.

## Next Step

Dữ liệu Bronze được sử dụng làm đầu vào cho:

`03.silver/02_Cleaning.ipynb`