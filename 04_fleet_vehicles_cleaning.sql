/*
Dataset 04 - Fleet Vehicles
SQL Server cleaning pipeline.
1) Create the staging table.
2) Import 04_fleet_vehicles.csv into stg.FleetVehicles_Raw using the Import Flat File wizard
   (all columns as text; preserve headers), or adapt BULK INSERT to your file location.
3) Run the transformation section.
*/
IF SCHEMA_ID('stg') IS NULL EXEC('CREATE SCHEMA stg');
IF SCHEMA_ID('prod') IS NULL EXEC('CREATE SCHEMA prod');
GO
IF OBJECT_ID('stg.FleetVehicles_Raw','U') IS NOT NULL DROP TABLE stg.FleetVehicles_Raw;
CREATE TABLE stg.FleetVehicles_Raw (
 vehicle_id NVARCHAR(100), registration_no NVARCHAR(100), carrier_id NVARCHAR(100),
 vehicle_category NVARCHAR(150), fuel_type NVARCHAR(100), payload_capacity_kg NVARCHAR(50),
 manufacture_year NVARCHAR(50), gps_enabled NVARCHAR(30)
);
GO
-- Import the CSV into stg.FleetVehicles_Raw before continuing.
-- Example (edit path and options for your SQL Server environment):
-- BULK INSERT stg.FleetVehicles_Raw
-- FROM 'C:\YourPath\04_fleet_vehicles.csv'
-- WITH (FIRSTROW=2, FIELDTERMINATOR=',', ROWTERMINATOR='0x0a',
--       CODEPAGE='65001', TABLOCK, FORMAT='CSV', FIELDQUOTE='"');
GO
IF OBJECT_ID('prod.FleetVehicles','U') IS NOT NULL DROP TABLE prod.FleetVehicles;
;WITH normalized AS (
 SELECT
  NULLIF(UPPER(LTRIM(RTRIM(vehicle_id))), '') AS vehicle_id,
  CASE WHEN UPPER(LTRIM(RTRIM(registration_no))) LIKE 'MH-[0-9][0-9]-[A-Z][A-Z]-[0-9][0-9][0-9][0-9]'
       THEN UPPER(LTRIM(RTRIM(registration_no)) END AS registration_no,
  CASE WHEN UPPER(LTRIM(RTRIM(carrier_id))) LIKE 'CAR-[0-9][0-9][0-9]'
       THEN UPPER(LTRIM(RTRIM(carrier_id))) END AS carrier_id,
  CASE
   WHEN LOWER(LTRIM(RTRIM(vehicle_category)))='cargo van' THEN 'Cargo Van'
   WHEN LOWER(LTRIM(RTRIM(vehicle_category)))='14ft canter' THEN '14ft Canter'
   WHEN LOWER(LTRIM(RTRIM(vehicle_category)))='refrigerated van' THEN 'Refrigerated Van'
   WHEN LOWER(LTRIM(RTRIM(vehicle_category)))='tata ace (mini)' THEN 'Tata Ace (Mini)'
   WHEN LOWER(LTRIM(RTRIM(vehicle_category)))='cargo aircraft' THEN 'Cargo Aircraft'
   WHEN LOWER(LTRIM(RTRIM(vehicle_category)))='32ft multi-axle' THEN '32ft Multi-Axle'
   WHEN LOWER(LTRIM(RTRIM(vehicle_category)))='20ft container' THEN '20ft Container'
  END AS vehicle_category,
  CASE LOWER(LTRIM(RTRIM(fuel_type)))
   WHEN 'diesel' THEN 'Diesel' WHEN 'cng' THEN 'CNG'
   WHEN 'ev' THEN 'EV' WHEN 'electric (ev)' THEN 'EV'
   WHEN 'aviation turbine' THEN 'Aviation Turbine' END AS fuel_type,
  TRY_CONVERT(DECIMAL(12,2),NULLIF(LTRIM(RTRIM(payload_capacity_kg)),'')) AS payload_capacity_kg,
  TRY_CONVERT(INT,NULLIF(LTRIM(RTRIM(manufacture_year)),'')) AS manufacture_year,
  CASE LOWER(LTRIM(RTRIM(gps_enabled)))
   WHEN 'yes' THEN 'Yes' WHEN 'true' THEN 'Yes' WHEN '1' THEN 'Yes' WHEN 'y' THEN 'Yes'
   WHEN 'no' THEN 'No' WHEN 'false' THEN 'No' WHEN '0' THEN 'No' WHEN 'n' THEN 'No' END AS gps_enabled
 FROM stg.FleetVehicles_Raw
), valid AS (
 SELECT *,
  CASE WHEN payload_capacity_kg > 0 THEN payload_capacity_kg END AS valid_payload,
  CASE WHEN manufacture_year BETWEEN 1900 AND YEAR(GETDATE()) THEN manufacture_year END AS valid_year
 FROM normalized
), ranked AS (
 SELECT vehicle_id, registration_no, carrier_id, vehicle_category, fuel_type,
        valid_payload AS payload_capacity_kg, valid_year AS manufacture_year, gps_enabled,
        ROW_NUMBER() OVER (PARTITION BY vehicle_id ORDER BY
          registration_no, carrier_id, vehicle_category, fuel_type,
          payload_capacity_kg, manufacture_year, gps_enabled) AS rn
 FROM valid
 WHERE vehicle_id IS NOT NULL
)
SELECT vehicle_id, registration_no, carrier_id, vehicle_category, fuel_type,
       payload_capacity_kg, manufacture_year, gps_enabled
INTO prod.FleetVehicles
FROM ranked WHERE rn=1;
GO
ALTER TABLE prod.FleetVehicles ADD CONSTRAINT PK_FleetVehicles PRIMARY KEY (vehicle_id);
ALTER TABLE prod.FleetVehicles ADD CONSTRAINT CK_FleetVehicles_Payload CHECK (payload_capacity_kg IS NULL OR payload_capacity_kg > 0);
ALTER TABLE prod.FleetVehicles ADD CONSTRAINT CK_FleetVehicles_Year CHECK (manufacture_year IS NULL OR manufacture_year BETWEEN 1900 AND YEAR(GETDATE()));
GO
-- Validation
SELECT COUNT(*) AS cleaned_rows FROM prod.FleetVehicles;
SELECT COUNT(*) AS duplicate_vehicle_ids FROM (
 SELECT vehicle_id FROM prod.FleetVehicles GROUP BY vehicle_id HAVING COUNT(*)>1
) d;
SELECT
 SUM(CASE WHEN registration_no IS NULL THEN 1 ELSE 0 END) AS missing_registration_no,
 SUM(CASE WHEN carrier_id IS NULL THEN 1 ELSE 0 END) AS missing_or_invalid_carrier_id,
 SUM(CASE WHEN vehicle_category IS NULL THEN 1 ELSE 0 END) AS missing_or_unmapped_category,
 SUM(CASE WHEN fuel_type IS NULL THEN 1 ELSE 0 END) AS missing_or_unmapped_fuel,
 SUM(CASE WHEN payload_capacity_kg IS NULL THEN 1 ELSE 0 END) AS missing_or_invalid_payload,
 SUM(CASE WHEN manufacture_year IS NULL THEN 1 ELSE 0 END) AS missing_or_invalid_year,
 SUM(CASE WHEN gps_enabled IS NULL THEN 1 ELSE 0 END) AS missing_or_invalid_gps
FROM prod.FleetVehicles;
-- Review duplicate registration numbers; these are flagged, not automatically deleted.
SELECT registration_no, COUNT(*) AS vehicle_count
FROM prod.FleetVehicles WHERE registration_no IS NOT NULL
GROUP BY registration_no HAVING COUNT(*)>1 ORDER BY vehicle_count DESC;
-- Review carrier IDs against the cleaned CarrierPartners dataset (Dataset 03).
SELECT v.carrier_id, COUNT(*) AS vehicle_count
FROM prod.FleetVehicles v
LEFT JOIN prod.CarrierPartners c ON c.carrier_id=v.carrier_id
WHERE v.carrier_id IS NOT NULL AND c.carrier_id IS NULL
GROUP BY v.carrier_id ORDER BY v.carrier_id;
