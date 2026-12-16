

use LogisticsAnalyticsDB;
select * from 

-- Display source data and row count
SELECT * FROM dbo.Warehouse_hubs;
SELECT COUNT(*) AS total_rows FROM dbo.Warehouse_hubs;
GO

-- STEP 1: Remove extra spaces (including non-breaking spaces)
UPDATE dbo.Warehouse_hubs
SET
    hub_id = TRIM(REPLACE(hub_id, NCHAR(160), '')),
    hub_name = TRIM(REPLACE(hub_name, NCHAR(160), '')),
    city = TRIM(REPLACE(city, NCHAR(160), '')),
    region_code = TRIM(REPLACE(region_code, NCHAR(160), '')),
    facility_type = TRIM(REPLACE(facility_type, NCHAR(160), '')),
    commissioned_date = TRIM(REPLACE(commissioned_date, NCHAR(160), '')),
    operational_status = TRIM(REPLACE(operational_status, NCHAR(160), ''));
GO

-- STEP 2: Standardize capitalization
UPDATE dbo.Warehouse_hubs
SET
    hub_id = UPPER(hub_id),
    hub_name = UPPER(hub_name),
    city = UPPER(city),
    region_code = UPPER(region_code),
    facility_type = UPPER(facility_type);
GO


ALTER TABLE dbo.Warehouse_hubs
ALTER COLUMN city NVARCHAR(80) NULL;

ALTER TABLE dbo.Warehouse_hubs
ALTER COLUMN facility_type NVARCHAR(100) NULL;
GO

-- STEP 3: Convert missing-value placeholders to NULL
UPDATE dbo.Warehouse_hubs
SET hub_name = NULL
WHERE UPPER(TRIM(hub_name)) IN ('', 'N/A', 'NA', 'NONE', 'NULL', 'NAN', '-');

UPDATE dbo.Warehouse_Hubs
SET city = NULL
WHERE UPPER(TRIM(city)) IN ('', 'N/A', 'NA', 'NONE', 'NULL', 'NAN', '-');

UPDATE dbo.Warehouse_Hubs
SET region_code = NULL
WHERE UPPER(TRIM(region_code)) IN ('', 'N/A', 'NA', 'NONE', 'NULL', 'NAN', '-');

UPDATE dbo.Warehouse_Hubs
SET facility_type = NULL
WHERE UPPER(TRIM(facility_type)) IN ('', 'N/A', 'NA', 'NONE', 'NULL', 'NAN', '-');

UPDATE dbo.Warehouse_Hubs
SET operational_status = NULL
WHERE UPPER(TRIM(operational_status)) IN ('', 'N/A', 'NA', 'NONE', 'NULL', 'NAN', '-');
GO

-- STEP 4: Standardize operational status
UPDATE dbo.Warehouse_hubs
SET operational_status =
    CASE
        WHEN UPPER(operational_status) IN ('YES', '1', 'ACTIVE') THEN 'ACTIVE'
        WHEN UPPER(operational_status) IN ('NO', '0', 'CLOSED') THEN 'CLOSED'
        WHEN UPPER(operational_status) = 'MAINTENANCE' THEN 'MAINTENANCE'
        ELSE operational_status
    END;
GO

-- STEP 5: Clean invalid capacity values
UPDATE dbo.Warehouse_hubs
SET max_pallet_capacity = NULL
WHERE TRY_CONVERT(DECIMAL(12,2), max_pallet_capacity) < 0;
GO

-- STEP 6: Convert commissioned date to a real DATE column
ALTER TABLE dbo.Warehouse_hubs
ADD commissioned_date_cleans DATE NULL;
GO

UPDATE dbo.Warehouse_hubs
SET commissioned_date_cleans = COALESCE(
    TRY_CONVERT(DATE, commissioned_date, 23),   -- yyyy-mm-dd
    TRY_CONVERT(DATE, commissioned_date, 111),  -- yyyy/mm/dd
    TRY_CONVERT(DATE, commissioned_date, 103),  -- dd/mm/yyyy
    TRY_CONVERT(DATE, commissioned_date, 106),  -- dd mon yyyy
    TRY_CONVERT(DATE, commissioned_date, 105),  -- dd-mm-yyyy
    TRY_CONVERT(DATE, commissioned_date, 101)   -- mm/dd/yyyy
);
GO

-- STEP 7: Check duplicate hub IDs (review before deleting)
SELECT hub_id, COUNT(*) AS duplicate_count
FROM dbo.Warehouse_hubs
GROUP BY hub_id
HAVING COUNT(*) > 1;
GO

-- STEP 8: Build a de-duplicated output table-- STEP 8: Build a de-duplicated output table
WITH d AS
(
    SELECT *,
           ROW_NUMBER() OVER (PARTITION BY hub_id ORDER BY hub_id) AS rn
    FROM dbo.Warehouse_hubs
)
SELECT
    hub_id, hub_name, city, region_code, facility_type,
    commissioned_date_cleans, max_pallet_capacity, operational_status
INTO dbo.Warehouse_hubs_cleans
FROM d
WHERE rn = 1;
GO

-- STEP 9: Fill the two known missing city values
UPDATE dbo.Warehouse_hubs_cleans
SET City = CASE
    WHEN hub_id = 'HUB-239' THEN 'LUCKNOW'
    WHEN hub_id = 'HUB-263' THEN 'DELHI'
END
WHERE hub_id IN ('HUB-239','HUB-263')
AND City IS NULL;


-- STEP 10: Final checks
SELECT COUNT(*) AS cleaned_rows
FROM dbo.Warehouse_hubs_cleans;

SELECT hub_id, COUNT(*) AS duplicate_count
FROM dbo.Warehouse_hubs_cleans
GROUP BY hub_id
HAVING COUNT(*) > 1;

SELECT *
FROM dbo.Warehouse_hubs_cleans
WHERE hub_id IS NULL
   OR city IS NULL
   OR region_code IS NULL
   OR facility_type IS NULL
   OR commissioned_date_cleans IS NULL
   OR max_pallet_capacity IS NULL
   OR operational_status IS NULL
ORDER BY hub_id;

update dbo.Warehouse_hubs_cleans
set operational_status ='Unknown'
where operational_status is null;

update dbo.Warehouse_hubs_cleans
set operational_status = UPPER(operational_status);

select * from dbo.Warehouse_hubs_cleans;

update dbo.Warehouse_hubs_cleans
set hub_name ='UNKNOWN'
where hub_name is null;

update dbo.Warehouse_hubs_cleans
set region_code ='UNKNOWN'
where region_code is null;

update dbo.Warehouse_hubs_cleans
set facility_type ='UNKNOWN'
where facility_type is null;

update dbo.Warehouse_hubs_cleans
set max_pallet_capacity ='UNKNOWN'
where max_pallet_capacity is null;


select max_pallet_capacity,count(*) as total_hub from  dbo.Warehouse_hubs_cleans
group by max_pallet_capacity
order by max_pallet_capacity;


ALTER TABLE dbo.Warehouse_hubs_cleans
ADD max_pallet_capacity_status VARCHAR(30);


UPDATE dbo.Warehouse_hubs_cleans
SET max_pallet_capacity_status =
    CASE
        WHEN max_pallet_capacity IS NULL
            THEN 'UNKNOWN'

        WHEN max_pallet_capacity = 0
            THEN 'ZERO CAPACITY'

        WHEN max_pallet_capacity = 2500
            THEN 'LOW CAPACITY'

        WHEN max_pallet_capacity = 5000
            THEN 'MEDIUM CAPACITY'

        WHEN max_pallet_capacity = 10000
            THEN 'HIGH CAPACITY'

        WHEN max_pallet_capacity = 25000
            THEN 'VERY HIGH CAPACITY'
    END;


SELECT
    hub_id,
    max_pallet_capacity,
    max_pallet_capacity_status
FROM dbo.Warehouse_hubs_cleans;


SELECT
    hub_id,
    commissioned_date_cleans,
    CAST(GETDATE() AS DATE) AS "current_date",
    DATEDIFF(YEAR, commissioned_date_cleans, GETDATE()) AS years_difference
FROM dbo.Warehouse_hubs_cleans;

ALTER TABLE dbo.Warehouse_hubs_cleans
ADD upgrade_status VARCHAR(30);


UPDATE dbo.Warehouse_hubs_cleans
SET upgrade_status =
    CASE
        WHEN commissioned_date_cleans IS NULL
            THEN 'UNKNOWN'

        WHEN DATEDIFF(YEAR, commissioned_date_cleans, GETDATE()) <= 2
            THEN 'NEW'

        WHEN DATEDIFF(YEAR, commissioned_date_cleans, GETDATE()) <= 5
            THEN 'GOOD CONDITION'

        WHEN DATEDIFF(YEAR, commissioned_date_cleans, GETDATE()) <= 10
            THEN 'NEEDS INSPECTION'

        WHEN DATEDIFF(YEAR, commissioned_date_cleans, GETDATE()) <= 15
            THEN 'UPGRADE REQUIRED'

        ELSE 'CRITICAL UPGRADE'
    END;

select * from dbo.Warehouse_hubs_cleans;