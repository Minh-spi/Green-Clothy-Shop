# 👕 Phân tích hiệu quả kinh doanh và hành vi khách hàng của cửa hàng thời trang Green Clothy Shop (DV-105)

## 📖 Mục lục

1. [📖 Tổng quan dự án](#project-overview)
2. [⁉️ Vấn đề doanh nghiệp](#business-problem)
3. [🏭 Kiến trúc dữ liệu và ERD](#data-architecture)
4. [⌨️ Khám phá & Phân tích dữ liệu bằng SQL (DuckDB)](#sql-analytics)
5. [❔ Câu hỏi phân tích](#analysis-questions)
6. [🕵️ Kết quả phân tích nổi bật](#key-findings)
7. [📊 Hệ thống dashboard phân tích](#dashboard-system)
8. [📈 Đề xuất kinh doanh](#business-recommendations)
9. [🤗 Bài học, kỹ năng & Hướng dẫn tái chạy](#lessons-learned)

## [▶ View Green Shop Dashboard on Tableau Public](https://public.tableau.com/views/25-26_I-DV-105-BaoCaoTongKet_17971486635880/Overview?:language=en-US&:sid=&:redirect=auth&:display_count=n&:origin=viz_share_link)

## 📖 1. Tổng quan dự án

**Green Clothy Shop** là dự án phân tích dữ liệu bán lẻ & thương mại điện tử ngành thời trang (học phần Trực quan hóa dữ liệu – DV-105), sử dụng dữ liệu giao dịch thực tế trong giai đoạn **2022–2024**. Danh mục sản phẩm gồm 50 mặt hàng thuộc 10 nhóm hàng (từ Áo Khoác Nam, Áo Thun, Quần Thể Thao, Áo Polo, Quần Short Nam đến Phụ kiện và Đồ lót), phục vụ 9 phân khúc khách hàng (`A1–A3`, `B1–B3`, `C1–C3`).

Bộ dữ liệu ghi nhận hoạt động từ năm 2022 đến hết năm 2024:

| Chỉ số | Giá trị |
|---|---:|
| Dòng giao dịch (Order Items) | 1.514.207 |
| Đơn hàng (Orders) | 212.088 |
| Khách hàng (Customers) | 112.567 |
| Sản phẩm / Nhóm hàng | 50 / 10 |
| Phân khúc khách hàng | 9 |
| Tổng số lượng bán ra | 1.752.064 |
| Tổng doanh thu | ~658,19 tỷ VNĐ |
| Tổng lợi nhuận | ~316,78 tỷ VNĐ |
| AOV (Giá trị đơn trung bình) | ~3,10 triệu VNĐ/đơn |
| Biên lợi nhuận gộp (Profit Margin) | ~48,13% |

Mục tiêu của dự án là xây dựng một pipeline dữ liệu sạch theo kiến trúc **Medallion (Bronze – Silver – Gold)** trên nền **Python, Parquet và DuckDB**, chuẩn hóa Star Schema, kiểm định chất lượng dữ liệu bằng SQL và xây dựng hệ thống 4 dashboard Tableau giúp Green Shop tối ưu danh mục sản phẩm, cải thiện tỷ lệ giữ chân khách hàng và lập kế hoạch theo mùa vụ.

---

&lt;a id=&quot;business-problem&quot;&gt;&lt;/a&gt;
## ⁉️ 2. Vấn đề doanh nghiệp

### 2.1 Doanh thu phụ thuộc quá lớn vào một nhóm hàng và một mùa cao điểm

Cơ cấu doanh thu của Green Shop bị mất cân đối mạnh theo cả danh mục lẫn thời gian:

- **Lệch danh mục:** Nhóm **Áo Khoác Nam (`AKM`)** một mình đóng góp **209,46 tỷ VNĐ (31,82% tổng doanh thu)**, tiếp theo là Áo Thun (`ATM` – 15,52%) và Quần Thể Thao (`QTT` – 14,15%). Bốn nhóm hàng đầu tiên tạo ra khoảng 80% tổng lợi nhuận, trong khi các nhóm đuôi (Phụ kiện, Đồ lót, Áo nữ) đóng góp dưới 3%.
- **Mùa vụ cực đoan:** Tháng 1 (15,29% doanh thu, ~100,7 tỷ VNĐ) và Tháng 2 (12,35%) đóng góp tới **27,64% tổng doanh thu**, cùng với Tháng 12 (8,40%, ~55,3 tỷ VNĐ) tạo thành đỉnh mùa đông – cận Tết. Ngược lại, các tháng giữa năm (Tháng 4, Tháng 9) chỉ chiếm ~6,2–6,4%, khiến doanh nghiệp chịu rủi ro lớn về tồn kho mùa đông và chi phí cố định vào mùa thấp điểm.

### 2.2 Tỷ lệ khách hàng mua một lần cao, tần suất mua lại thấp

Trong tổng số **112.567 khách hàng**, có tới **66.874 khách hàng chỉ mua đúng 1 lần (59,41%)** và chỉ có **45.693 khách quay lại (40,59%)**; trung bình mỗi khách chỉ phát sinh **1,88 đơn**. Dù quy mô tệp khách hàng lớn, gần 60% chưa được chuyển đổi thành khách hàng trung thành.

### 2.3 Doanh thu phân bổ không đều giữa các phân khúc

- **Nhóm A (`A1`, `A3`)** đóng góp doanh thu dẫn đầu (134 tỷ và 119 tỷ VNĐ) với mức độ đa dạng sản phẩm cao (trung bình 3–5 loại sản phẩm/khách).
- **Nhóm B (`B1`, `B3`, `A2`)** đóng góp ổn định ở mức trung bình (73–103 tỷ VNĐ), mua 2–3 loại sản phẩm.
- **Nhóm C (`C1`, `C2`, `C3`)** có doanh thu rất thấp (11–13 tỷ VNĐ), chủ yếu chỉ mua 1 loại sản phẩm khi có nhu cầu cấp thiết và có nguy cơ rời bỏ cao.

---

&lt;a id=&quot;data-architecture&quot;&gt;&lt;/a&gt;
## 🏭 3. Kiến trúc dữ liệu và ERD

### 3.1 Pipeline xử lý dữ liệu (Medallion Architecture)

```mermaid
flowchart TD
    A["01.raw<br/>data_25-26_HK1_DV-105.csv"] --> B

    subgraph Bronze["02.bronze — BRONZE LAYER"]
        B["01_EDA.ipynb<br/>Khám phá dữ liệu & kiểm tra chất lượng"]
        B1["bronze_data.parquet + 01_EDA_Report.xlsx"]
        B --> B1
    end

    B1 --> C

    subgraph Silver["03.silver — SILVER LAYER"]
        C["02_Cleaning.ipynb<br/>Loại cột rỗng/PII, chuẩn hóa kiểu dữ liệu"]
        C1["silver_data.parquet"]
        C --> C1
    end

    C1 --> D

    subgraph Gold["04.gold — GOLD LAYER (DuckDB)"]
        D["01_build_star_schema.sql<br/>6 bảng Dimension & Fact"]
        D1["02_data_validation.sql<br/>Kiểm tra PK/FK, grain & đối soát"]
        D2["03–06_*_analytics.sql<br/>Truy vấn nghiệp vụ"]
        D3[("green_shop.duckdb")]
        D --> D1 --> D2 --> D3
    end

    D3 --> E["dashboards/<br/>Tableau Workbook (.twbx)"]

    style Bronze fill:#e8f1fb,stroke:#4472c4,color:#1f1f1f
    style Silver fill:#e6f3e8,stroke:#548235,color:#1f1f1f
    style Gold fill:#fff2cc,stroke:#bf9000,color:#1f1f1f
```

- Bronze (02.bronze/): Khám phá dữ liệu nguồn bằng Jupyter Notebook, kiểm tra cấu trúc, kiểu dữ liệu và chất lượng dữ liệu ban đầu, sau đó lưu dữ liệu dưới định dạng Parquet.
- Silver (03.silver/): Tự động đọc Bronze, loại bỏ các cột rỗng hoàn toàn, chuyển đổi thời gian, chuẩn hóa tháng, chuyển mã định danh sang kiểu chuỗi và loại bỏ cột tên khách hàng nhằm bảo vệ thông tin cá nhân (PII). Kết quả được lưu tại silver_data.parquet.
- Gold (04.gold/): Sử dụng DuckDB và SQL để xây dựng Star Schema gồm 4 Dimension Tables và 2 Fact Tables, kiểm tra cấu trúc dữ liệu, thực hiện Quality Gate và chạy các module phân tích nghiệp vụ

### 3.2 Sơ đồ quan hệ thực thể (ERD)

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
        VARCHAR order_id PK,FK
        VARCHAR product_id PK,FK
        INTEGER quantity
        DECIMAL unit_price
        DECIMAL unit_cost
    }
```

---

&lt;a id=&quot;sql-analytics&quot;&gt;&lt;/a&gt;
## ⌨️ 4. Khám phá & Phân tích dữ liệu bằng SQL (DuckDB)

Sau khi chuẩn hóa Star Schema, toàn bộ bước kiểm định dữ liệu và phân tích nghiệp vụ được thực thi tự động bằng **DuckDB** thông qua [run\_sql.py](https://www.google.com/search?q=run_sql.py).

### 4.1 Các module SQL trong `04.gold/`

| Module SQL | Nội dung chính |
|---|---|
| [01_build_star_schema.sql](04.gold/01_build_star_schema.sql) | Xây dựng 4 Dimension Tables và 2 Fact Tables từ Silver Layer |
| [02_data_validation.sql](04.gold/02_data_validation.sql) | Kiểm tra khóa chính, khóa ngoại, grain, NULL, trùng lặp và đối soát số liệu giữa Silver và Gold |
| [03_sales_analytics.sql](04.gold/03_sales_analytics.sql) | Phân tích KPI kinh doanh, hiệu quả theo năm/tháng, tăng trưởng MoM, hiệu suất theo thứ và phân nhóm giá trị đơn hàng |
| [04_customer_analytics.sql](04.gold/04_customer_analytics.sql) | Phân tích tỷ lệ mua lại, tần suất mua, hiệu quả theo phân khúc, Top khách hàng và Pareto doanh thu |
| [05_product_analytics.sql](04.gold/05_product_analytics.sql) | Phân tích hiệu quả sản phẩm, nhóm hàng, doanh thu, lợi nhuận, giá vốn ước tính và mức độ đóng góp |
| [06_seasonality_analytics.sql](04.gold/06_seasonality_analytics.sql) | Phân tích xu hướng năm/tháng, tăng trưởng MoM, YoY cùng tháng, mùa vụ theo tháng, thứ trong tuần và ngày trong tháng |
### 4.2 Nguyên tắc tính toán & Kiểm định chất lượng

Hai bảng Fact được thiết kế theo hai mức grain khác nhau, giúp phân tích ở cấp đơn hàng và cấp sản phẩm mà không làm sai lệch các chỉ tiêu tổng hợp:

- **`FACT_ORDERS` (1 dòng / đơn hàng):** Lưu doanh thu, lợi nhuận và số lượng tổng hợp theo đơn hàng. Sử dụng để phân tích tổng doanh thu, tổng lợi nhuận, AOV, số đơn hàng, khách hàng và xu hướng kinh doanh theo thời gian.
- **`FACT_ORDER_ITEMS` (1 dòng / cặp đơn hàng – sản phẩm):** Lưu số lượng, đơn giá, giá nhập, doanh thu dòng hàng (`line_revenue`) và lợi nhuận dòng hàng (`line_profit`). Sử dụng để phân tích hiệu quả theo SKU và nhóm hàng.

**Nguyên tắc tính toán:**

- Doanh thu cấp sản phẩm: `SUM(line_revenue)`.
- Lợi nhuận cấp sản phẩm: `SUM(line_profit)`.
- Doanh thu cấp đơn hàng: `SUM(order_revenue)`.
- Lợi nhuận cấp đơn hàng: `SUM(order_profit)`.
- Giá vốn ước tính: `SUM(quantity * unit_cost)`.

`line_revenue` và `line_profit` được lấy trực tiếp từ dữ liệu nguồn, không tính lại bằng phép nhân số lượng với đơn giá hoặc chênh lệch giữa đơn giá và giá nhập.

**Kiểm định chất lượng:** Quality Gate kiểm tra khóa chính, khóa ghép, khóa ngoại, tính nhất quán thông tin đơn hàng, các chỉ tiêu NULL và đối soát số dòng, số đơn, doanh thu, lợi nhuận, số lượng giữa Silver và hai Fact Tables.
### 4.3 Một số truy vấn tiêu biểu

**KPI tổng quan cấp đơn hàng (`03_sales_analytics.sql`):**

```sql
SELECT
    COUNT(*) AS total_orders,
    SUM(order_units) AS total_units_sold,
    SUM(distinct_products) AS total_product_occurrences,
    SUM(order_revenue) AS total_revenue,
    SUM(order_profit) AS total_profit,
    AVG(order_revenue) AS average_order_value,
    SUM(order_profit) / NULLIF(SUM(order_revenue), 0) AS profit_margin
FROM FACT_ORDERS;
```

**Phân tích tần suất mua hàng (`04_customer_analytics.sql`):**

```sql
WITH customer_orders AS (
    SELECT
        customer_id,
        COUNT(*) AS total_orders,
        SUM(order_revenue) AS total_revenue
    FROM FACT_ORDERS
    GROUP BY customer_id
),
customer_groups AS (
    SELECT
        customer_id,
        total_orders,
        total_revenue,
        CASE
            WHEN total_orders = 1 THEN 'One-time'
            WHEN total_orders BETWEEN 2 AND 5 THEN '2-5 Orders'
            WHEN total_orders BETWEEN 6 AND 10 THEN '6-10 Orders'
            ELSE 'Over 10 Orders'
        END AS purchase_frequency
    FROM customer_orders
)
SELECT
    purchase_frequency,
    COUNT(*) AS total_customers,
    SUM(total_orders) AS total_orders,
    SUM(total_revenue) AS total_revenue,
    AVG(total_revenue) AS average_customer_revenue,
    COUNT(*) * 100.0 / SUM(COUNT(*)) OVER () AS customer_percentage
FROM customer_groups
GROUP BY purchase_frequency
ORDER BY
    CASE purchase_frequency
        WHEN 'One-time' THEN 1
        WHEN '2-5 Orders' THEN 2
        WHEN '6-10 Orders' THEN 3
        ELSE 4
    END;
```

**Tỷ trọng đóng góp lũy kế theo sản phẩm (`05_product_analytics.sql`):**

```sql
WITH product_revenue AS (
    SELECT
        product_id,
        SUM(line_revenue) AS total_revenue
    FROM FACT_ORDER_ITEMS
    GROUP BY product_id
)
SELECT
    p.product_id,
    p.product_name,
    c.category_name,
    pr.total_revenue,

    pr.total_revenue * 100.0
        / SUM(pr.total_revenue) OVER () AS revenue_share,

    SUM(pr.total_revenue) OVER (
        ORDER BY pr.total_revenue DESC
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) * 100.0
        / SUM(pr.total_revenue) OVER () AS cumulative_revenue_share

FROM product_revenue pr
JOIN DIM_PRODUCTS p
    ON pr.product_id = p.product_id
JOIN DIM_CATEGORIES c
    ON p.category_id = c.category_id
ORDER BY pr.total_revenue DESC;
```

---

## ❔ 5. Câu hỏi phân tích

1. Doanh thu, lợi nhuận, số đơn hàng, số lượng bán và AOV của Green Shop đạt quy mô và biến động như thế nào trong giai đoạn 2022–2024?
2. Tỷ trọng khách hàng mua 1 lần so với khách hàng quay lại là bao nhiêu? Phân phối tần suất mua hàng ra sao?
3. Phân khúc khách hàng nào (`A1–A3`, `B1–B3`, `C1–C3`) đóng góp doanh thu lớn nhất và có độ đa dạng sản phẩm cao nhất?
4. Nhóm hàng và mã SKU nào dẫn đầu về doanh thu và lợi nhuận (phân tích Pareto 80/20)?
5. Những sản phẩm nào thường được mua cùng nhau (Market Basket Analysis) để thiết kế gói combo?
6. Khoảng giá nào mang lại lợi nhuận cao nhất cho cửa hàng?
7. Doanh thu thay đổi như thế nào theo tháng trong năm, thứ trong tuần và khung giờ/ca làm việc trong ngày?
8. Green Shop nên ưu tiên giữ chân nhóm khách hàng nào và điều chỉnh danh mục mùa vụ ra sao để giảm phụ thuộc vào mùa đông?

---

## 🕵️ 6. Kết quả phân tích nổi bật

- **Quy mô & Biên lợi nhuận tích cực:** Giai đoạn 2022–2024 đạt **~658,19 tỷ VNĐ** doanh thu, **~316,78 tỷ VNĐ** lợi nhuận, biên lợi nhuận gộp đạt **~48,13%** và AOV đạt **~3,10 triệu VNĐ**.
- **Gần 60% khách hàng chỉ mua 1 lần:**
  - `One-time` (1 đơn): **66.874 khách hàng (59,41%)**
  - `2–5 Orders`: **41.828 khách hàng (37,16%)**
  - `6–10 Orders`: **3.840 khách hàng (3,41%)**
  - `Over 10 Orders`: **25 khách hàng (0,02%)**
- **Phân hóa mạnh theo phân khúc:** Nhóm `A1` (134 tỷ) và `A3` (119 tỷ) là xương sống doanh thu với mức độ đa dạng 3–5 loại sản phẩm/khách; trong khi nhóm `C1–C3` chỉ đạt 11–13 tỷ VNĐ/nhóm và thường chỉ mua 1 loại sản phẩm.
- **Quy luật Pareto 80/20 ở danh mục sản phẩm:** 4 nhóm hàng đầu đóng góp ~80% lợi nhuận. **Áo Khoác Nam (`AKM`)** dẫn đầu với **209,46 tỷ VNĐ (31,82% doanh thu)** và sản phẩm chủ lực là `AKM001 – Áo khoác da Black Air dày dặn có lót gió`. Theo sau là **Áo Thun (`ATM` – 15,52%)** và **Quần Thể Thao (`QTT` – 14,15%)**.
- **Khoảng giá "vàng":** Phân khúc giá tầm trung **400.000đ – 500.000đ** là vùng tạo lợi nhuận cao nhất; các mặt hàng giá rẻ dưới 100.000đ đóng góp lợi nhuận không đáng kể.
- **Hành vi mua kèm (Market Basket):** Khách hàng nam có xu hướng mua trọn bộ trang phục (Áo khoác + Quần Jeans / Quần Thể Thao). Khi mua sản phẩm neo như `AKM001`, xác suất mua kèm cao nhất rơi vào `AKM002` (35,1%) và `DLM002` (30,7%).
- **Mùa vụ & Khung giờ cao điểm:**
  - **Theo tháng:** Tháng 1 (15,29%) và Tháng 2 (12,35%) chiếm **27,64%** tổng doanh thu; Tháng 12 đạt ~55,3 tỷ VNĐ (8,40%).
  - **Theo tuần & giờ:** Thứ 7 là ngày cao điểm nhất (Thứ 2 thấp nhất); Ca tối (Ca 3) và khung **18:00–19:00** ghi nhận mức doanh thu cao nhất trong ngày.

| Tháng | Tỷ trọng doanh thu | Tháng | Tỷ trọng doanh thu |
|---|---:|---|---:|
| Tháng 01 | 15,29% | Tháng 07 | 7,20% |
| Tháng 02 | 12,35% | Tháng 08 | 7,16% |
| Tháng 03 | 8,30% | Tháng 09 | 6,24% |
| Tháng 04 | 6,37% | Tháng 10 | 6,56% |
| Tháng 05 | 7,24% | Tháng 11 | 7,40% |
| Tháng 06 | 7,49% | Tháng 12 | 8,40% |

---

## 
## 7. Hệ thống Dashboard phân tích

Dự án xây dựng hệ thống gồm **7 dashboard trên Tableau Public**, tập trung phân tích hiệu quả kinh doanh bán lẻ trên các khía cạnh: doanh thu, lợi nhuận, sản phẩm, khách hàng và tính mùa vụ.

**Công cụ:** Tableau Public

**Thời gian dữ liệu:** 2022–2024 (tùy phạm vi hiển thị của từng dashboard).

**[Xem toàn bộ Dashboard trên Tableau Public](https://public.tableau.com/views/25-26_I-DV-105-BaoCaoTongKet_17971486635880/Overview?:language=en-US&:sid=&:redirect=auth&:display_count=n&:origin=viz_share_link)

### 7.1. Sales Overview – Tổng quan kinh doanh

Dashboard cung cấp góc nhìn tổng thể về tình hình kinh doanh, giúp theo dõi các chỉ số chính và đánh giá cơ cấu doanh thu.

**Các nội dung phân tích:**
- **KPI tổng quan:** Tổng doanh thu, tổng lợi nhuận, số lượng khách hàng và tổng số đơn hàng.
- **Doanh thu và lợi nhuận theo thời gian:** Theo dõi biến động hai chỉ số qua các giai đoạn.
- **Cơ cấu doanh thu theo phân khúc khách hàng:** So sánh mức đóng góp doanh thu giữa các phân khúc.
- **Cơ cấu doanh thu theo nhóm hàng:** Xác định nhóm hàng có đóng góp lớn trong tổng doanh thu.
- **Cơ cấu doanh thu theo mặt hàng:** Phân tích mức đóng góp của từng sản phẩm.

**Bộ lọc:** Năm, tháng, phân khúc khách hàng và nhóm hàng.

### 7.2. Product Analytic – Phân tích hiệu quả sản phẩm (Product1)

Dashboard tập trung đánh giá hiệu quả kinh doanh của sản phẩm thông qua mối quan hệ giữa doanh thu, lợi nhuận và cơ cấu đóng góp.

**Các chỉ số tổng quan:**
- Tổng doanh thu.
- Tổng lợi nhuận.
- Tổng số đơn hàng.
- Tỷ suất lợi nhuận.

**Các nội dung phân tích:**
- **Scatter Plot:** Thể hiện mối quan hệ giữa doanh thu và lợi nhuận, hỗ trợ nhận diện nhóm hoặc mặt hàng có hiệu quả kinh doanh nổi bật.
- **Price Range Histogram:** Phân tích phân bố doanh thu theo các khoảng đơn giá.
- **Pareto Analysis:** Đánh giá mức đóng góp của các nhóm hàng và tỷ trọng lũy kế, hỗ trợ nhận diện những nhóm hàng đóng góp chính.

**Bộ lọc:** Thời gian đặt hàng, nhóm/mặt hàng và đơn giá.

### 7.3. Product Analytic – Cơ cấu và xu hướng nhóm hàng (Product2)

Dashboard tập trung phân tích cơ cấu doanh thu giữa các nhóm hàng và sự thay đổi hiệu quả kinh doanh theo thời gian.

**Các nội dung phân tích:**
- **Treemap:** Trực quan hóa tỷ trọng đóng góp của từng nhóm hàng trong tổng doanh thu.
- **Xu hướng doanh thu theo thời gian:** Theo dõi biến động doanh thu của các nhóm hàng hoặc mặt hàng qua các giai đoạn.
- **So sánh nhóm hàng:** Hỗ trợ nhận diện nhóm hàng có đóng góp nổi bật và sự khác biệt trong cơ cấu kinh doanh.

Dashboard cho phép thay đổi chỉ số phân tích giữa doanh thu và lợi nhuận để quan sát hiệu quả theo nhiều góc độ.

**Bộ lọc:** Năm, quý, phân khúc khách hàng, đơn giá và nhóm/mặt hàng.

### 7.4. Customer Profile – Phân tích khách hàng

Dashboard cung cấp góc nhìn về quy mô, hành vi mua sắm, mức độ đóng góp và giá trị khách hàng.

**Các chỉ số tổng quan:**
- Số lượng khách hàng.
- Tổng số phân khúc khách hàng.
- Số đơn hàng trung bình trên mỗi khách hàng.
- Tổng chi tiêu trung bình trên mỗi khách hàng.

**Các nội dung phân tích:**
- **Đóng góp doanh thu theo phân khúc:** So sánh doanh thu và tỷ trọng đóng góp của từng phân khúc khách hàng.
- **Mức độ đa dạng sản phẩm:** Phân tích số lượng sản phẩm khách hàng mua theo từng phân khúc.
- **Xu hướng tăng trưởng khách hàng:** Theo dõi sự thay đổi số lượng khách hàng qua các giai đoạn.
- **Tần suất mua hàng:** Phân tích mức độ thường xuyên trong hành vi mua sắm.
- **Tình trạng tương tác:** Quan sát tình trạng hoạt động của khách hàng.
- **Phân khúc giá trị khách hàng (RFM):** Phân loại khách hàng thành các nhóm giá trị như VIP Kim Cương, Khách Hàng Thân Thiết, Chi Tiêu Mạnh, Khách Tiềm Năng và Nguy Cơ Rời Bỏ.

**Bộ lọc:** Phân khúc khách hàng, năm và tháng.

### 7.5. Product Analytic – Phân tích mua kèm (Product3)

Dashboard hỗ trợ phân tích mối liên hệ giữa các mặt hàng được mua trong cùng một đơn hàng, từ đó tìm ra cơ hội bán chéo (Cross-selling).

**Các nội dung phân tích:**
- **Lựa chọn nhóm hàng:** Cho phép chọn Nhóm hàng 1 và Nhóm hàng 2 để thực hiện so sánh.
- **Heat Map:** Xây dựng ma trận thể hiện số đơn hàng có chứa đồng thời các mặt hàng thuộc hai nhóm hàng được lựa chọn.
- **Top sản phẩm nên mời chào:** Xếp hạng các mặt hàng theo tỷ lệ mua chung nhằm gợi ý những sản phẩm có tiềm năng bán kèm.
- **Mặt hàng hiển thị:** Cho phép xác định mặt hàng cụ thể được sử dụng trong quá trình phân tích.

Kết quả phản ánh mối liên hệ mua chung giữa các mặt hàng, có thể được sử dụng làm cơ sở tham khảo khi xây dựng chiến lược bán chéo.

### 7.6. Sales Seasonality 1 – Phân tích mùa vụ kinh doanh (Seasonality1)

Dashboard phân tích biến động doanh thu theo tháng, năm và ca làm việc nhằm nhận diện các giai đoạn có hoạt động kinh doanh nổi bật.

**Các nội dung phân tích:**
- **Tổng doanh thu theo tháng:** So sánh doanh thu giữa 12 tháng trong năm.
- **Doanh thu trung bình theo ca:** Đánh giá mức doanh thu trung bình giữa các ca làm việc.
- **Doanh thu và lợi nhuận theo tháng:** Theo dõi sự biến động của hai chỉ số theo từng tháng.
- **Doanh thu từng tháng qua các năm:** Sử dụng bảng đối chiếu tháng và năm để so sánh hiệu quả kinh doanh.
- **Cơ cấu doanh thu qua các năm:** Quan sát tỷ trọng đóng góp doanh thu giữa các năm.

**Bộ lọc:** Ca làm việc, phân khúc khách hàng, tháng, mặt hàng và nhóm hàng.

### 7.7. Sales Seasonality 2 – Phân tích thời điểm mua hàng (Seasonality2)

Dashboard đi sâu vào hành vi mua sắm theo ngày trong tuần, khung giờ và từng nhóm hàng theo tháng.

**Các nội dung phân tích:**
- **Doanh thu trung bình theo ngày trong tuần:** So sánh mức doanh thu trung bình từ thứ Hai đến Chủ nhật.
- **Doanh thu theo khung giờ:** Phân tích doanh thu theo các khung giờ trong ngày và ngày trong tuần.
- **Doanh thu trung bình của từng nhóm hàng theo tháng:** Sử dụng biểu đồ phân tách theo nhóm hàng để theo dõi sự thay đổi doanh thu qua 12 tháng.

**Bộ lọc:** Ca làm việc, phân khúc khách hàng, tháng, mặt hàng và nhóm hàng.


## 📈 8. Đề xuất kinh doanh

### 8.1 Tăng tỷ lệ quay lại & Nuôi dưỡng phân khúc khách hàng
- **Chuyển đổi nhóm One-time (59,41%):** Triển khai chuỗi chăm sóc CRM tự động (Email/SMS nhắc nhở, voucher quay lại sau 45–90 ngày) cá nhân hóa theo nhóm hàng khách đã mua ở đơn đầu tiên.
- **Chiến lược theo tầng phân khúc:** Duy trì quyền lợi VIP/ưu tiên cho nhóm `A1`, `A3`; dùng combo và gợi ý sản phẩm để nâng tần suất nhóm tiềm năng `B1`, `B3`, `A2`; chạy chiến dịch tái kích hoạt cho nhóm `C1–C3` có nguy cơ rời bỏ.

### 8.2 Tối ưu danh mục sản phẩm & Bán chéo (Cross-sell / Bundling)
- **Bảo vệ chuỗi cung ứng nhóm chủ lực:** Đảm bảo tồn kho cho `AKM`, `ATM`, `QTT` trước mùa cao điểm; đồng thời rà soát cắt giảm các SKU đuôi kém hiệu quả và kiểm soát COGS các nhóm biên lợi nhuận thấp.
- **Triển khai Combo & Gợi ý mua kèm:** Tận dụng dữ liệu Market Basket để cấu hình gợi ý tự động tại giỏ hàng (ví dụ khi khách chọn `AKM001`, gợi ý mua kèm `AKM002` hoặc `DLM002`/phụ kiện với ưu đãi nhẹ), đồng thời đào tạo nhân viên mời chào phụ kiện tại quầy thu ngân.

### 8.3 Cân bằng mùa vụ & Tối ưu vận hành theo khung giờ
- **Giảm lệch mùa:** Đẩy mạnh nhóm sản phẩm mặc quanh năm (`Áo Thun` 15,52%, `Áo Polo` 12,03%) và hàng mùa hè (`Quần Short`) vào Quý 2–Quý 3 để bù đắp khoảng trống doanh thu ngoài mùa áo khoác.
- **Phân bổ ngân sách & nhân sự theo giờ vàng:** Tập trung ngân sách quảng cáo và tăng cường nhân sự xử lý đơn/CSKH vào **cuối tuần (đặc biệt Thứ 7)** và **Ca tối (18:00–19:00)**.

---


## 🤗 9. Bài học

### 9.1 Kỹ năng & Kinh nghiệm rút ra
- **Data Engineering & Modeling:** Áp dụng kiến trúc Medallion (`Raw → Bronze → Silver → Gold`), thiết kế Star Schema với 2 mức grain (`FACT_ORDERS`, `FACT_ORDER_ITEMS`) để tránh double-count và bảo vệ thông tin cá nhân (PII).
- **Data Quality & SQL Analytics (DuckDB):** Viết pipeline SQL kiểm tra toàn vẹn PK/FK, orphan records, đối soát số liệu giữa Silver và Gold, cũng như sử dụng CTE, `LAG()`, `RANK()` và window functions để tính MoM, YoY và Pareto.
- **Business & Data Storytelling:** Chuyển hóa số liệu thô (1,51 triệu dòng) thành insight định lượng và đề xuất hành động cụ thể về retention, bundling và vận hành theo mùa vụ.

### 9.2 Công cụ sử dụng
- **Data Processing:** Python, Pandas, PyArrow, Jupyter Notebook.
- **Data Storage:** Parquet, DuckDB.
- **Data Modeling & Analytics:** SQL, Star Schema, Medallion Architecture, Data Quality Gate.
- **Data Visualization:** Tableau.
- **Pipeline Orchestration:** Python (`run_pipeline.py`, `run_sql.py`).
- **Version Control:** Git, GitHub.


**Tác giả:** Minh · [GitHub](https://www.google.com/search?q=https%3A%2F%2Fgithub.com%2FMinh-spi) · [LinkedIn](https://www.google.com/search?q=https%3A%2F%2Flinkedin.com%2Fin%2Fminh-nguyenvan%2F)
