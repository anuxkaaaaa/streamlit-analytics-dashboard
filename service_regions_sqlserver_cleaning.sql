/*
    LogisticsAnalyticsDB - 01_service_regions.csv
    Target: prod.dim_region
    Primary key: region_code
    Expected clean rows: 22
    Platform: Microsoft SQL Server

    Prerequisite:
      Import the original CSV into a staging table named stg.service_regions_raw
      with these columns:
        region_code, corridor_name, territory_label, operations_director
      Keep staging data unchanged.
*/

-- 1. Create production schema if it does not exist.
IF SCHEMA_ID(N'prod') IS NULL
    EXEC(N'CREATE SCHEMA prod');
GO

-- 2. Create the production dimension table if it does not exist.
IF OBJECT_ID(N'prod.dim_region', N'U') IS NULL
BEGIN
    CREATE TABLE prod.dim_region
    (
        region_code         NVARCHAR(20)  NOT NULL,
        corridor_name       NVARCHAR(100) NOT NULL,
        territory_label     NVARCHAR(100) NOT NULL,
        operations_director NVARCHAR(100) NULL,
        CONSTRAINT PK_dim_region PRIMARY KEY (region_code)
    );
END;
GO

-- 3. Rebuild the dimension from staging.
-- This is a full-refresh script: it replaces the contents of prod.dim_region.
BEGIN TRY
    BEGIN TRANSACTION;

    TRUNCATE TABLE prod.dim_region;

    ;WITH normalized AS
    (
        SELECT
            UPPER(LTRIM(RTRIM(region_code))) AS region_code,
            CASE LOWER(LTRIM(RTRIM(corridor_name)))
                WHEN N'north corridor'   THEN N'North Corridor'
                WHEN N'west corridor'    THEN N'West Corridor'
                WHEN N'south corridor'   THEN N'South Corridor'
                WHEN N'east corridor'    THEN N'East Corridor'
                WHEN N'central corridor' THEN N'Central Corridor'
                WHEN N'north-east'       THEN N'North-East'
                WHEN N'cross-border'     THEN N'Cross-Border'
                WHEN N'unassigned'       THEN N'Unassigned'
                ELSE LTRIM(RTRIM(corridor_name))
            END AS corridor_name,
            LTRIM(RTRIM(territory_label)) AS territory_label,
            CASE LTRIM(RTRIM(operations_director))
                WHEN N'S. Kulkarni' THEN N'Siddharth Kulkarni'
                WHEN N'Kavitha S.'   THEN N'Kavitha Subramanian'
                WHEN N'N/A'          THEN NULL
                WHEN N''             THEN NULL
                ELSE NULLIF(LTRIM(RTRIM(operations_director)), N'')
            END AS operations_director
        FROM stg.service_regions_raw
    ),
    deduplicated AS
    (
        SELECT
            region_code,
            MAX(corridor_name) AS corridor_name,
            MAX(territory_label) AS territory_label,
            MAX(operations_director) AS operations_director
        FROM normalized
        WHERE region_code IS NOT NULL
          AND region_code <> N''
        GROUP BY region_code
    )
    INSERT INTO prod.dim_region
        (region_code, corridor_name, territory_label, operations_director)
    SELECT
        region_code,
        corridor_name,
        territory_label,
        operations_director
    FROM deduplicated;

    -- 4. Validate the row count against the team blueprint.
    IF (SELECT COUNT(*) FROM prod.dim_region) <> 22
        THROW 50001, 'Row-count validation failed: prod.dim_region must contain exactly 22 rows.', 1;

    -- 5. Validate the required unknown-region placeholder.
    IF NOT EXISTS
       (SELECT 1 FROM prod.dim_region WHERE region_code = N'REG-99')
        THROW 50002, 'Placeholder validation failed: REG-99 is missing.', 1;

    -- 6. Validate the primary key uniqueness.
    IF EXISTS
       (SELECT region_code
        FROM prod.dim_region
        GROUP BY region_code
        HAVING COUNT(*) > 1)
        THROW 50003, 'Duplicate region_code values remain in prod.dim_region.', 1;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- 7. Review final production output.
SELECT
    region_code,
    corridor_name,
    territory_label,
    operations_director
FROM prod.dim_region
ORDER BY TRY_CONVERT(INT, REPLACE(region_code, N'REG-', N''));
GO

-- 8. Final quality checks.
SELECT COUNT(*) AS clean_row_count
FROM prod.dim_region;                         -- Expected: 22

SELECT region_code, COUNT(*) AS occurrences
FROM prod.dim_region
GROUP BY region_code
HAVING COUNT(*) > 1;                          -- Expected: no rows

SELECT *
FROM prod.dim_region
WHERE operations_director IS NULL;            -- Expected review: REG-21 and REG-99

/*
    Data-quality notes:
    - REG-04: duplicate rows consolidated; S. Kulkarni mapped to Siddharth Kulkarni.
    - REG-08: duplicate rows consolidated; Kavitha S. mapped to Kavitha Subramanian.
    - REG-21: retained; director remains NULL pending confirmation.
    - REG-99: retained as the blueprint-required unknown-region placeholder;
              source N/A converted to NULL.
    - Confirm the two director-name alias mappings with the data owner before
      treating them as authoritative master data.
*/
