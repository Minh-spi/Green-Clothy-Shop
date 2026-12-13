
from pathlib import Path
import subprocess
import sys


# ============================================================
# 1. PROJECT CONFIGURATION
# ============================================================

PROJECT_ROOT = Path(__file__).resolve().parent

BRONZE_PATH = (
    PROJECT_ROOT
    / "02.bronze"
    / "bronze_data.parquet"
)

SILVER_SCRIPT = (
    PROJECT_ROOT
    / "03.silver"
    / "run_silver.py"
)

GOLD_SCRIPT = (
    PROJECT_ROOT
    / "run_sql.py"
)


# ============================================================
# 2. CHECK REQUIRED FILES
# ============================================================

def check_required_files():

    print("\n" + "=" * 65)
    print("STEP 1: CHECK REQUIRED FILES")
    print("=" * 65)

    required_files = [
        BRONZE_PATH,
        SILVER_SCRIPT,
        GOLD_SCRIPT,
    ]

    for file_path in required_files:

        if not file_path.exists():
            raise FileNotFoundError(
                f"Required file not found: {file_path}"
            )

        print(f"[PASS] {file_path.relative_to(PROJECT_ROOT)}")


# ============================================================
# 3. RUN PYTHON SCRIPT
# ============================================================

def run_script(script_path, step_name):

    print("\n" + "=" * 65)
    print(f"RUNNING: {step_name}")
    print("=" * 65)

    result = subprocess.run(
        [sys.executable, str(script_path)],
        cwd=PROJECT_ROOT,
        check=False,
    )

    if result.returncode != 0:
        raise RuntimeError(
            f"{step_name} failed with exit code "
            f"{result.returncode}"
        )

    print(f"\n[SUCCESS] {step_name}")


# ============================================================
# 4. MAIN PIPELINE
# ============================================================

def main():

    print("=" * 65)
    print("GREEN SHOP - FULL DATA PIPELINE")
    print("=" * 65)

    print(f"Project root: {PROJECT_ROOT}")

    try:

        # Step 1: Check prerequisites
        check_required_files()

        # Step 2: Bronze -> Silver
        run_script(
            SILVER_SCRIPT,
            "BRONZE TO SILVER"
        )

        # Step 3: Silver -> Gold
        run_script(
            GOLD_SCRIPT,
            "SILVER TO GOLD"
        )

        print("\n" + "=" * 65)
        print("FULL PIPELINE COMPLETED SUCCESSFULLY")
        print("=" * 65)

        print("[SUCCESS] Bronze source verified.")
        print("[SUCCESS] Silver transformation completed.")
        print("[SUCCESS] Gold Star Schema built.")
        print("[SUCCESS] Schema validation passed.")
        print("[SUCCESS] Quality Gate passed.")
        print("[SUCCESS] Analytics modules completed.")

    except Exception as error:

        print("\n" + "=" * 65)
        print("FULL PIPELINE FAILED")
        print("=" * 65)

        print(f"Reason: {error}")

        raise


# ============================================================
# 5. ENTRY POINT
# ============================================================

if __name__ == "__main__":
    main()
