USE LogisticsAnalyticsDB;
GO
SELECT COUNT(*) AS raw_rows FROM stg.[08_parcel_packages];
GO
DROP TABLE IF EXISTS prod.fact_parcel;
WITH step1_clean AS (
SELECT
UPPER(LTRIM(RTRIM(parcel_id))) AS parcel_id,
        COALESCE(NULLIF(UPPER(LTRIM(RTRIM(shipment_id))), ''), 'SHP-UNK') AS shipment_id,
        CASE UPPER(LTRIM(RTRIM(cargo_category)))
            WHEN 'ELECTRONICS'     THEN 'Electronics'
            WHEN 'AUTO SPARES'     THEN 'Auto Spares'
            WHEN 'FRAGILE GLASS'   THEN 'Fragile Glass'
            WHEN 'PHARMA COLD-BOX' THEN 'Pharma Cold-Box'
            WHEN 'APPAREL CARTON'  THEN 'Apparel Carton'
            WHEN 'HEAVY MACHINERY' THEN 'Heavy Machinery'
            WHEN 'FMCG PALLET'     THEN 'FMCG Pallet'
            WHEN 'DOCUMENTS'       THEN 'Documents'
            ELSE 'Unknown'
END AS cargo_category,

CASE
            WHEN TRY_CONVERT(INT, TRY_CONVERT(FLOAT, LTRIM(RTRIM(package_count)))) >= 1
            THEN TRY_CONVERT(INT, TRY_CONVERT(FLOAT, LTRIM(RTRIM(package_count))))
            ELSE NULL
        END AS package_count,
CASE
             WHEN TRY_CONVERT(DECIMAL(10,2), LTRIM(RTRIM(actual_weight_kg))) > 0
             AND TRY_CONVERT(DECIMAL(10,2), LTRIM(RTRIM(actual_weight_kg))) < 99999
            THEN TRY_CONVERT(DECIMAL(10,2), LTRIM(RTRIM(actual_weight_kg)))
            ELSE NULL
        END AS actual_weight_kg,
CASE
WHEN TRY_CONVERT(DECIMAL(10,2), LTRIM(RTRIM(volumetric_weight_kg))) > 0
             AND TRY_CONVERT(DECIMAL(10,2), LTRIM(RTRIM(volumetric_weight_kg))) < 99999
            THEN TRY_CONVERT(DECIMAL(10,2), LTRIM(RTRIM(volumetric_weight_kg)))
            ELSE NULL
        END AS volumetric_weight_kg,
CASE UPPER(LTRIM(RTRIM(is_insured)))
            WHEN 'Y'   THEN 'Yes'
            WHEN 'YES' THEN 'Yes'
            WHEN '1'   THEN 'Yes'
            WHEN 'N'   THEN 'No'
            WHEN 'NO'  THEN 'No'
            WHEN '0'   THEN 'No'
            ELSE 'Unknown'
        END AS is_insured,
COALESCE(NULLIF(UPPER(LTRIM(RTRIM(handling_code))), ''), 'UNKNOWN') AS handling_code
    FROM stg.[08_parcel_packages]
    WHERE NULLIF(LTRIM(RTRIM(parcel_id)), '') IS NOT NULL
),
deduped AS (
   SELECT *,
ROW_NUMBER() OVER (
            PARTITION BY parcel_id
            ORDER BY (
                CASE WHEN cargo_category <> 'Unknown' THEN 1 ELSE 0 END +
                CASE WHEN package_count IS NOT NULL THEN 1 ELSE 0 END +
                CASE WHEN actual_weight_kg IS NOT NULL THEN 1 ELSE 0 END +
                CASE WHEN volumetric_weight_kg IS NOT NULL THEN 1 ELSE 0 END
            ) DESC
        ) AS rn
    FROM step1_clean
)
SELECT
    parcel_id,
    shipment_id,
    cargo_category,
    package_count,
    actual_weight_kg,
    volumetric_weight_kg,
    CASE
        WHEN actual_weight_kg IS NULL AND volumetric_weight_kg IS NULL THEN NULL
        WHEN COALESCE(actual_weight_kg, 0) >= COALESCE(volumetric_weight_kg, 0) THEN actual_weight_kg
        ELSE volumetric_weight_kg
    END AS chargeable_weight_kg,
    is_insured,
    handling_code
INTO prod.fact_parcel
FROM deduped
WHERE rn = 1;

ALTER TABLE prod.fact_parcel ALTER COLUMN parcel_id NVARCHAR(50) NOT NULL;
ALTER TABLE prod.fact_parcel ADD CONSTRAINT PK_fact_parcel PRIMARY KEY (parcel_id);

SELECT COUNT(*) AS clean_parcel_rows FROM prod.fact_parcel;
SELECT TOP 10 * FROM prod.fact_parcel;