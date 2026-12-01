--Display all data
USE SDLC_PY_Project;
GO

SELECT *
FROM dbo.[03_carrier_partners];


--Check total uploaded rows
SELECT COUNT(*) AS total_uploaded_rows
FROM dbo.[03_carrier_partners];


--Step:1.Remove extra spaces
USE SDLC_PY_Project;
GO

UPDATE dbo.[03_carrier_partners]
SET
    carrier_id = TRIM(REPLACE(carrier_id, NCHAR(160), '')),
    carrier_name = TRIM(REPLACE(carrier_name, NCHAR(160), '')),
    transport_mode = TRIM(REPLACE(transport_mode, NCHAR(160), '')),
    contract_tier = TRIM(REPLACE(contract_tier, NCHAR(160), '')),
    sla_transit_days = TRIM(REPLACE(sla_transit_days, NCHAR(160), '')),
    benchmark_otd_pct = TRIM(REPLACE(benchmark_otd_pct, NCHAR(160), '')),
    support_email = TRIM(REPLACE(support_email, NCHAR(160), ''));
GO


--Step:2.Standardize text capitalization
UPDATE dbo.[03_carrier_partners]
SET
    carrier_name = UPPER(carrier_name),
    transport_mode = UPPER(transport_mode),
    contract_tier = UPPER(contract_tier);
GO


--Step:3.Replace invalid missing-value placeholders
UPDATE dbo.[03_carrier_partners]
SET
    carrier_name = NULL
WHERE UPPER(carrier_name) IN ('N/A', 'NONE', 'NULL', '');
GO

UPDATE dbo.[03_carrier_partners]
SET
    transport_mode = NULL
WHERE UPPER(transport_mode) IN ('N/A', 'NONE', 'NULL', '');
GO

UPDATE dbo.[03_carrier_partners]
SET
    contract_tier = NULL
WHERE UPPER(contract_tier) IN ('N/A', 'NONE', 'NULL', '');
GO

UPDATE dbo.[03_carrier_partners]
SET
    support_email = NULL
WHERE LOWER(support_email) IN ('none', 'n/a', 'null', 'invalid_email', '');
GO


--Step:4.Standardize transport modes
UPDATE dbo.[03_carrier_partners]
SET transport_mode =
    CASE
        WHEN transport_mode LIKE 'PART TRUCKLOAD%' THEN 'PART TRUCKLOAD (PTL)'
        WHEN transport_mode LIKE 'HYPERLOCAL BIKE%' THEN 'HYPERLOCAL BIKE'
        WHEN transport_mode LIKE 'SURFACE EXPRESS%' THEN 'SURFACE EXPRESS'
        WHEN transport_mode LIKE 'AIR CARGO%' THEN 'AIR CARGO'
        WHEN transport_mode LIKE 'RAIL FREIGHT%' THEN 'RAIL FREIGHT'
        WHEN transport_mode LIKE 'HEAVY TRUCKING%' THEN 'HEAVY TRUCKING (FTL)'
        ELSE transport_mode
    END;
GO


--Step:5.Standardize contract tiers
UPDATE dbo.[03_carrier_partners]
SET contract_tier =
    CASE
        WHEN contract_tier = 'GOLD' THEN 'GOLD'
        WHEN contract_tier = 'SILVER' THEN 'SILVER'
        WHEN contract_tier = 'PLATINUM' THEN 'PLATINUM'
        WHEN contract_tier = 'SPOT' THEN 'SPOT'
        ELSE contract_tier
    END;
GO


--Step:6.Clean SLA transit days
UPDATE dbo.[03_carrier_partners]
SET sla_transit_days = NULL
WHERE TRY_CONVERT(INT, sla_transit_days) NOT BETWEEN 1 AND 30
   OR TRY_CONVERT(INT, sla_transit_days) IS NULL;
GO


--Step:7.Clean benchmark OTD percentage
--(i)remove %
UPDATE dbo.[03_carrier_partners]
SET benchmark_otd_pct =
    REPLACE(benchmark_otd_pct, '%', '');
GO

--(ii)replace invalid values
UPDATE dbo.[03_carrier_partners]
SET benchmark_otd_pct = NULL
WHERE TRY_CONVERT(DECIMAL(5,2), benchmark_otd_pct) NOT BETWEEN 0 AND 100
   OR TRY_CONVERT(DECIMAL(5,2), benchmark_otd_pct) IS NULL;
GO


--Step:8.Identify duplicate carrier IDs
SELECT
    carrier_id,
    COUNT(*) AS duplicate_count
FROM dbo.[03_carrier_partners]
GROUP BY carrier_id
HAVING COUNT(*) > 1;


--Step:9.Verify my cleaned data
SELECT *
FROM dbo.[03_carrier_partners]
ORDER BY carrier_id;


--Step:10.Check total records
SELECT COUNT(*) AS total_rows
FROM dbo.[03_carrier_partners];