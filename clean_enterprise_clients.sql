/*
    ENTERPRISE CLIENTS - DATA CLEANING (MICROSOFT SQL SERVER)
    Tested against the structure and patterns in 05_enterprise_clients.csv.

    IMPORTANT BEFORE RUNNING:
      1. Change the BULK INSERT file path to the location of your CSV.
      2. The SQL Server Database Engine service account must be able to read that path.
      3. FORMAT = 'CSV' / FIELDQUOTE requires SQL Server 2017 or later.
      4. The date assumptions are documented in Step 4 below.
*/

/* STEP 0 - Create a practice database (optional). */
IF DB_ID(N'EnterpriseClientCleaningDB') IS NULL
BEGIN
    CREATE DATABASE EnterpriseClientCleaningDB;
END;
GO

USE EnterpriseClientCleaningDB;
GO

/* Use English month names for DD-Mon-YYYY date parsing. */
SET LANGUAGE us_english;
GO

/* STEP 1 - Create a raw staging table.
   Keep all imported fields as text first. Do not clean the source table directly. */
IF OBJECT_ID(N'dbo.EnterpriseClients_Raw', N'U') IS NOT NULL
    DROP TABLE dbo.EnterpriseClients_Raw;
GO

CREATE TABLE dbo.EnterpriseClients_Raw
(
    client_id          NVARCHAR(50)  NULL,
    company_name       NVARCHAR(255) NULL,
    industry_vertical  NVARCHAR(100) NULL,
    account_tier       NVARCHAR(50)  NULL,
    hq_city            NVARCHAR(100) NULL,
    credit_limit_inr   NVARCHAR(100) NULL,
    onboarding_date    NVARCHAR(100) NULL,
    account_status     NVARCHAR(50)  NULL
);
GO

/* STEP 2 - Import the CSV.
   CHANGE this path. Example below assumes you copied the file to C:\Data. */
BULK INSERT dbo.EnterpriseClients_Raw
FROM 'C:\Data\05_enterprise_clients.csv'
WITH
(
    FORMAT = 'CSV',
    FIRSTROW = 2,
    FIELDQUOTE = '"',
    CODEPAGE = '65001',
    TABLOCK
);
GO

/* Check that all 45,000 source records were loaded. */
SELECT COUNT(*) AS raw_row_count
FROM dbo.EnterpriseClients_Raw;
GO

/* STEP 3 - Check duplicate client IDs before cleaning. */
SELECT client_id, COUNT(*) AS records_for_client
FROM dbo.EnterpriseClients_Raw
GROUP BY client_id
HAVING COUNT(*) > 1
ORDER BY records_for_client DESC, client_id;
GO

/* STEP 4 - Clean, standardize, convert data types, and remove duplicates.

   Date parsing assumptions based on the source file:
     YYYY-MM-DD                 -> style 23
     DD/MM/YYYY                 -> style 103
     MM-DD-YYYY                 -> style 110
     DD-Mon-YYYY                -> style 106 after replacing hyphens with spaces
     YYYY/MM/DD [00:00:00]      -> style 111
   Numeric hyphen dates are treated as MM-DD-YYYY because the file contains
   examples such as 05-27-2023 (the second component cannot be a month).

   Account status assumptions:
     1 -> Active
     0 -> Inactive

   Negative credit limits and values such as Pending / NaN are set to NULL.
   Missing or invalid dates are set to NULL.
*/

IF OBJECT_ID(N'dbo.EnterpriseClients_Clean', N'U') IS NOT NULL
    DROP TABLE dbo.EnterpriseClients_Clean;
GO

;WITH Trimmed AS
(
    SELECT
        NULLIF(LTRIM(RTRIM(client_id)), '')         AS client_id,
        NULLIF(LTRIM(RTRIM(company_name)), '')      AS company_name,
        NULLIF(LTRIM(RTRIM(industry_vertical)), '') AS industry_vertical,
        NULLIF(LTRIM(RTRIM(account_tier)), '')      AS account_tier,
        NULLIF(LTRIM(RTRIM(hq_city)), '')           AS hq_city,
        NULLIF(LTRIM(RTRIM(credit_limit_inr)), '')  AS credit_text,
        NULLIF(LTRIM(RTRIM(onboarding_date)), '')   AS date_text,
        NULLIF(LTRIM(RTRIM(account_status)), '')    AS account_status
    FROM dbo.EnterpriseClients_Raw
),
Standardized AS
(
    SELECT
        client_id,
        company_name,

        CASE
            WHEN UPPER(industry_vertical) IN ('PHARMA', 'PHARMACEUTICALS')
                THEN 'Pharmaceuticals'
            WHEN UPPER(industry_vertical) = 'FMCG'
                THEN 'FMCG'
            WHEN UPPER(industry_vertical) = 'E-COMMERCE'
                THEN 'E-Commerce'
            ELSE industry_vertical
        END AS industry_vertical,

        CASE
            WHEN UPPER(account_tier) = 'ENTERPRISE' THEN 'Enterprise'
            WHEN UPPER(account_tier) = 'SMB' THEN 'SMB'
            WHEN UPPER(account_tier) = 'MID-MARKET' THEN 'Mid-Market'
            WHEN UPPER(account_tier) = 'STARTUP' THEN 'Startup'
            ELSE account_tier
        END AS account_tier,

        CASE
            WHEN UPPER(hq_city) = 'DELHI' THEN 'Delhi'
            WHEN UPPER(hq_city) = 'MUMBAI' THEN 'Mumbai'
            WHEN UPPER(hq_city) IN ('BANGLORE', 'BENGALURU') THEN 'Bengaluru'
            WHEN UPPER(hq_city) IN ('HYDRABAD', 'HYDERABAD') THEN 'Hyderabad'
            ELSE hq_city
        END AS hq_city,

        /* Remove currency labels, rupee signs, and thousands separators. */
        NULLIF(
            LTRIM(RTRIM(
                REPLACE(REPLACE(REPLACE(credit_text, 'INR', ''), N'₹', ''), ',', '')
            )),
            ''
        ) AS credit_text,

        date_text,

        CASE
            WHEN UPPER(account_status) = 'ACTIVE' THEN 'Active'
            WHEN UPPER(account_status) = 'SUSPENDED' THEN 'Suspended'
            WHEN UPPER(account_status) = 'CHURNED' THEN 'Churned'
            WHEN account_status = '1' THEN 'Active'
            WHEN account_status = '0' THEN 'Inactive'
            ELSE account_status
        END AS account_status
    FROM Trimmed
),
Converted AS
(
    SELECT
        client_id,
        company_name,
        industry_vertical,
        account_tier,
        hq_city,
        TRY_CONVERT(DECIMAL(18,2), credit_text) AS credit_numeric,

        CASE
            WHEN date_text LIKE '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'
                THEN TRY_CONVERT(DATE, date_text, 23)

            WHEN date_text LIKE '[0-9][0-9]/[0-9][0-9]/[0-9][0-9][0-9][0-9]'
                THEN TRY_CONVERT(DATE, date_text, 103)

            WHEN date_text LIKE '[0-9][0-9]-[0-9][0-9]-[0-9][0-9][0-9][0-9]'
                THEN TRY_CONVERT(DATE, date_text, 110)

            WHEN date_text LIKE '[0-9][0-9]-[A-Za-z][A-Za-z][A-Za-z]-[0-9][0-9][0-9][0-9]'
                THEN TRY_CONVERT(DATE, REPLACE(date_text, '-', ' '), 106)

            WHEN date_text LIKE '[0-9][0-9][0-9][0-9]/[0-9][0-9]/[0-9][0-9]%'
                THEN TRY_CONVERT(DATE, LEFT(date_text, 10), 111)

            ELSE NULL
        END AS onboarding_date,

        account_status
    FROM Standardized
),
Ranked AS
(
    SELECT
        client_id,
        company_name,
        industry_vertical,
        account_tier,
        hq_city,
        CASE WHEN credit_numeric >= 0 THEN credit_numeric ELSE NULL END AS credit_limit_inr,
        onboarding_date,
        account_status,

        /* Duplicate pairs in this file differ only by extra spaces / name casing.
           Prefer the normally mixed-case company name over the all-uppercase copy. */
        ROW_NUMBER() OVER
        (
            PARTITION BY client_id
            ORDER BY
                CASE
                    WHEN company_name COLLATE Latin1_General_100_BIN2 =
                         UPPER(company_name) COLLATE Latin1_General_100_BIN2
                    THEN 1 ELSE 0
                END,
                company_name
        ) AS row_num
    FROM Converted
    WHERE client_id IS NOT NULL
)
SELECT
    client_id,
    company_name,
    industry_vertical,
    account_tier,
    hq_city,
    credit_limit_inr,
    onboarding_date,
    account_status
INTO dbo.EnterpriseClients_Clean
FROM Ranked
WHERE row_num = 1;
GO

/* STEP 5 - Validate the cleaned table. */
SELECT
    COUNT(*) AS cleaned_row_count,
    COUNT(DISTINCT client_id) AS unique_client_ids,
    SUM(CASE WHEN credit_limit_inr IS NULL THEN 1 ELSE 0 END) AS null_credit_limits,
    SUM(CASE WHEN onboarding_date IS NULL THEN 1 ELSE 0 END) AS null_onboarding_dates
FROM dbo.EnterpriseClients_Clean;
GO

/* Check that no duplicate client IDs remain. This query should return no rows. */
SELECT client_id, COUNT(*) AS records_for_client
FROM dbo.EnterpriseClients_Clean
GROUP BY client_id
HAVING COUNT(*) > 1;
GO

/* Review standardized category values. */
SELECT industry_vertical, COUNT(*) AS client_count
FROM dbo.EnterpriseClients_Clean
GROUP BY industry_vertical
ORDER BY client_count DESC;
GO

SELECT account_tier, COUNT(*) AS client_count
FROM dbo.EnterpriseClients_Clean
GROUP BY account_tier
ORDER BY client_count DESC;
GO

SELECT hq_city, COUNT(*) AS client_count
FROM dbo.EnterpriseClients_Clean
GROUP BY hq_city
ORDER BY client_count DESC;
GO

SELECT account_status, COUNT(*) AS client_count
FROM dbo.EnterpriseClients_Clean
GROUP BY account_status
ORDER BY client_count DESC;
GO

/* View the first 20 cleaned records. */
SELECT TOP (20) *
FROM dbo.EnterpriseClients_Clean
ORDER BY client_id;
GO

/* Optional: export dbo.EnterpriseClients_Clean from SSMS using
   Tasks > Export Data, or save the SELECT results as a CSV file. */
