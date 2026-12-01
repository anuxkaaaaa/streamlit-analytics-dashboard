"""
Logistics Analytics SDLC
Data cleaning script for 01_service_regions.csv

Expected output:
    service_regions_cleaned_python.csv

Blueprint requirements:
    - Target dimension: prod.dim_region
    - Primary key: region_code
    - Expected clean rows: 22
    - Retain placeholder region REG-99

Run:
    python clean_service_regions.py

Required packages:
    pip install pandas numpy
"""

from pathlib import Path
import pandas as pd
import numpy as np


# ------------------------------------------------------------
# 1. FILE PATHS
# ------------------------------------------------------------

INPUT_FILE = Path("01_service_regions.csv")
OUTPUT_FILE = Path("service_regions_cleaned_python.csv")
REVIEW_FILE = Path("service_regions_python_review.csv")


# ------------------------------------------------------------
# 2. LOAD THE RAW DATA
# ------------------------------------------------------------

if not INPUT_FILE.exists():
    raise FileNotFoundError(
        f"Could not find {INPUT_FILE}. "
        "Place this script in the same folder as the CSV file."
    )

df = pd.read_csv(INPUT_FILE, dtype="string", keep_default_na=False)

print("\n--- ORIGINAL DATASET ---")
print("Shape:", df.shape)
print(df.head())


# ------------------------------------------------------------
# 3. STANDARDISE COLUMN NAMES AND TEXT SPACING
# ------------------------------------------------------------

# Clean column labels (remove accidental spaces and standardise case).
df.columns = df.columns.str.strip().str.lower()

required_columns = [
    "region_code",
    "corridor_name",
    "territory_label",
    "operations_director",
]

missing_columns = [col for col in required_columns if col not in df.columns]
if missing_columns:
    raise ValueError(f"Missing required columns: {missing_columns}")

# Trim leading/trailing spaces from all text columns.
for col in required_columns:
    df[col] = df[col].astype("string").str.strip()


# ------------------------------------------------------------
# 4. STANDARDISE REGION CODES AND CORRIDOR NAMES
# ------------------------------------------------------------

df["region_code"] = df["region_code"].str.upper()

corridor_mapping = {
    "north corridor": "North Corridor",
    "west corridor": "West Corridor",
    "south corridor": "South Corridor",
    "east corridor": "East Corridor",
    "central corridor": "Central Corridor",
    "north-east": "North-East",
    "cross-border": "Cross-Border",
    "unassigned": "Unassigned",
}

df["corridor_name"] = (
    df["corridor_name"]
    .str.lower()
    .map(corridor_mapping)
    .fillna(df["corridor_name"])
)


# ------------------------------------------------------------
# 5. STANDARDISE KNOWN DIRECTOR NAME VARIATIONS
# ------------------------------------------------------------

# These mappings are inferred from duplicate region records.
# Confirm the abbreviated names with the data owner before production use.
director_mapping = {
    "S. Kulkarni": "Siddharth Kulkarni",
    "Kavitha S.": "Kavitha Subramanian",
}

df["operations_director"] = df["operations_director"].replace(
    director_mapping
)


# ------------------------------------------------------------
# 6. CONVERT PLACEHOLDER TEXT TO MISSING VALUES
# ------------------------------------------------------------

# Convert blank strings and N/A to proper missing values.
df["operations_director"] = (
    df["operations_director"]
    .replace(r"^\s*$", pd.NA, regex=True)
    .replace({"N/A": pd.NA, "NA": pd.NA, "NULL": pd.NA})
)

# Do not remove REG-99: the project blueprint requires it.
# Its corridor and territory remain "Unassigned" and "Unknown".


# ------------------------------------------------------------
# 7. REVIEW DUPLICATE REGION CODES BEFORE DEDUPLICATION
# ------------------------------------------------------------

duplicate_rows = df[
    df.duplicated(subset=["region_code"], keep=False)
].sort_values("region_code")

print("\n--- DUPLICATE REGION RECORDS ---")
if duplicate_rows.empty:
    print("No duplicate region codes found.")
else:
    print(duplicate_rows.to_string(index=False))


# ------------------------------------------------------------
# 8. VALIDATE DUPLICATE GROUPS AND CONSOLIDATE
# ------------------------------------------------------------

# Check that repeated region codes do not have conflicting corridor
# or territory values after standardisation. Stop if they do, rather
# than silently choosing one record.
for region_code, group in df.groupby("region_code", dropna=False):
    for col in ["corridor_name", "territory_label"]:
        distinct_values = group[col].dropna().unique()
        if len(distinct_values) > 1:
            raise ValueError(
                f"Conflicting {col} values for {region_code}: "
                f"{distinct_values.tolist()}. Review source records manually."
            )

# Combine duplicate rows by region_code.
# For operations_director, use the first non-missing value after alias
# standardisation. If no director is available, preserve missing as <NA>.
def first_non_missing(series):
    values = series.dropna()
    return values.iloc[0] if not values.empty else pd.NA


cleaned = (
    df.groupby("region_code", as_index=False, dropna=False)
      .agg({
          "corridor_name": first_non_missing,
          "territory_label": first_non_missing,
          "operations_director": first_non_missing,
      })
)


# ------------------------------------------------------------
# 9. SORT REGION CODES IN NUMERICAL ORDER
# ------------------------------------------------------------

cleaned["sort_number"] = (
    cleaned["region_code"]
    .str.extract(r"(\d+)", expand=False)
    .astype("int64")
)

cleaned = (
    cleaned.sort_values("sort_number")
           .drop(columns="sort_number")
           .reset_index(drop=True)
)

# Keep the exact column order required by the source structure.
cleaned = cleaned[required_columns]


# ------------------------------------------------------------
# 10. DATA QUALITY VALIDATION
# ------------------------------------------------------------

print("\n--- FINAL DATA QUALITY REPORT ---")
print("Original row count:", len(df))
print("Cleaned row count:", len(cleaned))
print("Number of columns:", len(cleaned.columns))
print("Duplicate region codes:", cleaned["region_code"].duplicated().sum())
print("\nMissing values by column:")
print(cleaned.isna().sum())

# Blueprint checks.
if len(cleaned) != 22:
    raise ValueError(
        f"Blueprint validation failed: expected 22 rows, found {len(cleaned)}."
    )

if cleaned["region_code"].duplicated().any():
    raise ValueError("Duplicate region_code values remain.")

if "REG-99" not in cleaned["region_code"].values:
    raise ValueError("Required placeholder REG-99 is missing.")

if cleaned[required_columns].isna().any().any():
    # Missing director values are allowed, but missing key/description fields
    # should be reviewed.
    allowed_missing = cleaned["operations_director"].isna()
    other_missing = cleaned[
        ["region_code", "corridor_name", "territory_label"]
    ].isna().any(axis=1)

    if other_missing.any():
        raise ValueError(
            "Missing values found in region_code, corridor_name, "
            "or territory_label. Review before using the dimension."
        )

print("\nBlueprint validation passed: 22 unique region records.")
print("REG-99 placeholder retained.")


# ------------------------------------------------------------
# 11. CREATE A DATA QUALITY REVIEW FILE
# ------------------------------------------------------------

review_rows = [
    {
        "region_code": "REG-04",
        "issue": "Duplicate region code",
        "action": (
            "Duplicate rows consolidated. S. Kulkarni mapped to "
            "Siddharth Kulkarni; confirm identity with data owner."
        ),
    },
    {
        "region_code": "REG-08",
        "issue": "Duplicate region code",
        "action": (
            "Duplicate rows consolidated. Kavitha S. mapped to "
            "Kavitha Subramanian; confirm identity with data owner."
        ),
    },
    {
        "region_code": "REG-21",
        "issue": "Missing operations_director",
        "action": "Region retained; director remains missing pending confirmation.",
    },
    {
        "region_code": "REG-99",
        "issue": "Unknown-region placeholder",
        "action": (
            "Retained as required by the project blueprint. "
            "Source value N/A converted to missing."
        ),
    },
]

review_df = pd.DataFrame(review_rows)
review_df.to_csv(REVIEW_FILE, index=False)


# ------------------------------------------------------------
# 12. EXPORT THE CLEANED DATASET
# ------------------------------------------------------------

cleaned.to_csv(OUTPUT_FILE, index=False)

print("\n--- CLEANING COMPLETED ---")
print(f"Cleaned dataset saved to: {OUTPUT_FILE.resolve()}")
print(f"Review notes saved to: {REVIEW_FILE.resolve()}")
print("\nFinal cleaned dataset:")
print(cleaned.to_string(index=False))
