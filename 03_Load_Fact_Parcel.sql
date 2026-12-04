USE LogisticsAnalyticsDB;
GO

TRUNCATE TABLE prod.fact_parcel;

INSERT INTO prod.fact_parcel (
    parcel_id,
    shipment_id,
    cargo_category,
    package_count,
    actual_weight_kg,
    volumetric_weight_kg,
    chargeable_weight_kg,
    is_insured,
    handling_code
)
SELECT 
    parcel_id,
    shipment_id,
    cargo_category,
    package_count,
    actual_weight_kg,
    volumetric_weight_kg,
    chargeable_weight_kg,
    is_insured,
    handling_code
FROM stg.fact_parcel;  
DROP TABLE stg.fact_parcel;

SELECT COUNT(*) AS Total_Rows FROM prod.fact_parcel;
SELECT TOP 10 * FROM prod.fact_parcel;
