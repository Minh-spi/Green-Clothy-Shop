
import duckdb
from pathlib import Path

db_path = Path("04.gold/green_shop.duckdb")

con = duckdb.connect(str(db_path), read_only=True)

# Liệt kê các bảng
tables = con.execute("""
    SHOW TABLES
""").fetchdf()

print("=== DATABASE TABLES ===")
print(tables)

# Kiểm tra cấu trúc và số dòng
for table in tables["name"]:
    count = con.execute(
        f'SELECT COUNT(*) FROM "{table}"'
    ).fetchone()[0]

    print(f"{table}: {count:,} rows")

con.close()
