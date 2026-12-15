create database LogisticsAnalyticsDB;
use LogisticsAnalyticsDB;

select * from hub_scan_telemetry;

alter table hub_scan_telemetry
add Cleaned_Timestamp DATETIME2 null;

select * from hub_scan_telemetry;

update hub_scan_telemetry
set Cleaned_Timestamp =
TRY_CONVERT(DATETIME2,Scan_Timestamp,
150);

select TOP 20
Scan_Timestamp
FROM hub_scan_telemetry;

SELECT
    scan_timestamp,

    CASE
        WHEN scan_timestamp LIKE
        '[0-9][0-9]-[0-9][0-9]-[0-9][0-9][0-9][0-9]%'
        THEN TRY_CONVERT(DATETIME2, scan_timestamp, 110)

        WHEN scan_timestamp LIKE
        '[0-9][0-9]/[0-9][0-9]/[0-9][0-9][0-9][0-9]%'
        THEN TRY_CONVERT(DATETIME2, scan_timestamp, 103)

        WHEN scan_timestamp LIKE
        '[0-9][0-9][0-9][0-9]/[0-9][0-9]/[0-9][0-9]%'
        THEN COALESCE(
            TRY_CONVERT(DATETIME2,
                REPLACE(scan_timestamp, '/', '-'), 120),
            TRY_CONVERT(DATETIME2,
                REPLACE(scan_timestamp, '/', '-'), 23)
        )

        WHEN scan_timestamp LIKE
        '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]%'
        THEN COALESCE(
            TRY_CONVERT(DATETIME2, scan_timestamp, 121),
            TRY_CONVERT(DATETIME2, scan_timestamp, 120),
            TRY_CONVERT(DATETIME2, scan_timestamp, 23)
        )

        WHEN scan_timestamp LIKE
        '[0-9][0-9]-[A-Za-z][A-Za-z][A-Za-z]-[0-9][0-9][0-9][0-9]%'
        THEN TRY_CONVERT(DATETIME2, scan_timestamp, 106)

        ELSE NULL
    END AS Converted_Timestamp

FROM hub_scan_telemetry;

select * from hub_scan_telemetry;

UPDATE hub_scan_telemetry
SET Cleaned_Timestamp =
    COALESCE(
        TRY_CONVERT(DATETIME2, Scan_Timestamp, 110),
        TRY_CONVERT(DATETIME2, Scan_Timestamp, 103),
        TRY_CONVERT(DATETIME2, Scan_Timestamp, 111),
        TRY_CONVERT(DATETIME2, Scan_Timestamp, 23),
        TRY_CONVERT(DATETIME2, Scan_Timestamp, 106)
    );


select * from hub_scan_telemetry;

SELECT
    COUNT(*) AS Total_Rows,
    COUNT(Cleaned_Timestamp) AS Converted_Rows,
    COUNT(*) - COUNT(Cleaned_Timestamp) AS Null_Rows
FROM hub_scan_telemetry;


SELECT
    Scan_Timestamp,
    Cleaned_Timestamp
FROM hub_scan_telemetry
WHERE Cleaned_Timestamp IS NULL;



SELECT
    Scan_Timestamp,
    COUNT(*) AS Total_Count
FROM hub_scan_telemetry
WHERE Cleaned_Timestamp IS NULL
GROUP BY Scan_Timestamp
ORDER BY Total_Count DESC;

SELECT
    delay_reason_code,
    COUNT(*) AS Total_Count
FROM hub_scan_telemetry
GROUP BY delay_reason_code
ORDER BY Total_Count DESC;

SELECT
    dwell_time_mins,
    COUNT(*) AS Total_Count
FROM hub_scan_telemetry
GROUP BY dwell_time_mins
ORDER BY Total_Count DESC;

SELECT
    scan_event_type,
    COUNT(*) AS Total_Count
FROM hub_scan_telemetry
GROUP BY scan_event_type
ORDER BY Total_Count DESC;

SELECT
    scan_event_type,
    COUNT(*) AS Total_Count
FROM hub_scan_telemetry
GROUP BY scan_event_type
ORDER BY Total_Count DESC;

update hub_scan_telemetry
set scan_event_type = UPPER(scan_event_type);

SELECT * FROM hub_scan_telemetry;

update hub_scan_telemetry
set delay_reason_code = UPPER(delay_reason_code);

select
scan_id,shipment_id,hub_id,scan_timestamp,scan_event_type,dwell_time_mins,delay_reason_code,
count(*) as duplicate_count
from hub_scan_telemetry
group by
scan_id,shipment_id,hub_id,scan_timestamp,scan_event_type,dwell_time_mins,delay_reason_code
having count(*) > 1;

ALTER TABLE hub_scan_telemetry
ADD Dwell_Time_Status VARCHAR(100);

UPDATE hub_scan_telemetry
SET Dwell_Time_Status =
    IIF(dwell_time_mins IS NULL, 'No Scan Record',
    IIF(dwell_time_mins = 99999, 'Not Recorded',
    IIF(dwell_time_mins < 0, 'Early Arrival',
    IIF(dwell_time_mins = 0, 'On Time',
    IIF(dwell_time_mins <= 60, 'Normal Dwell Time',
    IIF(dwell_time_mins > 60, 'Delayed', 'Unknown'))))));


ALTER TABLE hub_scan_telemetry
ADD Scan_Date DATE,
    Scan_Time TIME;

UPDATE hub_scan_telemetry
SET
    Scan_Date = TRY_CONVERT(DATETIME2,Cleaned_Timestamp ),
    Scan_Time = TRY_CONVERT(DATETIME2,Cleaned_Timestamp);

alter table hub_scan_telemetry
drop column Cleaned_Timestamp;

select * from hub_scan_telemetry;

alter table hub_scan_telemetry
alter column Scan_Time Time(0);

alter table hub_scan_telemetry
drop column scan_timestamp;


UPDATE hub_scan_telemetry
SET scan_event_type = 'UNKNOWN'
WHERE scan_event_type IS NULL;

UPDATE hub_scan_telemetry
SET delay_reason_code = 'NOT PROVIDED'
WHERE delay_reason_code IS NULL;

UPDATE hub_scan_telemetry
SET delay_reason_code = UPPER(delay_reason_code);

select * from hub_scan_telemetry;