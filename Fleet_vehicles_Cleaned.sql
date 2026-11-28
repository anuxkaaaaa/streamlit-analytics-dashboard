 select * from fleet_vehicles;
 select count(*) Total_records from fleet_vehicles;

 SELECT
    SUM(CASE WHEN vehicle_id IS NULL THEN 1 ELSE 0 END) AS null_vehicle_id,
    SUM(CASE WHEN registration_no IS NULL THEN 1 ELSE 0 END) AS null_registration,
    SUM(CASE WHEN carrier_id IS NULL THEN 1 ELSE 0 END) AS null_carrier,
    SUM(CASE WHEN vehicle_category IS NULL THEN 1 ELSE 0 END) AS null_category,
    SUM(CASE WHEN fuel_type IS NULL THEN 1 ELSE 0 END) AS null_fuel,
    SUM(CASE WHEN payload_capacity_kg IS NULL THEN 1 ELSE 0 END) AS null_payload,
    SUM(CASE WHEN manufacture_year IS NULL THEN 1 ELSE 0 END) AS null_year,
    SUM(CASE WHEN gps_enabled IS NULL THEN 1 ELSE 0 END) AS null_gps
FROM fleet_vehicles;

SELECT vehicle_id, COUNT(*) AS duplicate_count
FROM fleet_vehicles
GROUP BY vehicle_id
HAVING COUNT(*) > 1;

SELECT registration_no, COUNT(*) AS duplicate_count
FROM fleet_vehicles
GROUP BY registration_no
HAVING COUNT(*) > 1;

SELECT
    vehicle_id,
    registration_no,
    carrier_id,
    vehicle_category,
    fuel_type,
    payload_capacity_kg,
    manufacture_year,
    gps_enabled,
    COUNT(*) AS duplicate_count
FROM fleet_vehicles
GROUP BY
    vehicle_id,
    registration_no,
    carrier_id,
    vehicle_category,
    fuel_type,
    payload_capacity_kg,
    manufacture_year,
    gps_enabled
HAVING COUNT(*) > 1;

UPDATE fleet_vehicles
SET
    vehicle_id = LTRIM(RTRIM(vehicle_id)),
    registration_no = LTRIM(RTRIM(registration_no)),
    carrier_id = LTRIM(RTRIM(carrier_id)),
    vehicle_category = LTRIM(RTRIM(vehicle_category)),
    fuel_type = LTRIM(RTRIM(fuel_type));

SELECT DISTINCT vehicle_category
FROM fleet_vehicles
ORDER BY vehicle_category;

UPDATE fleet_vehicles
SET vehicle_category =
    CASE
        WHEN LOWER(LTRIM(RTRIM(vehicle_category))) = 'cargo aircraft'
            THEN 'Cargo Aircraft'

        WHEN LOWER(LTRIM(RTRIM(vehicle_category))) = 'cargo van'
            THEN 'Cargo Van'

        WHEN LOWER(LTRIM(RTRIM(vehicle_category))) = '14ft canter'
            THEN '14ft Canter'

        WHEN LOWER(LTRIM(RTRIM(vehicle_category))) = '32ft multi-axle'
            THEN '32ft Multi-Axle'

        ELSE LTRIM(RTRIM(vehicle_category))
    END;

SELECT DISTINCT fuel_type
FROM fleet_vehicles
ORDER BY fuel_type;

UPDATE fleet_vehicles
SET fuel_type =
    CASE
        WHEN LOWER(LTRIM(RTRIM(fuel_type))) = 'diesel'
            THEN 'Diesel'

        WHEN LOWER(LTRIM(RTRIM(fuel_type))) = 'cng'
            THEN 'CNG'

        WHEN LOWER(LTRIM(RTRIM(fuel_type))) = 'petrol'
            THEN 'Petrol'

        WHEN LOWER(LTRIM(RTRIM(fuel_type))) = 'electric'
            THEN 'Electric'

        WHEN LOWER(LTRIM(RTRIM(fuel_type))) = 'hybrid'
            THEN 'Hybrid'

        ELSE fuel_type
    END;

SELECT DISTINCT gps_enabled
FROM fleet_vehicles;

alter table fleet_vehicles
alter column gps_enabled varchar(50);

UPDATE fleet_vehicles
SET gps_enabled =
    CASE
        WHEN LOWER(LTRIM(RTRIM(gps_enabled))) IN ('yes', 'y', 'true', '1')
            THEN 'Yes'

        WHEN LOWER(LTRIM(RTRIM(gps_enabled))) IN ('no', 'n', 'false', '0')
            THEN 'No'

        ELSE NULL
    END;

SELECT *
FROM fleet_vehicles
WHERE payload_capacity_kg IS NULL
   OR payload_capacity_kg <= 0;

UPDATE fleet_vehicles
SET payload_capacity_kg = NULL
WHERE payload_capacity_kg <= 0;

SELECT *
FROM fleet_vehicles
WHERE manufacture_year IS NULL
   OR manufacture_year < 1900
   OR manufacture_year > YEAR(GETDATE());

UPDATE fleet_vehicles
SET manufacture_year = NULL
WHERE manufacture_year < 1900
   OR manufacture_year > YEAR(GETDATE());

SELECT *
FROM fleet_vehicles
WHERE registration_no IS NULL
   OR carrier_id IS NULL
   OR vehicle_category IS NULL
   OR fuel_type IS NULL
   OR payload_capacity_kg IS NULL
   OR manufacture_year IS NULL
   OR gps_enabled IS NULL;

UPDATE fleet_vehicles
SET carrier_id = 'Unknown'
WHERE carrier_id IS NULL;

UPDATE fleet_vehicles
SET vehicle_category = 'Unknown'
WHERE vehicle_category IS NULL;

UPDATE fleet_vehicles
SET fuel_type = 'Unknown'
WHERE fuel_type IS NULL;

UPDATE fleet_vehicles
SET gps_enabled = 'Unknown'
WHERE gps_enabled IS NULL;

SELECT
    vehicle_id,
    COUNT(*) AS total_records
FROM fleet_vehicles
GROUP BY vehicle_id
HAVING COUNT(*) > 1;

SELECT *
FROM fleet_vehicles
WHERE vehicle_id IN (
    SELECT vehicle_id
    FROM fleet_vehicles
    GROUP BY vehicle_id
    HAVING COUNT(*) > 1
)
ORDER BY vehicle_id;

WITH DuplicateCTE AS
(
    SELECT *,
           ROW_NUMBER() OVER (
               PARTITION BY
                   vehicle_id,
                   registration_no,
                   carrier_id,
                   vehicle_category,
                   fuel_type,
                   payload_capacity_kg,
                   manufacture_year,
                   gps_enabled
               ORDER BY vehicle_id
           ) AS rn
    FROM fleet_vehicles
)
DELETE FROM DuplicateCTE
WHERE rn > 1;

SELECT COUNT(*) AS total_records
FROM fleet_vehicles;

SELECT
    SUM(CASE WHEN vehicle_id IS NULL THEN 1 ELSE 0 END) AS null_vehicle_id,
    SUM(CASE WHEN registration_no IS NULL THEN 1 ELSE 0 END) AS null_registration,
    SUM(CASE WHEN carrier_id IS NULL THEN 1 ELSE 0 END) AS null_carrier,
    SUM(CASE WHEN vehicle_category IS NULL THEN 1 ELSE 0 END) AS null_category,
    SUM(CASE WHEN fuel_type IS NULL THEN 1 ELSE 0 END) AS null_fuel,
    SUM(CASE WHEN payload_capacity_kg IS NULL THEN 1 ELSE 0 END) AS null_payload,
    SUM(CASE WHEN manufacture_year IS NULL THEN 1 ELSE 0 END) AS null_year,
    SUM(CASE WHEN gps_enabled IS NULL THEN 1 ELSE 0 END) AS null_gps
FROM fleet_vehicles;

SELECT *
FROM fleet_vehicles
WHERE payload_capacity_kg <= 0;

SELECT *
FROM fleet_vehicles
WHERE manufacture_year > YEAR(GETDATE());

SELECT gps_enabled, COUNT(*) AS vehicle_count
FROM fleet_vehicles
GROUP BY gps_enabled;

SELECT vehicle_category, COUNT(*) AS vehicle_count
FROM fleet_vehicles
GROUP BY vehicle_category
ORDER BY vehicle_category;

SELECT fuel_type, COUNT(*) AS vehicle_count
FROM fleet_vehicles
GROUP BY fuel_type
ORDER BY fuel_type;

SELECT *
INTO fleet_vehicles_cleaned
FROM fleet_vehicles;
