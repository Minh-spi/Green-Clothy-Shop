
from pathlib import Path
import os

import duckdb
import sqlparse


# ============================================================
# 1. PROJECT CONFIGURATION
# ============================================================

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

QUALITY_GATE_FILE = "02_data_validation.sql"

os.chdir(PROJECT_ROOT)


# ============================================================
# 2. EXPECTED GOLD SCHEMA
# ============================================================

EXPECTED_SCHEMA = {
    "DIM_SEGMENTS": {
        "segment_id": "VARCHAR",
        "segment_description": "VARCHAR",
    },

    "DIM_CATEGORIES": {
        "category_id": "VARCHAR",
        "category_name": "VARCHAR",
    },

    "DIM_CUSTOMERS_PRIVATE": {
        "customer_id": "VARCHAR",
        "segment_id": "VARCHAR",
    },

    "DIM_PRODUCTS": {
        "product_id": "VARCHAR",
        "product_name": "VARCHAR",
        "category_id": "VARCHAR",
    },

    "FACT_ORDER_ITEMS": {
        "order_id": "VARCHAR",
        "product_id": "VARCHAR",
        "quantity": "BIGINT",
        "unit_price": "DECIMAL(18,2)",
        "unit_cost": "DECIMAL(18,2)",
        "line_revenue": "DECIMAL(18,2)",
        "line_profit": "DECIMAL(18,2)",
    },

    "FACT_ORDERS": {
        "order_id": "VARCHAR",
        "customer_id": "VARCHAR",
        "order_datetime": "TIMESTAMP",
        "order_revenue": "DECIMAL(18,2)",
        "order_profit": "DECIMAL(18,2)",
        "order_units": "BIGINT",
        "distinct_products": "BIGINT",
    },
}


# ============================================================
# 3. SQL EXECUTION
# ============================================================

def execute_sql_file(con, filename):
    file_path = GOLD_DIR / filename

    if not file_path.exists():
        raise FileNotFoundError(
            f"SQL file not found: {file_path}"
        )

    print("\n" + "=" * 65)
    print(f"RUNNING: {filename}")
    print("=" * 65)

    sql_content = file_path.read_text(encoding="utf-8")

    statements = sqlparse.split(sql_content)

    query_count = 0
    results = []

    for statement in statements:

        # Remove SQL comments before execution.
        statement = sqlparse.format(
            statement,
            strip_comments=True
        ).strip()

        if not statement:
            continue

        query_count += 1

        try:
            result = con.execute(statement)

            if result.description is not None:
                df = result.fetchdf()
                results.append(df)

                print(f"\nQuery {query_count}")
                print(f"Rows returned: {len(df)}")

                if not df.empty:
                    print(df.head(20).to_string(index=False))

                    if len(df) > 20:
                        print("... (showing first 20 rows)")

        except Exception as error:
            print(f"\n[ERROR] File: {filename}")
            print(f"[ERROR] Query: {query_count}")
            print(f"[ERROR] Details: {error}")
            raise

    print(f"\n[COMPLETED] {filename}")
    print(f"Statements executed: {query_count}")

    return results


# ============================================================
# 4. QUALITY GATE ASSERTION
# ============================================================

def run_quality_gate(con):
    print("\n" + "=" * 65)
    print("QUALITY GATE")
    print("=" * 65)

    results = execute_sql_file(
        con,
        QUALITY_GATE_FILE
    )

    if not results:
        raise RuntimeError(
            "Quality Gate did not return any result."
        )

    df = results[-1]

    required_columns = {
        "check_name",
        "actual_value",
        "status",
    }

    missing_columns = required_columns - set(df.columns)

    if missing_columns:
        raise RuntimeError(
            f"Quality Gate output is missing columns: "
            f"{missing_columns}"
        )

    if df.empty:
        raise RuntimeError(
            "Quality Gate returned an empty result."
        )

    df["status"] = (
        df["status"]
        .astype(str)
        .str.strip()
        .str.upper()
    )

    failed_checks = df[df["status"] != "PASS"]

    passed_count = (df["status"] == "PASS").sum()
    failed_count = len(failed_checks)

    print("\n" + "-" * 65)
    print("QUALITY GATE SUMMARY")
    print("-" * 65)

    print(f"Total checks : {len(df)}")
    print(f"PASS         : {passed_count}")
    print(f"FAIL         : {failed_count}")

    if failed_count > 0:
        print("\n[QUALITY GATE FAILED]")
        print(
            failed_checks.to_string(index=False)
        )

        raise RuntimeError(
            f"Quality Gate failed: {failed_count} check(s) "
            "did not pass."
        )

    print("\n[QUALITY GATE PASSED]")
    print("All checks passed.")


# ============================================================
# 5. GOLD SCHEMA VALIDATION
# ============================================================

def validate_gold_schema(con):
    print("\n" + "=" * 65)
    print("GOLD SCHEMA VALIDATION")
    print("=" * 65)

    errors = []

    for table_name, expected_columns in EXPECTED_SCHEMA.items():

        actual_columns = con.execute(
            f"DESCRIBE {table_name}"
        ).fetchall()

        actual_schema = {
            row[0]: row[1].upper()
            for row in actual_columns
        }

        print(f"\nChecking: {table_name}")

        for column_name, expected_type in expected_columns.items():

            actual_type = actual_schema.get(column_name)

            if actual_type is None:
                message = (
                    f"{table_name}.{column_name}: "
                    "column not found"
                )
                errors.append(message)
                print(f"[FAIL] {message}")
                continue

            if actual_type != expected_type:
                message = (
                    f"{table_name}.{column_name}: "
                    f"expected {expected_type}, "
                    f"got {actual_type}"
                )
                errors.append(message)
                print(f"[FAIL] {message}")
                continue

            print(
                f"[PASS] {column_name}: {actual_type}"
            )

    if errors:
        print("\n[SCHEMA VALIDATION FAILED]")

        for error in errors:
            print(f"- {error}")

        raise RuntimeError(
            f"Schema validation failed: {len(errors)} issue(s)."
        )

    print("\n[SCHEMA VALIDATION PASSED]")
    print("All expected columns and data types are correct.")


# ============================================================
# 6. MAIN PIPELINE
# ============================================================

def main():

    print("=" * 65)
    print("GREEN SHOP - DUCKDB SQL PIPELINE")
    print("=" * 65)

    print(f"Project root : {PROJECT_ROOT}")
    print(f"Database     : {DB_PATH}")

    GOLD_DIR.mkdir(
        parents=True,
        exist_ok=True
    )

    con = duckdb.connect(str(DB_PATH))

    try:

        # ----------------------------------------------------
        # BEGIN TRANSACTION
        # Previous Gold tables remain recoverable on failure.
        # ----------------------------------------------------

        print("\n[TRANSACTION] Starting...")

        con.execute("BEGIN TRANSACTION")

        # ----------------------------------------------------
        # STEP 1: BUILD STAR SCHEMA
        # ----------------------------------------------------

        execute_sql_file(
            con,
            "01_build_star_schema.sql"
        )

        # ----------------------------------------------------
        # STEP 2: VALIDATE GOLD SCHEMA
        # ----------------------------------------------------

        validate_gold_schema(con)

        # ----------------------------------------------------
        # STEP 3: RUN QUALITY GATE
        # ----------------------------------------------------

        run_quality_gate(con)

        # ----------------------------------------------------
        # STEP 4: RUN ANALYTICS MODULES
        # ----------------------------------------------------

        analytics_files = [
            filename
            for filename in SQL_FILES
            if filename not in (
                "01_build_star_schema.sql",
                QUALITY_GATE_FILE,
            )
        ]

        for filename in analytics_files:
            execute_sql_file(
                con,
                filename
            )

        # ----------------------------------------------------
        # STEP 5: COMMIT
        # ----------------------------------------------------

        con.execute("COMMIT")

        print("\n" + "=" * 65)
        print("PIPELINE COMPLETED SUCCESSFULLY")
        print("=" * 65)

        print("[SUCCESS] Gold tables updated.")
        print("[SUCCESS] Schema validation passed.")
        print("[SUCCESS] Quality Gate passed.")
        print("[SUCCESS] Analytics modules completed.")
        print("[TRANSACTION] Changes committed.")

    except Exception as error:

        print("\n" + "=" * 65)
        print("PIPELINE FAILED")
        print("=" * 65)

        print(f"Reason: {error}")

        # Roll back all changes made in this transaction.
        try:
            con.execute("ROLLBACK")
            print(
                "[ROLLBACK] Previous database state restored."
            )
        except Exception as rollback_error:
            print(
                f"[ROLLBACK ERROR] {rollback_error}"
            )

        raise

    finally:
        con.close()

        print("\n[DATABASE] Connection closed.")


# ============================================================
# 7. ENTRY POINT
# ============================================================

if __name__ == "__main__":
    main()
