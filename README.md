# Green Shop – Phân tích dữ liệu kinh doanh bán lẻ & Thương mại điện tử

**Dự án phân tích dữ liệu bán lẻ từ xử lý dữ liệu, xây dựng mô hình phân tích đến trực quan hóa và đề xuất giải pháp kinh doanh.**

\<p align="center">   \<img src="[https://img.shields.io/badge/Python-3776AB?style=flat&logo=python&logoColor=white](https://img.shields.io/badge/Python-3776AB?style=flat\&logo=python\&logoColor=white)" />   \<img src="[https://img.shields.io/badge/SQL-DuckDB-FFF000?style=flat&logo=duckdb&logoColor=black](https://img.shields.io/badge/SQL-DuckDB-FFF000?style=flat\&logo=duckdb\&logoColor=black)" />   \<img src="[https://img.shields.io/badge/Pandas-150458?style=flat&logo=pandas&logoColor=white](https://img.shields.io/badge/Pandas-150458?style=flat\&logo=pandas\&logoColor=white)" />   \<img src="[https://img.shields.io/badge/Tableau-E97627?style=flat&logo=tableau&logoColor=white](https://img.shields.io/badge/Tableau-E97627?style=flat\&logo=tableau\&logoColor=white)" />   \<img src="[https://img.shields.io/badge/Architecture-Medallion-blue?style=flat](https://img.shields.io/badge/Architecture-Medallion-blue?style=flat)" /> \</p>

## 1. Tổng quan dự án

Green Shop là dự án phân tích dữ liệu kinh doanh bán lẻ thời trang, sử dụng dữ liệu giao dịch trong giai đoạn 2022–2024.

Dự án tập trung chuyển đổi dữ liệu giao dịch thô thành hệ thống dữ liệu phục vụ phân tích, từ đó đánh giá hiệu quả kinh doanh, hành vi khách hàng, hiệu suất sản phẩm và xu hướng doanh thu theo thời gian.

Thay vì chỉ dừng lại ở việc xây dựng dashboard, dự án triển khai quy trình xử lý dữ liệu xuyên suốt từ khám phá, làm sạch, mô hình hóa đến phân tích SQL và trực quan hóa bằng Tableau.

### Mục tiêu kinh doanh

Dự án tập trung giải quyết bốn nhóm câu hỏi:

| Phạm vi             | Câu hỏi phân tích                                                                     |
| ------------------- | ------------------------------------------------------------------------------------- |
| Hiệu quả kinh doanh | Doanh thu, lợi nhuận, số đơn hàng và giá trị đơn hàng biến động như thế nào?          |
| Khách hàng          | Khách hàng có tần suất mua ra sao? Nhóm khách hàng nào đóng góp doanh thu nhiều nhất? |
| Sản phẩm            | Sản phẩm và nhóm hàng nào có hiệu suất kinh doanh nổi bật?                            |
| Xu hướng & mùa vụ   | Doanh thu thay đổi như thế nào theo tháng, năm và thứ trong tuần?                     |

### Thông tin dữ liệu

| Chỉ tiêu                |   Giá trị |
| ----------------------- | --------: |
| Giai đoạn dữ liệu       | 2022–2024 |
| Số dòng giao dịch       | 1.514.207 |
| Số đơn hàng             |   212.088 |
| Số khách hàng           |   112.567 |
| Số sản phẩm             |        50 |
| Số nhóm hàng            |        10 |
| Số phân khúc khách hàng |         9 |

**Data Grain:** Một dòng dữ liệu đại diện cho một sản phẩm thuộc một đơn hàng của một khách hàng.

## 2. Kiến trúc xử lý dữ liệu

Dự án áp dụng **Medallion Architecture**, tổ chức dữ liệu thành ba lớp Bronze, Silver và Gold.

```mermaid
flowchart TD
    A["RAW DATA<br/>CSV nguồn"] --> B

    subgraph Bronze["BRONZE LAYER"]
        B["01_EDA.ipynb<br/>Khám phá dữ liệu<br/>Kiểm tra chất lượng ban đầu"]
        B1["bronze_data.parquet"]
        B --> B1
    end

    B1 --> C

    subgraph Silver["SILVER LAYER"]
        C["02_Cleaning.ipynb<br/>Làm sạch dữ liệu<br/>Chuẩn hóa kiểu dữ liệu"]
        C1["silver_data.parquet"]
        C --> C1
    end

    C1 --> D

    subgraph Gold["GOLD LAYER"]
        D["Star Schema<br/>Dimension & Fact Tables"]
        D1["SQL Analytics<br/>Validation & Business Analysis"]
        D2[("green_shop.duckdb")]
        D --> D1
        D1 --> D2
    end

    D2 --> E["TABLEAU<br/>Dashboards & Business Insights"]

    style Bronze fill:#e8f1fb,stroke:#4472c4,color:#1f1f1f
    style Silver fill:#e6f3e8,stroke:#548235,color:#1f1f1f
    style Gold fill:#fff2cc,stroke:#bf9000,color:#1f1f1f
```

### Bronze Layer – Khám phá dữ liệu

**Mục tiêu:** Hiểu cấu trúc dữ liệu nguồn và đánh giá chất lượng dữ liệu ban đầu.

Các công việc thực hiện:

- Kiểm tra kích thước dataset, kiểu dữ liệu và giá trị duy nhất.
- Phân tích tỷ lệ NULL và dữ liệu thiếu.
- Kiểm tra trùng lặp theo tổ hợp mã đơn hàng và mã mặt hàng.
- Kiểm tra các trường số lượng và giá trị bất thường.
- Phân tích phạm vi thời gian giao dịch.
- Đối chiếu cột tháng với thời gian tạo đơn.

**Công cụ:** Python, Pandas, Jupyter Notebook.

**Đầu ra:** `bronze_data.parquet`, `01_EDA_Report.xlsx`.

### Silver Layer – Làm sạch và chuẩn hóa

**Mục tiêu:** Tạo bộ dữ liệu nhất quán, sẵn sàng cho việc xây dựng mô hình phân tích.

Các công việc thực hiện:

- Loại bỏ cột `Box` do thiếu 100% dữ liệu.
- Loại bỏ trường tên khách hàng nhằm bảo vệ thông tin cá nhân.
- Chuyển đổi thời gian tạo đơn sang kiểu datetime.
- Chuẩn hóa cột tháng thành số nguyên từ 1 đến 12.
- Giữ mã định danh ở dạng chuỗi.
- Kiểm tra lại kiểu dữ liệu và các trường quan trọng.

**Công cụ:** Python, Pandas, PyArrow.

**Đầu ra:** `silver_data.parquet`.

### Gold Layer – Mô hình hóa và phân tích

**Mục tiêu:** Xây dựng dữ liệu có cấu trúc phục vụ truy vấn và phân tích nghiệp vụ.

Các công việc thực hiện:

- Thiết kế Star Schema gồm Dimension và Fact tables.
- Xây dựng bảng dữ liệu bằng SQL.
- Kiểm tra khóa chính, khóa ngoại và tính toàn vẹn dữ liệu.
- Kiểm tra grain của các bảng Fact.
- Đối soát dữ liệu giữa Silver và Gold.
- Xây dựng các truy vấn phân tích kinh doanh.

**Công cụ:** DuckDB, SQL.

**Đầu ra:** `green_shop.duckdb`.

## 3. Mô hình dữ liệu – Star Schema

Gold Layer gồm 6 bảng, chia thành hai nhóm:

**Dimension Tables**

| Bảng                    | Mô tả                                |
| ----------------------- | ------------------------------------ |
| `DIM_SEGMENTS`          | Thông tin phân khúc khách hàng       |
| `DIM_CUSTOMERS_PRIVATE` | Mã khách hàng và phân khúc tương ứng |
| `DIM_PRODUCTS`          | Thông tin sản phẩm và nhóm hàng      |
| `DIM_CATEGORIES`        | Danh mục nhóm hàng                   |

**Fact Tables**

| Bảng               | Grain                              | Nội dung                                                |
| ------------------ | ---------------------------------- | ------------------------------------------------------- |
| `FACT_ORDERS`      | Một dòng / đơn hàng                | Doanh thu, lợi nhuận, số lượng và số sản phẩm trong đơn |
| `FACT_ORDER_ITEMS` | Một dòng / cặp đơn hàng – sản phẩm | Số lượng, đơn giá và giá vốn                            |

### Sơ đồ quan hệ dữ liệu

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

Chi tiết cấu trúc, kiểu dữ liệu, grain và quan hệ: [`04.gold/data_model.md`](04.gold/data_model.md).

## 4. Phân tích dữ liệu bằng SQL

Dự án xây dựng 6 module SQL phục vụ mô hình hóa, kiểm tra dữ liệu và phân tích nghiệp vụ.

| File SQL                       | Nội dung                                      |
| ------------------------------ | --------------------------------------------- |
| `01_build_star_schema.sql`     | Xây dựng mô hình Star Schema                  |
| `02_data_validation.sql`       | Kiểm tra chất lượng và tính nhất quán dữ liệu |
| `03_sales_analytics.sql`       | Phân tích hiệu quả kinh doanh                 |
| `04_customer_analytics.sql`    | Phân tích khách hàng và phân khúc             |
| `05_product_analytics.sql`     | Phân tích sản phẩm và nhóm hàng               |
| `06_seasonality_analytics.sql` | Phân tích xu hướng và tính mùa vụ             |

### Sales Analytics – Hiệu quả kinh doanh

- Tổng doanh thu, lợi nhuận, số đơn hàng và số lượng bán.
- Average Order Value (AOV) và Profit Margin.
- Hiệu suất kinh doanh theo năm và tháng.
- Tăng trưởng doanh thu MoM.
- Hiệu suất theo thứ trong tuần.
- Phân nhóm đơn hàng theo giá trị.
- Doanh thu và lợi nhuận theo nhóm hàng.

### Customer Analytics – Hành vi khách hàng

- Tổng số khách hàng và tỷ lệ khách hàng mua lại.
- Phân tích khách hàng mua một lần và nhiều lần.
- Hiệu suất theo phân khúc khách hàng.
- Phân phối tần suất mua hàng.
- Phân tích doanh thu theo khách hàng.
- Tỷ trọng và đóng góp doanh thu của khách hàng.

### Product Analytics – Hiệu suất sản phẩm

- Doanh thu và lợi nhuận theo sản phẩm.
- Hiệu suất theo nhóm hàng.
- Top sản phẩm theo doanh thu.
- Số lượng bán theo sản phẩm.
- Tỷ trọng đóng góp doanh thu.
- Giá bán, giá vốn và biên lợi nhuận ước tính.

### Seasonality Analytics – Xu hướng và mùa vụ

- Xu hướng doanh thu theo năm và tháng.
- Tăng trưởng doanh thu MoM.
- So sánh doanh thu cùng tháng giữa các năm.
- Tỷ trọng doanh thu theo tháng.
- Hiệu suất theo thứ trong tuần.
- Phân tích doanh thu theo ngày trong tháng.

## 5. Trực quan hóa dữ liệu – Tableau Dashboard

Kết quả phân tích được trình bày trên Tableau nhằm hỗ trợ theo dõi hiệu quả kinh doanh và khám phá các yếu tố ảnh hưởng đến doanh thu.

Dashboard được tổ chức thành bốn nhóm phân tích chính.

### 5.1. Sales Overview – Tổng quan kinh doanh

**Mục tiêu:** Theo dõi hiệu quả kinh doanh tổng thể và xác định các yếu tố đóng góp vào doanh thu, lợi nhuận.

Các chỉ số chính:

- Total Revenue
- Total Profit
- Total Orders
- Units Sold
- Average Order Value
- Profit Margin

Nội dung phân tích:

- Xu hướng doanh thu và lợi nhuận theo thời gian.
- Hiệu suất kinh doanh theo nhóm hàng.
- Phân phối giá trị đơn hàng.
- Hiệu suất theo thứ trong tuần.

**Dashboard Preview**



**Tableau Public:** [CHÈN LINK TẠI ĐÂY]

### 5.2. Customer Analytics – Phân tích khách hàng

**Mục tiêu:** Hiểu hành vi mua hàng, tần suất mua và mức độ đóng góp doanh thu của khách hàng.

Nội dung phân tích:

- Quy mô khách hàng.
- Khách hàng mua một lần và khách hàng mua lại.
- Tần suất mua hàng.
- Hiệu suất theo phân khúc.
- Doanh thu đóng góp theo khách hàng.

**Dashboard Preview**



**Tableau Public:** [CHÈN LINK TẠI ĐÂY]

### 5.3. Product Analytics – Phân tích sản phẩm

**Mục tiêu:** Đánh giá hiệu suất kinh doanh của sản phẩm và nhóm hàng.

Nội dung phân tích:

- Doanh thu theo nhóm hàng.
- Doanh thu theo sản phẩm.
- Top sản phẩm có doanh thu cao.
- Số lượng bán.
- Lợi nhuận ước tính và tỷ trọng đóng góp.

**Dashboard Preview**



**Tableau Public:** [CHÈN LINK TẠI ĐÂY]

### 5.4. Sales Seasonality – Phân tích xu hướng và mùa vụ

**Mục tiêu:** Nhận diện xu hướng doanh thu và sự khác biệt trong hiệu suất kinh doanh theo thời gian.

Nội dung phân tích:

- Doanh thu theo năm và tháng.
- Tăng trưởng doanh thu MoM.
- So sánh doanh thu theo tháng giữa các năm.
- Tỷ trọng doanh thu theo tháng trong năm.
- Hiệu suất theo thứ trong tuần.

**Dashboard Preview**



**Tableau Public:** [CHÈN LINK TẠI ĐÂY]

### Truy cập toàn bộ Dashboard

**Tableau Public:** [CHÈN LINK WORKBOOK TẠI ĐÂY]

## 6. Kết quả phân tích và Business Insights

### 6.1. Tổng quan hiệu quả kinh doanh

| Chỉ số              |          Kết quả |
| ------------------- | ---------------: |
| Total Revenue       |  \~658,19 tỷ VNĐ |
| Total Profit        |  \~316,78 tỷ VNĐ |
| Total Orders        |          212.088 |
| Total Units Sold    |        1.752.064 |
| Average Order Value | \~3,10 triệu VNĐ |
| Profit Margin       |         \~48,13% |

### 6.2. Hành vi khách hàng

| Chỉ số                      |  Kết quả |
| --------------------------- | -------: |
| Total Customers             |  112.567 |
| Repeat Customers            |   45.693 |
| One-time Customers          |   66.874 |
| Tỷ trọng One-time Customers | \~59,41% |

Phân phối tần suất mua hàng:

- One-time: 66.874 khách hàng (59,41%).
- 2–5 đơn hàng: 41.828 khách hàng (37,16%).
- 6–10 đơn hàng: 3.840 khách hàng (3,41%).
- Trên 10 đơn hàng: 25 khách hàng (0,02%).

### 6.3. Hiệu suất sản phẩm

- Áo Khoác Nam là nhóm hàng có doanh thu cao nhất.
- `AKM001 – Áo khoác da Black Air dày dặn có lót gió` là sản phẩm có doanh thu cao nhất.

### 6.4. Xu hướng doanh thu theo tháng

| Tháng    | Tỷ trọng doanh thu |
| -------- | -----------------: |
| Tháng 01 |             15,29% |
| Tháng 02 |             12,35% |
| Tháng 03 |              8,30% |
| Tháng 04 |              6,37% |
| Tháng 05 |              7,24% |
| Tháng 06 |              7,49% |
| Tháng 07 |              7,20% |
| Tháng 08 |              7,16% |
| Tháng 09 |              6,24% |
| Tháng 10 |              6,56% |
| Tháng 11 |              7,40% |
| Tháng 12 |              8,40% |

Tháng 01 và tháng 02 đóng góp khoảng 27,64% tổng doanh thu trong giai đoạn phân tích.

## 7. Đề xuất kinh doanh

Từ các kết quả phân tích, dự án đưa ra một số định hướng có thể cân nhắc:

| Phạm vi                | Đề xuất                                                                                           |
| ---------------------- | ------------------------------------------------------------------------------------------------- |
| Customer Retention     | Xây dựng chương trình thúc đẩy mua lại, tập trung vào nhóm khách hàng chỉ phát sinh một đơn hàng. |
| Customer Segmentation  | Điều chỉnh hoạt động marketing và ưu đãi theo mức độ đóng góp của từng phân khúc.                 |
| Product Portfolio      | Ưu tiên theo dõi tồn kho đối với sản phẩm và nhóm hàng có doanh thu cao.                          |
| Inventory Planning     | Tham khảo xu hướng doanh thu lịch sử để lập kế hoạch bổ sung hàng hóa.                            |
| Marketing Planning     | Cân nhắc điều chỉnh thời điểm triển khai chương trình khuyến mãi theo xu hướng nhu cầu.           |
| Performance Monitoring | Theo dõi định kỳ doanh thu, lợi nhuận, AOV, tỷ lệ mua lại và đóng góp doanh thu theo sản phẩm.    |

Các đề xuất trên được xây dựng từ dữ liệu lịch sử, không phải kết quả của những hoạt động đã được triển khai thực tế.

## 8. Kiểm tra chất lượng dữ liệu

Các bảng Gold đã trải qua những bước kiểm tra sau:

| Hạng mục                                 | Kết quả |
| ---------------------------------------- | ------- |
| Số lượng bản ghi các bảng                | Đạt     |
| Primary Key NULL                         | 0       |
| Primary Key Duplicate                    | 0       |
| Foreign Key Integrity                    | Đạt     |
| Orphan Records                           | 0       |
| Duplicate Order-Product                  | 0       |
| Tính nhất quán khách hàng trong đơn hàng | Đạt     |
| Tính nhất quán thời gian trong đơn hàng  | Đạt     |
| Đối soát Silver và Gold                  | Khớp    |

Các chỉ tiêu được đối soát gồm số dòng giao dịch, số đơn hàng, doanh thu, lợi nhuận và tổng số lượng sản phẩm.

## 9. Công nghệ sử dụng

| Nhóm            | Công nghệ                 | Mục đích                                   |
| --------------- | ------------------------- | ------------------------------------------ |
| Programming     | Python                    | Xử lý và tự động hóa dữ liệu               |
| Data Processing | Pandas, PyArrow           | Khám phá, làm sạch và biến đổi dữ liệu     |
| Data Storage    | CSV, Parquet              | Lưu trữ dữ liệu theo từng lớp              |
| Database        | DuckDB                    | Lưu trữ và truy vấn dữ liệu phân tích      |
| Query Language  | SQL                       | Mô hình hóa, kiểm tra và phân tích dữ liệu |
| Development     | Jupyter Notebook, VS Code | Phát triển và kiểm thử                     |
| Visualization   | Tableau                   | Trực quan hóa và xây dựng dashboard        |
| Version Control | Git, GitHub               | Quản lý mã nguồn và tài liệu               |

## 10. Cấu trúc Repository

```text
Green-Shop-Clothes/
│
├── 01.raw/
│   ├── README.md
│   └── data_25-26_HK1_DV-105.csv
│
├── 02.bronze/
│   ├── README.md
│   ├── 01_EDA.ipynb
│   ├── 01_EDA_Report.xlsx
│   └── bronze_data.parquet
│
├── 03.silver/
│   ├── README.md
│   ├── 02_Cleaning.ipynb
│   └── silver_data.parquet
│
├── 04.gold/
│   ├── README.md
│   ├── 01_build_star_schema.sql
│   ├── 02_data_validation.sql
│   ├── 03_sales_analytics.sql
│   ├── 04_customer_analytics.sql
│   ├── 05_product_analytics.sql
│   ├── 06_seasonality_analytics.sql
│   ├── data_model.md
│   └── green_shop.duckdb
│
├── 05.utils/
│   ├── README.md
│   ├── config.py
│   └── helpers.py
│
├── dashboards/
│   ├── README.md
│   └── [Tableau Workbook].twbx
│
├── template/
│   └── README.md
│
├── run_sql.py
├── check_database.py
├── requirements.txt
└── README.md
```

## 11. Hướng dẫn tái chạy dự án

### Bước 1. Clone repository

```bash
git clone https://github.com/Minh-spi/Green-Shop-Clothes.git
cd Green-Shop-Clothes
```

### Bước 2. Tạo môi trường ảo

```bash
python -m venv venv
```

Kích hoạt trên Windows PowerShell:

```powershell
.\venv\Scripts\Activate.ps1
```

### Bước 3. Cài đặt thư viện

```bash
pip install -r requirements.txt
```

### Bước 4. Chuẩn bị dữ liệu

Đảm bảo các file CSV và Parquet cần thiết đã được tải đầy đủ. Với các file sử dụng Git LFS, cần tải LFS objects trước khi chạy pipeline.

### Bước 5. Chạy Gold pipeline

```bash
python run_sql.py
```

Database được tạo tại:

```text
04.gold/green_shop.duckdb
```

### Bước 6. Kiểm tra database

```bash
python check_database.py
```

**Lưu ý:** Script `run_sql.py` sẽ xây dựng lại các bảng Gold hiện tại. Nên sao lưu database nếu cần giữ lại trạng thái trước đó.

## 12. Sản phẩm bàn giao

- Quy trình xử lý dữ liệu theo kiến trúc Bronze – Silver – Gold.
- Notebook khám phá và làm sạch dữ liệu.
- Dataset Parquet đã xử lý.
- DuckDB database với 6 bảng phân tích.
- Star Schema và tài liệu mô hình dữ liệu.
- 6 module SQL phục vụ xây dựng, kiểm tra và phân tích dữ liệu.
- Tableau workbook với các nhóm dashboard phân tích kinh doanh.
- Báo cáo phân tích và đề xuất kinh doanh.

## Tác giả

**Minh**

- GitHub: [Minh-spi](https://github.com/Minh-spi)
- LinkedIn: [Nguyễn Văn Minh](https://linkedin.com/in/minh-nguyenvan/)
