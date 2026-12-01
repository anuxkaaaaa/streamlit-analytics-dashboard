# Carrier Partners — SQL Data Cleaning Implementation

> **Project:** Logistics Analytics — End-to-End SDLC Project  
> **Database:** `SDLC_PY_Project`  
> **Table:** `dbo.[03_carrier_partners]`  
> **Tool:** Microsoft SQL Server  
> **Language:** T-SQL  
> **Script:** `03_carrier_partners_clean.sql`

## 1. Overview

This implementation cleans and standardizes the Carrier Partners dataset directly in SQL Server. The SQL script works on `dbo.[03_carrier_partners]` and covers whitespace cleanup, text standardization, missing-value handling, transport-mode normalization, numeric validation, duplicate identification, and final record inspection.

The script updates the source table in place. It does **not** create a separate cleaned table.

## 2. Dataset columns

| Column | Description |
|---|---|
| `carrier_id` | Carrier identifier |
| `carrier_name` | Carrier name |
| `transport_mode` | Carrier transportation mode |
| `contract_tier` | Contract classification |
| `sla_transit_days` | SLA transit duration in days |
| `benchmark_otd_pct` | Benchmark on-time delivery percentage |
| `support_email` | Carrier support email address |

## 3. Cleaning workflow

### Step 1 — Inspect the source data

The script first selects all records and counts the uploaded rows.

```sql
SELECT *
FROM dbo.[03_carrier_partners];

SELECT COUNT(*) AS total_uploaded_rows
FROM dbo.[03_carrier_partners];
```

**Purpose:** Inspect the imported records and establish the starting row count.

### Step 2 — Remove extra spaces

`TRIM()` removes leading and trailing spaces. `REPLACE()` with `NCHAR(160)` removes non-breaking spaces.

Applied to all seven columns:

- `carrier_id`
- `carrier_name`
- `transport_mode`
- `contract_tier`
- `sla_transit_days`
- `benchmark_otd_pct`
- `support_email`

**Purpose:** Normalize whitespace before applying further cleaning rules.

### Step 3 — Standardize text capitalization

`UPPER()` is applied to:

- `carrier_name`
- `transport_mode`
- `contract_tier`

**Purpose:** Make text values consistent in capitalization.

### Step 4 — Convert specified placeholders to `NULL`

The script converts the following values to SQL `NULL`:

| Column | Values handled |
|---|---|
| `carrier_name` | `N/A`, `NONE`, `NULL`, empty string |
| `transport_mode` | `N/A`, `NONE`, `NULL`, empty string |
| `contract_tier` | `N/A`, `NONE`, `NULL`, empty string |
| `support_email` | `none`, `n/a`, `null`, `invalid_email`, empty string |

The first three columns are checked using `UPPER()`. `support_email` is checked using `LOWER()`.

**Purpose:** Represent the listed missing-value placeholders as database `NULL` values instead of treating them as meaningful text.

### Step 5 — Standardize transport modes

The script uses a `CASE` expression with `LIKE` patterns to map known transport-mode prefixes:

| Matching source pattern | Standardized value |
|---|---|
| `PART TRUCKLOAD%` | `PART TRUCKLOAD (PTL)` |
| `HYPERLOCAL BIKE%` | `HYPERLOCAL BIKE` |
| `SURFACE EXPRESS%` | `SURFACE EXPRESS` |
| `AIR CARGO%` | `AIR CARGO` |
| `RAIL FREIGHT%` | `RAIL FREIGHT` |
| `HEAVY TRUCKING%` | `HEAVY TRUCKING (FTL)` |

Values that do not match these patterns are retained by the `ELSE transport_mode` branch.

### Step 6 — Check contract-tier categories

The script contains a `CASE` expression for:

- `GOLD`
- `SILVER`
- `PLATINUM`
- `SPOT`

Each listed category is assigned to itself. Therefore, this step explicitly recognizes these values but does not change them. Other values are also retained by the `ELSE` branch.

### Step 7 — Validate SLA transit days

`TRY_CONVERT(INT, sla_transit_days)` is used to check whether the value can be converted to an integer.

The script sets the value to `NULL` when it:
- cannot be converted to an integer; or
- is outside the inclusive range of 1 to 30.

**Accepted range:** `1`–`30` days.

### Step 8 — Clean benchmark OTD percentage

The script performs two operations:

1. Removes the `%` character using `REPLACE()`.
2. Uses `TRY_CONVERT(DECIMAL(5,2), benchmark_otd_pct)` to validate the value.

The value is set to `NULL` when it cannot be converted or is outside the inclusive range of 0 to 100.

**Accepted range:** `0`–`100`.

### Step 9 — Identify duplicate carrier IDs

The script groups records by `carrier_id` and returns IDs with more than one row:

```sql
SELECT
    carrier_id,
    COUNT(*) AS duplicate_count
FROM dbo.[03_carrier_partners]
GROUP BY carrier_id
HAVING COUNT(*) > 1;
```

**Important:** This query identifies repeated IDs; it does not delete or merge duplicate records. Duplicate records require review before a resolution decision is made.

### Step 10 — Inspect the cleaned data and count rows

The script selects the table ordered by `carrier_id` and runs a final `COUNT(*)`.

```sql
SELECT *
FROM dbo.[03_carrier_partners]
ORDER BY carrier_id;

SELECT COUNT(*) AS total_rows
FROM dbo.[03_carrier_partners];
```

**Purpose:** Review the resulting records and obtain the post-cleaning row count.

## 4. SQL functions and techniques used

| SQL function / statement | Use in this implementation |
|---|---|
| `SELECT` | Inspect table records |
| `COUNT(*)` | Count uploaded and final rows |
| `UPDATE` | Apply cleaning changes in place |
| `TRIM()` | Remove leading and trailing spaces |
| `REPLACE()` | Remove non-breaking spaces and `%` |
| `NCHAR(160)` | Represent a non-breaking space |
| `UPPER()` | Normalize selected text to uppercase |
| `LOWER()` | Normalize email placeholder comparisons |
| `CASE` | Map known transport-mode prefixes and list contract tiers |
| `LIKE` | Match transport-mode prefixes |
| `TRY_CONVERT()` | Validate integer and decimal conversions |
| `GROUP BY` | Group records by carrier ID |
| `HAVING` | Return carrier IDs with repeated rows |
| `ORDER BY` | Sort final inspection output |
| `GO` | Separate SQL Server batches |

## 5. Validation and evidence

The SQL script includes these checks:

- Initial uploaded-row count.
- Duplicate `carrier_id` report.
- Final table inspection.
- Final row count.

The script file contains SQL statements, not their execution output. Consequently, this report does not claim a specific final row count, duplicate count, number of corrected values, or number of rejected values. Record those figures from the actual SQL Server results after execution.

### Suggested execution evidence to save

For a reproducible project record, capture:

1. The initial `total_uploaded_rows` result.
2. The duplicate-ID query result.
3. The final `total_rows` result.
4. A sample of the cleaned records.
5. Any SQL Server errors or warnings encountered during execution.

## 6. Scope and limitations

- **In-place updates:** The script modifies `dbo.[03_carrier_partners]` directly.
- **No raw backup in this script:** A separate raw copy or backup is not created by the supplied SQL.
- **No duplicate deletion:** Repeated `carrier_id` values are reported, not removed.
- **No data-type conversion:** `TRY_CONVERT()` validates values, but the script does not alter the underlying column data types.
- **No full email-format validation:** The script converts specified email placeholders to `NULL`; it does not validate complete email syntax or domain deliverability.
- **Contract-tier values are not rejected:** The `CASE` expression retains values not listed among the four recognized tiers.
- **Unmatched transport modes are retained:** Values not matching the listed prefixes remain unchanged.

## 7. Recommended next checks

Before using this table in downstream relational modelling or analytics, consider running separate checks for:

- Missing or blank `carrier_id` values.
- Duplicate `carrier_id` records, including comparison of all columns to distinguish exact duplicates from conflicting records.
- Transport modes outside the standardized list.
- Contract tiers outside `GOLD`, `SILVER`, `PLATINUM`, and `SPOT`.
- Email values that do not meet the project's accepted email-format rules.
- Whether the validated numeric columns should be converted into numeric data types in a curated table.

These are recommendations for further validation; they are not operations performed by the supplied cleaning script.

## 8. Conclusion

The supplied T-SQL script implements an in-place cleaning workflow for the Carrier Partners table. It removes specified whitespace, standardizes selected text fields, converts specified placeholder values to `NULL`, normalizes known transport-mode patterns, validates SLA transit days and benchmark OTD percentages, identifies repeated carrier IDs, and performs final inspection and row counting.

The dataset should proceed to downstream modelling only after the SQL execution results have been reviewed and the outstanding data-quality checks have been addressed.
