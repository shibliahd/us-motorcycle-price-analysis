-- 01_create_and_load.sql
-- Create the raw table and load the combined CSV into MySQL 8.
-- Source: USA Comprehensive Motorcycles Dataset 9k+, Joy Shil, Kaggle (CC0).
-- First run prep/combine_files.py: it joins the 6 brand files into one UTF-8 CSV.

CREATE DATABASE IF NOT EXISTS motorcycles;
USE motorcycles;

DROP TABLE IF EXISTS listings_raw;

-- Everything loads as text first. Prices and mileage come with "$", commas and
-- "miles", and some say "No Price Listed", so they are converted in 02_clean.sql.
CREATE TABLE listings_raw (
    brand          VARCHAR(20),
    mileage        VARCHAR(30),
    price          VARCHAR(30),
    bike           VARCHAR(120),
    type_and_year  VARCHAR(80),
    description    TEXT
);

-- In MySQL Workbench, turn on local_infile first:  SET GLOBAL local_infile = 1;
LOAD DATA LOCAL INFILE 'data/motorcycles_combined.csv'
INTO TABLE listings_raw
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES;

-- Check: 7,628 rows, by brand.
SELECT brand, COUNT(*) AS listings
FROM listings_raw
GROUP BY brand
ORDER BY brand;
