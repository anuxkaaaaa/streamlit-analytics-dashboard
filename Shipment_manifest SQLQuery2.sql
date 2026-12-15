use Shipment_manifest_project;
select * from dbo.[07_shipments_manifest];
SELECT
    shipment_id,
    COUNT(*) AS duplicate_count
FROM dbo.[07_shipments_manifest]
GROUP BY shipment_id
HAVING COUNT(*) > 1;
IF EXISTS (
    SELECT shipment_id
    FROM dbo.[07_shipments_manifest]
    GROUP BY shipment_id
    HAVING COUNT(*) > 1
)
    PRINT 'Duplicate Shipment IDs Found';
ELSE
    PRINT 'No Duplicate Shipment IDs Found';

    SELECT *
FROM dbo.[07_shipments_manifest]
WHERE shipment_id IN (
    SELECT shipment_id
    FROM dbo.[07_shipments_manifest]
    GROUP BY shipment_id
    HAVING COUNT(*) > 1
)
ORDER BY shipment_id;

WITH DuplicateCTE AS
(
    SELECT *,
        ROW_NUMBER() OVER (
            PARTITION BY shipment_id
            ORDER BY shipment_id
        ) AS rn
    FROM dbo.[07_shipments_manifest]
)
DELETE FROM DuplicateCTE
WHERE rn > 1;

SELECT shipment_id, COUNT(*) AS total_count
FROM dbo.[07_shipments_manifest]
GROUP BY shipment_id
HAVING COUNT(*) > 1;

UPDATE dbo.[07_shipments_manifest]
SET client_id = 'Unknown'
WHERE client_id IS NULL;

SELECT *
FROM dbo.[07_shipments_manifest]
WHERE client_id = 'Unknown';


SELECT COUNT(*) AS remaining_nulls
FROM dbo.[07_shipments_manifest]
WHERE client_id IS NULL;

SELECT pickup_timestamp
FROM dbo.[07_shipments_manifest];

UPDATE dbo.[07_shipments_manifest]
SET pickup_timestamp = TRY_CONVERT(DATE, pickup_timestamp, 23);

UPDATE dbo.[07_shipments_manifest]
SET actual_delivery_timestamp = TRY_CONVERT(DATE, actual_delivery_timestamp, 23);

select * from dbo.[07_shipments_manifest];

SELECT
    shipment_id,
    pickup_timestamp,
    actual_delivery_timestamp
FROM dbo.[07_shipments_manifest]
WHERE actual_delivery_timestamp < pickup_timestamp;

SELECT
    COUNT(*) AS incorrect_delivery_records
FROM dbo.[07_shipments_manifest]
WHERE actual_delivery_timestamp < pickup_timestamp;

SELECT
    shipment_id,
    pickup_timestamp,
    actual_delivery_timestamp,
    CASE
        WHEN pickup_timestamp IS NULL
          OR actual_delivery_timestamp IS NULL
            THEN 'Missing Date'

        WHEN actual_delivery_timestamp < pickup_timestamp
            THEN 'Invalid Date Sequence'

        ELSE 'Valid'
    END AS date_validation
FROM dbo.[07_shipments_manifest];

SELECT
    shipment_id,
    pickup_timestamp,
    actual_delivery_timestamp,
    DATEDIFF(
        HOUR,
        pickup_timestamp,
        actual_delivery_timestamp
    ) AS delivery_hours
FROM dbo.[07_shipments_manifest]
WHERE actual_delivery_timestamp >= pickup_timestamp;

select* from dbo.[07_shipments_manifest];

SELECT
    service_priority,
    COUNT(*) AS total_count
FROM dbo.[07_shipments_manifest]
GROUP BY service_priority
ORDER BY total_count DESC;

UPDATE dbo.[07_shipments_manifest]
SET service_priority =
    CASE
        WHEN UPPER(TRIM(service_priority)) IN ('STD', 'STANDARD')
            THEN 'Standard'

        WHEN UPPER(TRIM(service_priority)) = 'EXPRESS'
            THEN 'Express'

        WHEN UPPER(TRIM(service_priority)) = 'COLD-CHAIN'
            THEN 'Cold-Chain'

        WHEN UPPER(TRIM(service_priority)) = 'FRAGILE'
            THEN 'Fragile'

        WHEN UPPER(TRIM(service_priority)) = 'SAME-DAY'
            THEN 'Same-Day'

        ELSE TRIM(service_priority)
    END;


    
select* from dbo.[07_shipments_manifest];


UPDATE dbo.[07_shipments_manifest]
SET shipment_status =
    CASE
        WHEN UPPER(TRIM(shipment_status)) = 'DELIVERED'
            THEN 'Delivered'

        WHEN UPPER(TRIM(shipment_status)) = 'DELAYED'
            THEN 'Delayed'

        WHEN UPPER(TRIM(shipment_status)) = 'LOST'
            THEN 'Lost'

        WHEN UPPER(TRIM(shipment_status)) = 'DAMAGED'
            THEN 'Damaged'

        WHEN UPPER(TRIM(shipment_status)) = 'IN TRANSIT'
            THEN 'In Transit'

        WHEN UPPER(TRIM(shipment_status)) = 'RETURNED TO ORIGIN'
            THEN 'Returned to Origin'

        ELSE TRIM(shipment_status)
    END;

   
   SELECT declared_value_inr
FROM dbo.[07_shipments_manifest]
WHERE TRY_CONVERT(
    DECIMAL(18,2),
    REPLACE(
        REPLACE(
            REPLACE(declared_value_inr, '₹', ''),
            'INR', ''
        ),
        ',', ''
    )
) IS NULL;

select * from dbo.[07_shipments_manifest];

SELECT COLUMN_NAME
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = '07_shipments_manifest'
AND COLUMN_NAME = 'cleaned_declared_value_inr';

IF COL_LENGTH('dbo.07_shipments_manifest',
              'cleaned_declared_value_inr') IS NULL
BEGIN
    ALTER TABLE dbo.[07_shipments_manifest]
    ADD cleaned_declared_value_inr DECIMAL(18,2);

    PRINT 'Column created successfully';
END
ELSE
BEGIN
    PRINT 'Column already exists';
END;


UPDATE dbo.[07_shipments_manifest]
SET declared_value_inr =
    TRY_CONVERT(
        DECIMAL(18,2),
        NULLIF(
            REPLACE(
                REPLACE(
                    REPLACE(
                        REPLACE(
                            LTRIM(RTRIM(CAST(declared_value_inr AS NVARCHAR(100)))),
                            N'₹', ''
                        ),
                        'INR', ''
                    ),
                    ',', ''
                ),
                ' ', ''
            ),
            ''
        )
    );



    SELECT
    declared_value_inr,
   cleaned_declared_value_inr
FROM dbo.[07_shipments_manifest];

SELECT *
FROM dbo.[07_shipments_manifest]
WHERE cleaned_declared_value_inr IS NULL;

SELECT
    declared_value_inr,
    COUNT(*) AS total_records
FROM dbo.[07_shipments_manifest]
WHERE cleaned_declared_value_inr IS NULL
GROUP BY declared_value_inr;


SELECT
    shipment_id,
    declared_value_inr,
    cleaned_declared_value_inr
FROM dbo.[07_shipments_manifest]
WHERE cleaned_declared_value_inr < 0;

SELECT
    COUNT(*) AS total_shipments,
    COUNT(cleaned_declared_value_inr) AS valid_values,
    SUM(CASE
        WHEN cleaned_declared_value_inr IS NULL
        THEN 1 ELSE 0
    END) AS null_values,
    SUM(cleaned_declared_value_inr) AS total_declared_value,
    AVG(cleaned_declared_value_inr) AS average_declared_value
FROM dbo.[07_shipments_manifest];





select * from dbo.[07_shipments_manifest];


SELECT
    shipment_id,
    id_column,
    id_value,
    CASE
        WHEN id_value IS NULL OR TRIM(id_value) = ''
            THEN 'Missing ID'

        WHEN id_value IN (
            'CLNT-999999',
            'RTE-0000',
            'CAR-000',
            'VEH-00000'
        )
            THEN 'Placeholder ID'
    END AS issue_type

FROM dbo.[07_shipments_manifest]

CROSS APPLY (
    VALUES
        ('client_id', CAST(client_id AS VARCHAR(100))),
        ('route_id', CAST(route_id AS VARCHAR(100))),
        ('carrier_id', CAST(carrier_id AS VARCHAR(100))),
        ('vehicle_id', CAST(vehicle_id AS VARCHAR(100)))
) AS ID_Check(id_column, id_value)

WHERE
    id_value IS NULL
    OR TRIM(id_value) = ''
    OR id_value IN (
        'CLNT-999999',
        'RTE-0000',
        'CAR-000',
        'VEH-00000'
    )

ORDER BY id_column;


SELECT
    id_column,

    SUM(CASE
        WHEN id_value IS NULL OR TRIM(id_value) = ''
        THEN 1 ELSE 0
    END) AS missing_ids,

    SUM(CASE
        WHEN id_value IN (
            'CLNT-999999',
            'RTE-0000',
            'CAR-000',
            'VEH-00000'
        )
        THEN 1 ELSE 0
    END) AS placeholder_ids

FROM dbo.[07_shipments_manifest]

CROSS APPLY (
    VALUES
        ('client_id', CAST(client_id AS VARCHAR(100))),
        ('route_id', CAST(route_id AS VARCHAR(100))),
        ('carrier_id', CAST(carrier_id AS VARCHAR(100))),
        ('vehicle_id', CAST(vehicle_id AS VARCHAR(100)))
) AS ID_Check(id_column, id_value)

GROUP BY id_column;


SELECT
    shipment_id,
    vehicle_id,
    route_id,
    carrier_id
FROM dbo.[07_shipments_manifest]
WHERE
    vehicle_id IS NULL
    OR LTRIM(RTRIM(vehicle_id)) = ''
    OR UPPER(LTRIM(RTRIM(vehicle_id))) = 'VEH-00000'

    OR route_id IS NULL
    OR LTRIM(RTRIM(route_id)) = ''
    OR UPPER(LTRIM(RTRIM(route_id))) = 'RTE-0000'

    OR carrier_id IS NULL
    OR LTRIM(RTRIM(carrier_id)) = ''
    OR UPPER(LTRIM(RTRIM(carrier_id))) = 'CAR-000';


    UPDATE dbo.[07_shipments_manifest]
SET vehicle_id = NULL
WHERE
    vehicle_id IS NULL
    OR LTRIM(RTRIM(vehicle_id)) = ''
    OR UPPER(LTRIM(RTRIM(vehicle_id))) = 'VEH-00000';


    UPDATE dbo.[07_shipments_manifest]
SET route_id = NULL
WHERE
    route_id IS NULL
    OR LTRIM(RTRIM(route_id)) = ''
    OR UPPER(LTRIM(RTRIM(route_id))) = 'RTE-0000';



    UPDATE dbo.[07_shipments_manifest]
SET carrier_id = NULL
WHERE
    carrier_id IS NULL
    OR LTRIM(RTRIM(carrier_id)) = ''
    OR UPPER(LTRIM(RTRIM(carrier_id))) = 'CAR-000';



    SELECT
    'vehicle_id' AS column_name,
    COUNT(*) AS remaining_issues
FROM dbo.[07_shipments_manifest]
WHERE vehicle_id IS NULL
   OR LTRIM(RTRIM(vehicle_id)) = ''
   OR UPPER(LTRIM(RTRIM(vehicle_id))) = 'VEH-00000'

UNION ALL

SELECT
    'route_id',
    COUNT(*)
FROM dbo.[07_shipments_manifest]
WHERE route_id IS NULL
   OR LTRIM(RTRIM(route_id)) = ''
   OR UPPER(LTRIM(RTRIM(route_id))) = 'RTE-0000'

UNION ALL

SELECT
    'carrier_id',
    COUNT(*)
FROM dbo.[07_shipments_manifest]
WHERE carrier_id IS NULL
   OR LTRIM(RTRIM(carrier_id)) = ''
   OR UPPER(LTRIM(RTRIM(carrier_id))) = 'CAR-000';






   SELECT
    COUNT(*) AS total_records,
    COUNT(DISTINCT shipment_id) AS unique_shipments,
    COUNT(*) - COUNT(DISTINCT shipment_id) AS duplicate_extra_records
FROM dbo.[07_shipments_manifest];


SELECT
    COUNT(*) AS total_records,

    SUM(CASE WHEN client_id IS NULL
        THEN 1 ELSE 0 END) AS missing_client_id,

    SUM(CASE WHEN route_id IS NULL
        THEN 1 ELSE 0 END) AS missing_route_id,

    SUM(CASE WHEN carrier_id IS NULL
        THEN 1 ELSE 0 END) AS missing_carrier_id,

    SUM(CASE WHEN vehicle_id IS NULL
        THEN 1 ELSE 0 END) AS missing_vehicle_id,

    SUM(CASE WHEN pickup_timestamp IS NULL
        THEN 1 ELSE 0 END) AS missing_pickup_date,

    SUM(CASE WHEN actual_delivery_timestamp IS NULL
        THEN 1 ELSE 0 END) AS missing_delivery_date,

    SUM(CASE WHEN service_priority IS NULL
        THEN 1 ELSE 0 END) AS missing_priority,

    SUM(CASE WHEN shipment_status IS NULL
        THEN 1 ELSE 0 END) AS missing_status

FROM dbo.[07_shipments_manifest];


SELECT
    COUNT(CASE WHEN client_id = 'CLNT-999999'
        THEN 1 END) AS client_placeholders,

    COUNT(CASE WHEN route_id = 'RTE-0000'
        THEN 1 END) AS route_placeholders,

    COUNT(CASE WHEN carrier_id = 'CAR-000'
        THEN 1 END) AS carrier_placeholders,

    COUNT(CASE WHEN vehicle_id = 'VEH-00000'
        THEN 1 END) AS vehicle_placeholders

FROM dbo.[07_shipments_manifest];


SELECT
    service_priority,
    COUNT(*) AS total_records
FROM dbo.[07_shipments_manifest]
GROUP BY service_priority
ORDER BY total_records DESC;

SELECT
    shipment_status,
    COUNT(*) AS total_records
FROM dbo.[07_shipments_manifest]
GROUP BY shipment_status
ORDER BY total_records DESC;


SELECT
    COUNT(*) AS total_records,

    COUNT(cleaned_declared_value_inr)
        AS valid_declared_values,

    SUM(CASE
        WHEN cleaned_declared_value_inr IS NULL
        THEN 1 ELSE 0
    END) AS missing_or_invalid_values,

    SUM(CASE
        WHEN cleaned_declared_value_inr < 0
        THEN 1 ELSE 0
    END) AS negative_values,

    SUM(cleaned_declared_value_inr)
        AS total_declared_value,

    AVG(cleaned_declared_value_inr)
        AS average_declared_value

FROM dbo.[07_shipments_manifest];



SELECT
    COUNT(*) AS invalid_date_sequences
FROM dbo.[07_shipments_manifest]
WHERE actual_delivery_timestamp
      < pickup_timestamp;



      
DECLARE @SQL NVARCHAR(MAX) = N'';

SELECT @SQL = STRING_AGG(
    CAST(
        'SELECT ''' + REPLACE(name, '''', '''''') + 
        ''' AS column_name,
        COUNT_BIG(*) - COUNT_BIG(' + QUOTENAME(name) + 
        ') AS null_count,
        COUNT_BIG(*) AS total_rows
        FROM dbo.[07_shipments_manifest]'
        AS NVARCHAR(MAX)
    ),
    ' UNION ALL '
)
FROM sys.columns
WHERE object_id = OBJECT_ID('dbo.[07_shipments_manifest]');

SET @SQL = @SQL + ' ORDER BY null_count DESC;';

EXEC sp_executesql @SQL;



select * from dbo.[07_shipments_manifest];

SELECT COUNT(*) AS remaining_nulls
FROM dbo.[07_shipments_manifest]
WHERE declared_value_inr IS NULL;

UPDATE dbo.[07_shipments_manifest]
SET cleaned_declared_value_inr = 0
WHERE cleaned_declared_value_inr IS NULL;

UPDATE dbo.[07_shipments_manifest]
SET shipment_status = 'Not Delivered'
WHERE shipment_status IS NULL;


SELECT COUNT(*) AS remaining_nulls
FROM dbo.[07_shipments_manifest]
WHERE shipment_status IS NULL;

select * from dbo.[07_shipments_manifest];
