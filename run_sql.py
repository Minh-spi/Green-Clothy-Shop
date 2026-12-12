
from pathlib import Path
import os
import duckdb


# ============================================
# 1. PROJECT CONFIGURATION
# ============================================

PROJECT_ROOT = Path(__file__).resolve().parent

GOLD_DIR = PROJECT_ROOT / "04.gold"
DB_PATH = GOLD_DIR / "green_shop.duckdb"

SQL_FILES = [
    "01_build_star_schema.sql",
    "02_data_validation.sql",
    "03_sales_analytics.sql",
    "04_customer_analytics.sql",
    "05_product_analytics.sql",
    "06_seasonality_analytics.sql",
]

# Đảm bảo các đường dẫn tương đối trong SQL
# được tính từ thư mục gốc dự án.
os.chdir(PROJECT_ROOT)


# ============================================
# 2. RESET GOLD TABLES
# ============================================

def reset_gold_tables(con):
    tables = [
        "FACT_ORDER_ITEMS",
        "FACT_ORDERS",
        "DIM_PRODUCTS",
        "DIM_CUSTOMERS_PRIVATE",
        "DIM_CATEGORIES",
        "DIM_SEGMENTS",
    ]

    print("\n[RESET] Removing previous Gold tables...")

    for table in tables:
        con.execute(f"DROP TABLE IF EXISTS {table}")

    print("[RESET] Completed.")


# ============================================
# 3. EXECUTE SQL FILE
# ============================================

def execute_sql_file(con, filename):
    file_path = GOLD_DIR / filename

    if not file_path.exists():
        raise FileNotFoundError(
            f"SQL file not found: {file_path}"
        )

    print(f"\n{'=' * 60}")
    print(f"RUNNING: {filename}")
    print("=" * 60)

    sql_content = file_path.read_text(encoding="utf-8")

    # Tách từng câu SQL bằng dấu chấm phẩy.
    statements = [
        statement.strip()
        for statement in sql_content.split(";")
        if statement.strip()
    ]

    query_count = 0

    for statement in statements:
        # Bỏ qua các đoạn chỉ chứa comment.
        non_comment_lines = [
            line for line in statement.splitlines()
            if line.strip() and not line.strip().startswith("--")
        ]

        if not non_comment_lines:
            continue

        query_count += 1

        try:
            result = con.execute(statement)

            # In kết quả nếu câu lệnh trả về bảng dữ liệu.
            if result.description is not None:
                df = result.fetchdf()

                print(f"\nQuery {query_count}:")
                print(f"Rows returned: {len(df)}")

                if not df.empty:
                    print(df.head(20).to_string(index=False))

                    if len(df) > 20:
                        print("... (showing first 20 rows)")

        except Exception as error:
            print(f"\n[ERROR] File: {filename}")
            print(f"[ERROR] Query number: {query_count}")
            raise error

    print(f"\n[COMPLETED] {filename}")
    print(f"Total statements executed: {query_count}")


# ============================================
# 4. MAIN PIPELINE
# ============================================

def main():
    print("=" * 60)
    print("GREEN SHOP - DUCKDB SQL PIPELINE")
    print("=" * 60)

    print(f"Project root: {PROJECT_ROOT}")
    print(f"Database: {DB_PATH}")

    GOLD_DIR.mkdir(parents=True, exist_ok=True)

    con = duckdb.connect(str(DB_PATH))

    try:
        # Reset previous Gold tables.
        reset_gold_tables(con)

        # Execute SQL files in sequence.
        for filename in SQL_FILES:
            execute_sql_file(con, filename)

        print("\n" + "=" * 60)
        print("PIPELINE COMPLETED SUCCESSFULLY")
        print("=" * 60)

    except Exception as error:
        print("\n" + "=" * 60)
        print("PIPELINE FAILED")
        print("=" * 60)
        print(error)
        raise

    finally:
        con.close()


if __name__ == "__main__":
    main()
