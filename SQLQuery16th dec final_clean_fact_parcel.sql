USE LogisticsAnalyticsDB;
GO

-- 1. Purana data clear karein
IF OBJECT_ID('prod.fact_parcel', 'U') IS NOT NULL 
    TRUNCATE TABLE prod.fact_parcel;
GO

-- 2. Final clean CSV ko direct prod.fact_parcel mein load karein
BULK INSERT prod.fact_parcel
FROM 'C:\Users\DELL\Downloads\SDLC PROJECT\clean_fact_parcel_final.csv'
WITH (
    FORMAT          = 'CSV',
    FIRSTROW        = 2,
    FIELDTERMINATOR = ',',
    ROWTERMINATOR   = '0x0a',
    TABLOCK
);
GO

-- 3. Final Verification Audit (2,13,500 rows & 0 nulls check)
SELECT 
    COUNT(*)                                                      AS Total_Clean_Rows,
    COUNT(DISTINCT parcel_id)                                     AS Unique_Parcels,
    SUM(CASE WHEN package_count IS NULL THEN 1 ELSE 0 END)        AS Null_Packages,
    SUM(CASE WHEN actual_weight_kg IS NULL THEN 1 ELSE 0 END)     AS Null_Actual_Wt,
    SUM(CASE WHEN volumetric_weight_kg IS NULL THEN 1 ELSE 0 END) AS Null_Volumetric_Wt,
    SUM(CASE WHEN chargeable_weight_kg IS NULL THEN 1 ELSE 0 END) AS Null_Chargeable_Wt,
    ROUND(SUM(chargeable_weight_kg), 2)                           AS Total_Chargeable_Weight_Kg
FROM prod.fact_parcel;
GO
select * from prod.fact_parcel;
GO
IF OBJECT_ID('prod.vw_fact_parcel_dashboard', 'V') IS NOT NULL
    DROP VIEW prod.vw_fact_parcel_dashboard;
GO

CREATE VIEW prod.vw_fact_parcel_dashboard AS
SELECT 
    -- Original 9 Clean Columns
    parcel_id,
    shipment_id,
    cargo_category,
    package_count,
    actual_weight_kg,
    volumetric_weight_kg,
    chargeable_weight_kg,
    is_insured,
    handling_code,

    -- 1. billing_basis
    CASE 
        WHEN volumetric_weight_kg > actual_weight_kg THEN 'Volumetric Billed'
        WHEN actual_weight_kg > volumetric_weight_kg THEN 'Actual Billed'
        ELSE 'Equal Weight'
    END AS billing_basis,

    -- 2. volumetric_uplift_kg
    ROUND(chargeable_weight_kg - actual_weight_kg, 2) AS volumetric_uplift_kg,

    -- 3. weight_tier
    CASE 
        WHEN chargeable_weight_kg < 5 THEN 'Light (< 5 kg)'
        WHEN chargeable_weight_kg BETWEEN 5 AND 25 THEN 'Medium (5-25 kg)'
        WHEN chargeable_weight_kg > 25 AND chargeable_weight_kg <= 100 THEN 'Heavy (25-100 kg)'
        ELSE 'Freight (> 100 kg)'
    END AS weight_tier,

    -- 4. risk_exposure_flag
    CASE 
        WHEN handling_code IN ('FRAG', 'COLD', 'HAZ') AND is_insured = 'No' 
            THEN 'High Risk - Uninsured'
        WHEN handling_code IN ('FRAG', 'COLD', 'HAZ') AND is_insured = 'Yes' 
            THEN 'High Risk - Insured'
        ELSE 'Standard Risk'
    END AS risk_exposure_flag
FROM prod.fact_parcel;
GO

-- Verify output
SELECT * FROM prod.vw_fact_parcel_dashboard;
GO