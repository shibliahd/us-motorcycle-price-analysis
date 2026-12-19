-- 03_explore.sql
-- First look at the clean data.

-- E1. Listings by brand: new vs used.
SELECT
    brand,
    COUNT(*)                                   AS listings,
    SUM(is_new)                                AS new_listings,
    COUNT(*) - SUM(is_new)                     AS used_listings,
    ROUND(100 * SUM(is_new) / COUNT(*), 1)     AS pct_new
FROM listings
GROUP BY brand
ORDER BY listings DESC;

-- E2. Listings by segment.
SELECT segment, COUNT(*) AS listings,
       ROUND(100 * COUNT(*) / (SELECT COUNT(*) FROM listings), 1) AS pct
FROM listings
GROUP BY segment
ORDER BY listings DESC;

-- E3. Price range, with the extremes, to spot errors.
SELECT MIN(price_usd) AS min_price, ROUND(AVG(price_usd)) AS avg_price, MAX(price_usd) AS max_price
FROM listings;

SELECT brand, bike, model_year, is_new, price_usd
FROM listings
WHERE price_usd IS NOT NULL
ORDER BY price_usd DESC
LIMIT 5;

-- E4. Used bikes by age.
SELECT
    CASE WHEN age_years <= 1  THEN '1. 0-1 yrs'
         WHEN age_years <= 3  THEN '2. 2-3 yrs'
         WHEN age_years <= 5  THEN '3. 4-5 yrs'
         WHEN age_years <= 8  THEN '4. 6-8 yrs'
         WHEN age_years <= 15 THEN '5. 9-15 yrs'
         ELSE '6. 16+ yrs' END                 AS age_band,
    COUNT(*)                                   AS used_listings
FROM listings
WHERE is_new = 0
GROUP BY age_band
ORDER BY age_band;
