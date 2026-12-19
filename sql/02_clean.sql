-- 02_clean.sql
-- Find the problems, then build one clean table: listings.

-- 1. Exact duplicate rows (the same listing scraped more than once).
SELECT COUNT(*) - COUNT(DISTINCT CONCAT_WS('|', brand, mileage, price, bike, type_and_year, description))
       AS duplicate_rows
FROM listings_raw;

-- 2. Listings without a price ("No Price Listed", "Call For Price").
SELECT price, COUNT(*) AS listings
FROM listings_raw
WHERE price NOT LIKE '$%'
GROUP BY price;

-- 3. Blank mileage, and an impossible placeholder value.
SELECT
    SUM(mileage = '' OR mileage IS NULL) AS blank_mileage,
    SUM(mileage = '999,999 miles')      AS placeholder_999999
FROM listings_raw;

-- 4. "type_and_year" packs four facts into one field:
--    "New 2023 BMW Dual Sport"  ->  new, 2023, BMW, Dual Sport
--    "2019 BMW Touring"         ->  used, 2019, BMW, Touring
--    "Used 2022 Royal Enfield Cruiser" (84 rows) has a "Used" prefix too.
SELECT
    SUM(TRIM(type_and_year) LIKE 'New %')   AS starts_new,
    SUM(TRIM(type_and_year) LIKE 'Used %')  AS starts_used,
    COUNT(*)                                AS total
FROM listings_raw;

-- Build the clean table.
DROP TABLE IF EXISTS listings;

CREATE TABLE listings AS
WITH dedup AS (
    SELECT r.*,
           ROW_NUMBER() OVER (
               PARTITION BY brand, mileage, price, bike, type_and_year, description
               ORDER BY brand) AS copy_num
    FROM listings_raw r
),
parsed AS (
    SELECT
        brand,
        TRIM(bike)                                                    AS bike,
        CASE WHEN TRIM(type_and_year) LIKE 'New %' THEN 1 ELSE 0 END  AS is_new,
        -- drop the "New " / "Used " prefix, leaving "2019 BMW Touring"
        CASE WHEN TRIM(type_and_year) LIKE 'New %'  THEN SUBSTR(TRIM(type_and_year), 5)
             WHEN TRIM(type_and_year) LIKE 'Used %' THEN SUBSTR(TRIM(type_and_year), 6)
             ELSE TRIM(type_and_year) END                             AS year_brand_type,
        price,
        mileage
    FROM dedup
    WHERE copy_num = 1
)
SELECT
    brand,
    bike,
    -- model key for matching used bikes to new ones: upper case, letters and digits only
    UPPER(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(bike, ' ', ''), '-', ''), '/', ''), '.', ''), '''', '')) AS model_key,
    is_new,
    CAST(SUBSTR(year_brand_type, 1, 4) AS UNSIGNED)                       AS model_year,
    -- the type is what is left after "2019 BMW ": skip the year, a space, the brand and a space
    SUBSTR(year_brand_type, 7 + LENGTH(brand))                            AS bike_type,
    CASE
        WHEN SUBSTR(year_brand_type, 7 + LENGTH(brand)) = 'Sportbike'                       THEN 'Sport'
        WHEN SUBSTR(year_brand_type, 7 + LENGTH(brand)) = 'Standard'                        THEN 'Standard'
        WHEN SUBSTR(year_brand_type, 7 + LENGTH(brand)) IN ('Dual Sport', 'Super Moto')     THEN 'Adventure / Dual sport'
        WHEN SUBSTR(year_brand_type, 7 + LENGTH(brand)) IN ('Cruiser', 'Custom')            THEN 'Cruiser'
        WHEN SUBSTR(year_brand_type, 7 + LENGTH(brand)) IN ('Touring', 'Sport Touring')     THEN 'Touring'
        WHEN SUBSTR(year_brand_type, 7 + LENGTH(brand)) IN ('Dirt Bike', 'Mx', 'Competition', 'Youth') THEN 'Off-road'
        WHEN SUBSTR(year_brand_type, 7 + LENGTH(brand)) = 'Classic / Vintage'               THEN 'Classic / Vintage'
        ELSE 'Other'   -- scooters, mopeds, trikes, e-bikes
    END                                                                   AS segment,
    -- data was collected in April 2023; 2024 models count as age 0
    GREATEST(2023 - CAST(SUBSTR(year_brand_type, 1, 4) AS UNSIGNED), 0)   AS age_years,
    CASE WHEN price LIKE '$%'
         THEN CAST(REPLACE(REPLACE(price, '$', ''), ',', '') AS UNSIGNED) END   AS price_usd,
    CASE WHEN mileage = '' OR mileage IS NULL OR mileage = '999,999 miles' THEN NULL
         ELSE CAST(REPLACE(REPLACE(mileage, ' miles', ''), ',', '') AS UNSIGNED) END AS miles
FROM parsed;

-- Check the result.
SELECT
    COUNT(*)                     AS listings,
    SUM(is_new)                  AS new_listings,
    SUM(price_usd IS NULL)       AS no_price,
    SUM(miles IS NULL)           AS no_mileage,
    MIN(model_year)              AS oldest_year,
    MAX(model_year)              AS newest_year
FROM listings;

-- Every type should map to a segment; this lists the raw types behind each one.
SELECT segment, bike_type, COUNT(*) AS listings
FROM listings
GROUP BY segment, bike_type
ORDER BY segment, listings DESC;
