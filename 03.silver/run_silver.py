
from pathlib import Path

import pandas as pd


# ============================================================
# 1. PROJECT CONFIGURATION
# ============================================================

PROJECT_ROOT = Path(__file__).resolve().parent.parent

BRONZE_PATH = (
    PROJECT_ROOT
    / "02.bronze"
    / "bronze_data.parquet"
)

SILVER_PATH = (
    PROJECT_ROOT
    / "03.silver"
    / "silver_data.parquet"
)


# ============================================================
# 2. LOAD BRONZE DATA
# ============================================================

def load_bronze():

    print("\n" + "=" * 60)
    print("STEP 1: LOAD BRONZE DATA")
    print("=" * 60)

    if not BRONZE_PATH.exists():
        raise FileNotFoundError(
            f"Bronze file not found: {BRONZE_PATH}"
        )

    df = pd.read_parquet(BRONZE_PATH)

    print(f"Bronze shape: {df.shape}")
    print("Bronze data loaded successfully.")

    return df


# ============================================================
# 3. REMOVE FULLY EMPTY COLUMNS
# ============================================================

def remove_empty_columns(df):

    print("\n" + "=" * 60)
    print("STEP 2: REMOVE FULLY EMPTY COLUMNS")
    print("=" * 60)

    empty_cols = df.columns[
        df.isna().all()
    ].tolist()

    print("Empty columns:", empty_cols)

    df = df.drop(columns=empty_cols)

    print(f"Shape after cleaning: {df.shape}")

    return df


# ============================================================
# 4. CONVERT DATETIME
# ============================================================

def convert_datetime(df):

    print("\n" + "=" * 60)
    print("STEP 3: CONVERT DATETIME")
    print("=" * 60)

    datetime_col = "Thời gian tạo đơn"

    if datetime_col not in df.columns:
        raise KeyError(
            f"Required column not found: {datetime_col}"
        )

    df[datetime_col] = pd.to_datetime(
        df[datetime_col],
        format="%m/%d/%y %H:%M:%S",
        errors="raise"
    )

    print(
        f"{datetime_col}: "
        f"{df[datetime_col].dtype}"
    )

    return df


# ============================================================
# 5. NORMALIZE MONTH
# ============================================================

def normalize_month(df):

    print("\n" + "=" * 60)
    print("STEP 4: NORMALIZE MONTH")
    print("=" * 60)

    month_col = "Tháng"

    if month_col not in df.columns:
        raise KeyError(
            f"Required column not found: {month_col}"
        )

    df[month_col] = (
        df[month_col]
        .astype("string")
        .str.extract(r"(\d+)", expand=False)
        .astype("Int64")
    )

    print(f"Month dtype: {df[month_col].dtype}")

    print(
        "Month values:",
        sorted(df[month_col].dropna().unique())
    )

    return df


# ============================================================
# 6. CONVERT IDENTIFIER COLUMNS
# ============================================================

def convert_identifiers(df):

    print("\n" + "=" * 60)
    print("STEP 5: CONVERT IDENTIFIERS")
    print("=" * 60)

    id_cols = [
        "Mã khách hàng",
        "Mã mặt hàng",
        "Mã nhóm hàng",
        "Mã Pkkh",
        "Mã đơn hàng",
    ]

    missing_cols = [
        col for col in id_cols
        if col not in df.columns
    ]

    if missing_cols:
        raise KeyError(
            f"Identifier columns not found: {missing_cols}"
        )

    for col in id_cols:
        df[col] = df[col].astype("string")

    print("Identifier columns converted to string.")

    return df


# ============================================================
# 7. PRIVACY PROTECTION
# ============================================================

def protect_customer_privacy(df):

    print("\n" + "=" * 60)
    print("STEP 6: CUSTOMER DATA PRIVACY")
    print("=" * 60)

    private_col = "Tên khách hàng"

    if private_col in df.columns:
        df = df.drop(columns=[private_col])

        print(
            "Removed personal customer-name column."
        )
    else:
        print(
            "No customer-name column found."
        )

    return df


# ============================================================
# 8. DATA QUALITY REPORT
# ============================================================

def generate_quality_report(df):

    print("\n" + "=" * 60)
    print("STEP 7: DATA QUALITY REPORT")
    print("=" * 60)

    quality_report = pd.DataFrame({
        "Data Type": df.dtypes.astype(str),
        "Missing Values": df.isna().sum(),
        "Missing (%)": (
            df.isna().mean() * 100
        ).round(2),
        "Unique Values": df.nunique(),
    })

    print(quality_report.to_string())

    print("\nQuality report generated.")

    return quality_report


# ============================================================
# 9. SAVE SILVER DATA
# ============================================================

def save_silver(df):

    print("\n" + "=" * 60)
    print("STEP 8: SAVE SILVER DATA")
    print("=" * 60)

    SILVER_PATH.parent.mkdir(
        parents=True,
        exist_ok=True
    )

    df.to_parquet(
        SILVER_PATH,
        engine="pyarrow",
        index=False
    )

    print(f"Silver data saved: {SILVER_PATH}")
    print(f"Final shape: {df.shape}")

    memory_mb = (
        df.memory_usage(deep=True).sum()
        / 1024**2
    )

    print(f"Memory usage: {memory_mb:.2f} MB")


# ============================================================
# 10. MAIN SILVER PIPELINE
# ============================================================

def main():

    print("=" * 60)
    print("GREEN SHOP - SILVER DATA PIPELINE")
    print("=" * 60)

    print(f"Project root: {PROJECT_ROOT}")
    print(f"Bronze path: {BRONZE_PATH}")
    print(f"Silver path: {SILVER_PATH}")

    try:

        # Step 1: Load Bronze
        df = load_bronze()

        # Step 2: Remove fully empty columns
        df = remove_empty_columns(df)

        # Step 3: Convert datetime
        df = convert_datetime(df)

        # Step 4: Normalize month
        df = normalize_month(df)

        # Step 5: Convert identifiers
        df = convert_identifiers(df)

        # Step 6: Protect customer privacy
        df = protect_customer_privacy(df)

        # Step 7: Generate quality report
        generate_quality_report(df)

        # Step 8: Save Silver
        save_silver(df)

        print("\n" + "=" * 60)
        print("SILVER PIPELINE COMPLETED SUCCESSFULLY")
        print("=" * 60)

    except Exception as error:

        print("\n" + "=" * 60)
        print("SILVER PIPELINE FAILED")
        print("=" * 60)

        print(f"Reason: {error}")

        raise


# ============================================================
# 11. ENTRY POINT
# ============================================================

if __name__ == "__main__":
    main()
