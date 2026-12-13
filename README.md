# 👕 Phân tích hiệu quả kinh doanh và hành vi khách hàng của cửa hàng thời trang Green Shop (DV-105)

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

**Green Shop** là dự án phân tích dữ liệu bán lẻ & thương mại điện tử ngành thời trang (học phần Trực quan hóa dữ liệu – DV-105), sử dụng dữ liệu giao dịch thực tế trong giai đoạn **2022–2024**. Danh mục sản phẩm gồm 50 mặt hàng thuộc 10 nhóm hàng (từ Áo Khoác Nam, Áo Thun, Quần Thể Thao, Áo Polo, Quần Short Nam đến Phụ kiện và Đồ lót), phục vụ 9 phân khúc khách hàng (`A1–A3`, `B1–B3`, `C1–C3`).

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

- **Bronze (`02.bronze/`):** Đọc CSV nguồn (loại bỏ cột tên khách hàng từ sớm để bảo vệ PII), kiểm tra NULL, trùng lặp `(order_id, product_id)`, giá trị âm/bất thường và xuất `bronze_data.parquet` cùng `01_EDA_Report.xlsx`.
- **Silver (`03.silver/`):** Xóa cột `Box` (thiếu 100% dữ liệu), ép kiểu `Thời gian tạo đơn` sang `datetime`, chuẩn hóa `Tháng` thành số nguyên `1–12`, giữ toàn bộ mã định danh ở dạng chuỗi và lưu `silver_data.parquet`.
- **Gold (`04.gold/`):** Xây dựng Star Schema trên DuckDB gồm 4 bảng Dimension và 2 bảng Fact (chi tiết tại [04.gold/data\_model.md](https://www.google.com/search?q=04.gold%2Fdata_model.md)).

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
| [01\_build\_star\_schema.sql](https://www.google.com/search?q=04.gold%2F01_build_star_schema.sql) | Tạo 4 bảng Dimension và 2 bảng Fact từ `silver_data.parquet` |
| [02\_data\_validation.sql](https://www.google.com/search?q=04.gold%2F02_data_validation.sql) | Kiểm tra row count, PK NULL/duplicate, FK orphan, grain Fact & đối soát Silver–Gold |
| [03\_sales\_analytics.sql](https://www.google.com/search?q=04.gold%2F03_sales_analytics.sql) | KPI tổng quan, tăng trưởng MoM, hiệu suất theo thứ, phân khúc giá trị đơn |
| [04\_customer\_analytics.sql](https://www.google.com/search?q=04.gold%2F04_customer_analytics.sql) | Tỷ lệ mua lại, tần suất mua hàng, hiệu suất theo phân khúc, Top 20 & Pareto khách hàng |
| [05\_product\_analytics.sql](https://www.google.com/search?q=04.gold%2F05_product_analytics.sql) | Doanh thu, giá vốn, biên lợi nhuận ước tính theo nhóm hàng & SKU, Pareto sản phẩm |
| [06\_seasonality\_analytics.sql](https://www.google.com/search?q=04.gold%2F06_seasonality_analytics.sql) | Xu hướng theo năm/tháng, tăng trưởng MoM & YoY cùng tháng, mùa vụ theo thứ & ngày |

### 4.2 Nguyên tắc tính toán & Kiểm định chất lượng

Hai bảng Fact được tách theo đúng grain để tránh sai số **double-count** khi tổng hợp:

- **`FACT_ORDERS` (1 dòng / đơn hàng):** Dùng để tính tổng doanh thu, tổng lợi nhuận, số đơn hàng, AOV, phân tích khách hàng và xu hướng thời gian.
- **`FACT_ORDER_ITEMS` (1 dòng / cặp đơn hàng – sản phẩm):** Dùng để tính số lượng bán, doanh thu và biên lợi nhuận ở cấp độ sản phẩm / nhóm hàng (`quantity * unit_price`, `quantity * (unit_price - unit_cost)`).
- **Kết quả kiểm định (`02_data_validation.sql`):** 0 khóa chính NULL, 0 khóa chính trùng, 0 bản ghi mồ côi ở tất cả 5 quan hệ FK, 0 cặp `(order_id, product_id)` trùng lặp, và các chỉ tiêu tổng (số dòng, số đơn, doanh thu, lợi nhuận, số lượng) khớp hoàn toàn giữa Silver và Gold.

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
        SUM(quantity * unit_price) AS total_revenue
    FROM FACT_ORDER_ITEMS
    GROUP BY product_id
)
SELECT
    p.product_id,
    p.product_name,
    c.category_name,
    pr.total_revenue,
    pr.total_revenue * 100.0 / SUM(pr.total_revenue) OVER () AS revenue_share,
    SUM(pr.total_revenue) OVER (
        ORDER BY pr.total_revenue DESC
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) * 100.0 / SUM(pr.total_revenue) OVER () AS cumulative_revenue_share
FROM product_revenue pr
JOIN DIM_PRODUCTS p ON pr.product_id = p.product_id
JOIN DIM_CATEGORIES c ON p.category_id = c.category_id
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

## 📊 7. Hệ thống dashboard phân tích

Workbook Tableau được lưu tại [dashboards/\[25-26\_I\] - \[DV-105\] - BaoCaoTongKet.twbx](https://www.google.com/search?q=dashboards%2F%255B25-26_I%255D%2520-%2520%255BDV-105%255D%2520-%2520BaoCaoTongKet.twbx) với 4 nhóm dashboard:

### Dashboard 1 — Sales Overview (Tổng quan kinh doanh)
> *[CHÈN ẢNH PREVIEW DASHBOARD 1 TẠI ĐÂY]*

- **Tác dụng:** Theo dõi sức khỏe kinh doanh tổng thể qua 6 KPI cốt lõi (Total Revenue, Total Profit, Total Orders, Units Sold, AOV, Profit Margin), xu hướng theo thời gian, hiệu suất theo nhóm hàng và phân phối giá trị đơn hàng.
- **Link Tableau Public:** `[CHÈN LINK TẠI ĐÂY]`

### Dashboard 2 — Customer Analytics (Phân tích khách hàng)
> *[CHÈN ẢNH PREVIEW DASHBOARD 2 TẠI ĐÂY]*

- **Tác dụng:** Đánh giá cơ cấu 9 phân khúc khách hàng, so sánh nhóm mua một lần với khách quay lại, phân phối tần suất mua hàng và mức độ đóng góp doanh thu theo khách hàng.
- **Link Tableau Public:** `[CHÈN LINK TẠI ĐÂY]`

### Dashboard 3 — Product Analytics (Phân tích sản phẩm)
> *[CHÈN ẢNH PREVIEW DASHBOARD 3 TẠI ĐÂY]*

- **Tác dụng:** Phân tích Pareto 80/20 lợi nhuận theo nhóm hàng, ma trận tương quan Doanh thu – Lợi nhuận, phân bố lợi nhuận theo khoảng giá, Treemap tỷ trọng sản phẩm và ma trận mua kèm (Market Basket).
- **Link Tableau Public:** `[CHÈN LINK TẠI ĐÂY]`

### Dashboard 4 — Sales Seasonality (Phân tích mùa vụ)
> *[CHÈN ẢNH PREVIEW DASHBOARD 4 TẠI ĐÂY]*

- **Tác dụng:** Nhận diện đỉnh/đáy doanh thu theo tháng, tăng trưởng MoM, so sánh cùng tháng giữa các năm (YoY), hiệu suất theo thứ trong tuần và khung giờ trong ngày.
- **Link Tableau Public:** `[CHÈN LINK TẠI ĐÂY]`

---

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


## 🤗 9. Bài học, kỹ năng & Hướng dẫn tái chạy

### 9.1 Kỹ năng & Kinh nghiệm rút ra
- **Data Engineering & Modeling:** Áp dụng kiến trúc Medallion (`Raw → Bronze → Silver → Gold`), thiết kế Star Schema với 2 mức grain (`FACT_ORDERS`, `FACT_ORDER_ITEMS`) để tránh double-count và bảo vệ thông tin cá nhân (PII).
- **Data Quality & SQL Analytics (DuckDB):** Viết pipeline SQL kiểm tra toàn vẹn PK/FK, orphan records, đối soát số liệu giữa Silver và Gold, cũng như sử dụng CTE, `LAG()`, `RANK()` và window functions để tính MoM, YoY và Pareto.
- **Business & Data Storytelling:** Chuyển hóa số liệu thô (1,51 triệu dòng) thành insight định lượng và đề xuất hành động cụ thể về retention, bundling và vận hành theo mùa vụ.

### 9.2 Công nghệ & Cấu trúc Repository

- **Công nghệ:** Python (Pandas, PyArrow, Matplotlib, Seaborn), DuckDB, SQL, Jupyter Notebook, Tableau, Git LFS.
- **Cấu trúc thư mục thực tế:**

```text
Green-Shop-Clothes/
├── 01.raw/                     # Dữ liệu CSV gốc (Git LFS)
├── 02.bronze/                  # 01_EDA.ipynb, 01_EDA_Report.xlsx, bronze_data.parquet
├── 03.silver/                  # 02_Cleaning.ipynb, silver_data.parquet
├── 04.gold/                    # 01–06 SQL scripts, data_model.md, green_shop.duckdb
├── dashboards/                 # Tableau Workbook (.twbx)
├── template/                   # Template đầu vào & phân khúc
├── Market_Basket_Analysis.xlsx # Kết quả phân tích giỏ hàng
├── Matrix_Tong_Hop_Full.xlsx   # Ma trận tổng hợp sản phẩm mua kèm
├── Báo cáo DV105 - Google Tài liệu.pdf
├── run_sql.py                  # Script chạy toàn bộ SQL Gold layer
├── check_database.py           # Script kiểm tra số bảng và số dòng DuckDB
├── requirements.txt
└── README.md
```


---

**Tác giả:** Minh · [GitHub](https://www.google.com/search?q=https%3A%2F%2Fgithub.com%2FMinh-spi) · [LinkedIn](https://www.google.com/search?q=https%3A%2F%2Flinkedin.com%2Fin%2Fminh-nguyenvan%2F)
