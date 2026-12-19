-- 04_analysis.sql
-- Business questions. MySQL has no MEDIAN(), so medians use the
-- ROW_NUMBER() pattern: rank the rows, then average the middle one or two.
-- I use medians, not averages, because a few rare collector bikes cost $75K-$100K.

-- Q1. Median asking price by brand, new vs used.
WITH ranked AS (
    SELECT brand, is_new, price_usd,
           ROW_NUMBER() OVER (PARTITION BY brand, is_new ORDER BY price_usd) AS rn,
           COUNT(*)     OVER (PARTITION BY brand, is_new)                    AS n
    FROM listings
    WHERE price_usd IS NOT NULL
)
SELECT brand,
       CASE WHEN is_new = 1 THEN 'New' ELSE 'Used' END AS condition_,
       MAX(n)                                           AS listings,
       ROUND(AVG(price_usd))                            AS median_price
FROM ranked
WHERE rn IN ((n + 1) DIV 2, (n + 2) DIV 2)
GROUP BY brand, is_new
ORDER BY brand, is_new DESC;

-- Q2. How much value does a used bike keep?
--     I match each used listing to the median NEW price of the same model
--     (same brand and model name) in this data, then take used price / new price.
--     This compares with today's new price, not the original sticker price.
DROP TABLE IF EXISTS new_prices;
CREATE TABLE new_prices AS
WITH ranked AS (
    SELECT brand, model_key, price_usd,
           ROW_NUMBER() OVER (PARTITION BY brand, model_key ORDER BY price_usd) AS rn,
           COUNT(*)     OVER (PARTITION BY brand, model_key)                    AS n
    FROM listings
    WHERE is_new = 1 AND price_usd IS NOT NULL
)
SELECT brand, model_key, AVG(price_usd) AS new_median, MAX(n) AS new_listings
FROM ranked
WHERE rn IN ((n + 1) DIV 2, (n + 2) DIV 2)
GROUP BY brand, model_key;

DROP TABLE IF EXISTS used_matched;
CREATE TABLE used_matched AS
SELECT
    u.brand, u.bike, u.segment, u.model_year, u.age_years, u.miles, u.price_usd,
    p.new_median,
    u.price_usd / p.new_median AS value_kept,
    CASE WHEN u.age_years <= 1 THEN '1. 0-1 yrs'
         WHEN u.age_years <= 3 THEN '2. 2-3 yrs'
         WHEN u.age_years <= 5 THEN '3. 4-5 yrs'
         WHEN u.age_years <= 8 THEN '4. 6-8 yrs'
         ELSE '5. 9+ yrs' END                     AS age_band,
    CASE WHEN u.miles IS NULL   THEN NULL
         WHEN u.miles <= 1000   THEN '1. Under 1K'
         WHEN u.miles <= 5000   THEN '2. 1K-5K'
         WHEN u.miles <= 10000  THEN '3. 5K-10K'
         WHEN u.miles <= 20000  THEN '4. 10K-20K'
         ELSE '5. Over 20K' END                   AS mileage_band
FROM listings u
JOIN new_prices p ON p.brand = u.brand AND p.model_key = u.model_key
WHERE u.is_new = 0 AND u.price_usd IS NOT NULL;

-- How many used listings could be matched?
SELECT
    (SELECT COUNT(*) FROM listings WHERE is_new = 0 AND price_usd IS NOT NULL) AS used_with_price,
    (SELECT COUNT(*) FROM used_matched)                                         AS matched;

-- Q2a. Value kept by age (all brands).
WITH ranked AS (
    SELECT age_band, value_kept,
           ROW_NUMBER() OVER (PARTITION BY age_band ORDER BY value_kept) AS rn,
           COUNT(*)     OVER (PARTITION BY age_band)                     AS n
    FROM used_matched
)
SELECT age_band, MAX(n) AS listings, ROUND(100 * AVG(value_kept), 1) AS median_pct_kept
FROM ranked
WHERE rn IN ((n + 1) DIV 2, (n + 2) DIV 2)
GROUP BY age_band
ORDER BY age_band;

-- Q2b. Value kept by brand (all ages).
WITH ranked AS (
    SELECT brand, value_kept,
           ROW_NUMBER() OVER (PARTITION BY brand ORDER BY value_kept) AS rn,
           COUNT(*)     OVER (PARTITION BY brand)                     AS n
    FROM used_matched
)
SELECT brand, MAX(n) AS listings, ROUND(100 * AVG(value_kept), 1) AS median_pct_kept
FROM ranked
WHERE rn IN ((n + 1) DIV 2, (n + 2) DIV 2)
GROUP BY brand
ORDER BY median_pct_kept DESC;

-- Q2c. Value kept by brand at 4-5 years old (same age, fair comparison).
WITH ranked AS (
    SELECT brand, value_kept,
           ROW_NUMBER() OVER (PARTITION BY brand ORDER BY value_kept) AS rn,
           COUNT(*)     OVER (PARTITION BY brand)                     AS n
    FROM used_matched
    WHERE age_band = '3. 4-5 yrs'
)
SELECT brand, MAX(n) AS listings, ROUND(100 * AVG(value_kept), 1) AS median_pct_kept
FROM ranked
WHERE rn IN ((n + 1) DIV 2, (n + 2) DIV 2)
GROUP BY brand
ORDER BY median_pct_kept DESC;

-- Q3. Value kept by segment.
WITH ranked AS (
    SELECT segment, value_kept,
           ROW_NUMBER() OVER (PARTITION BY segment ORDER BY value_kept) AS rn,
           COUNT(*)     OVER (PARTITION BY segment)                     AS n
    FROM used_matched
)
SELECT segment, MAX(n) AS listings, ROUND(100 * AVG(value_kept), 1) AS median_pct_kept
FROM ranked
WHERE rn IN ((n + 1) DIV 2, (n + 2) DIV 2)
GROUP BY segment
HAVING MAX(n) >= 30
ORDER BY median_pct_kept DESC;

-- Q4. Value kept by mileage.
WITH ranked AS (
    SELECT mileage_band, value_kept,
           ROW_NUMBER() OVER (PARTITION BY mileage_band ORDER BY value_kept) AS rn,
           COUNT(*)     OVER (PARTITION BY mileage_band)                     AS n
    FROM used_matched
    WHERE mileage_band IS NOT NULL
)
SELECT mileage_band, MAX(n) AS listings, ROUND(100 * AVG(value_kept), 1) AS median_pct_kept
FROM ranked
WHERE rn IN ((n + 1) DIV 2, (n + 2) DIV 2)
GROUP BY mileage_band
ORDER BY mileage_band;

-- Q5. Price ladder: median NEW price by brand and segment (segments with 10+ new listings).
WITH ranked AS (
    SELECT brand, segment, price_usd,
           ROW_NUMBER() OVER (PARTITION BY brand, segment ORDER BY price_usd) AS rn,
           COUNT(*)     OVER (PARTITION BY brand, segment)                    AS n
    FROM listings
    WHERE is_new = 1 AND price_usd IS NOT NULL
)
SELECT segment, brand, MAX(n) AS new_listings, ROUND(AVG(price_usd)) AS median_new_price
FROM ranked
WHERE rn IN ((n + 1) DIV 2, (n + 2) DIV 2)
GROUP BY segment, brand
HAVING MAX(n) >= 10
ORDER BY segment, median_new_price;

-- Q6. Most-listed models (new and used together).
SELECT brand, model_key, MIN(bike) AS example_name, COUNT(*) AS listings,
       SUM(is_new) AS new_listings
FROM listings
GROUP BY brand, model_key
ORDER BY listings DESC
LIMIT 10;
