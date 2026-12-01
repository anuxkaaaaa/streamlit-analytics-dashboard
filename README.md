6  Data Cleaning and Transformation

After completing the initial data exploration, data-quality issues were identified and handled using Microsoft SQL Server (SSMS).

The following activities were performed:

6.1 Handling Missing Values (NULL Values)

Identified missing values across the dataset.

Reviewed NULL values in different columns.

Handled the identified missing values as part of the data-cleaning process.

6.2 Handling Negative Values

Identified 299 negative values in the distance_km column.

All identified negative values were -120.

Replaced negative values with 0.

Verified the updated values.

6.3 Standardizing Route Risk Categories

Identified inconsistent text formatting in route_risk_level.

Converted category names into uppercase.

Removed unnecessary leading and trailing spaces.

Converted placeholder values such as N/A, nan, and text NULL into actual SQL NULL values.

6.4 Duplicate Records Identification

Duplicate checks were performed to identify repeated records in the dataset.

A. Duplicate Route ID Check

SELECT
    route_id,
    COUNT(*) AS duplicate_count
FROM dbo.[06_freight_routes]
GROUP BY route_id
HAVING COUNT(*) > 1;

B. Complete Duplicate Row Check

All seven columns were used to identify exact duplicate rows.

SELECT
    route_id,
    origin_hub_id,
    destination_hub_id,
    distance_km,
    standard_transit_hrs,
    toll_corridor_flag,
    route_risk_level,
    COUNT(*) AS duplicate_count
FROM dbo.[06_freight_routes]
GROUP BY
    route_id,
    origin_hub_id,
    destination_hub_id,
    distance_km,
    standard_transit_hrs,
    toll_corridor_flag,
    route_risk_level
HAVING COUNT(*) > 1;

Purpose:

Identify repeated route IDs.

Identify exact duplicate records across all seven columns.

Check data consistency and uniqueness.

Note: Duplicate checks identify repeated records; they do not automatically delete any records.

6.5 Data Validation

Verified updated values after cleaning operations.

Checked category counts using GROUP BY.

Reviewed the dataset after the cleaning process.

7. SQL Tools and Functions Used

SELECT – Retrieve records.

WHERE – Filter specific records.

COUNT() – Count records.

DISTINCT – Identify unique values.

GROUP BY – Group records.

ORDER BY – Sort results.

HAVING – Filter grouped results.

IS NULL – Identify missing values.

UPDATE – Modify existing records.

UPPER() – Convert text into uppercase.

LTRIM() and RTRIM() – Remove unnecessary spaces.

8. Final Project Status

Data Exploration and Selected Data Cleaning Activities

The dataset was inspected for missing values, negative values, inconsistent text formatting, and duplicate records. Selected cleaning operations were performed and verified.
