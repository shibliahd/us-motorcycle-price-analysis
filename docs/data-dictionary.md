# Data dictionary

## Raw files (`data/raw/`)

Six CSV files, one per brand, saved in Windows-1252 encoding. Each has 5 columns, but the header names differ between files.

| Column (as in BMW file) | What it holds | Example |
|---|---|---|
| mileage | Miles ridden, as text. Blank for most new bikes. | `16,479 miles` |
| price | Asking price, as text | `$20,995` or `No Price Listed` |
| Bike | Model name as the dealer typed it | `K 1600 B Grand America` |
| Types and Used Time | New/used, model year, brand and type in one field | `New 2023 BMW Dual Sport`, `2019 BMW Touring` |
| description | Free-text dealer description. Often blank. | |

## Combined file (`data/motorcycles_combined.csv`)

Made by `prep/combine_files.py`. Same 5 columns with standard names (`mileage, price, bike, type_and_year, description`) plus `brand`, taken from the file name. UTF-8, 7,628 rows.

## Clean table (`listings`, built in `sql/02_clean.sql`)

6,297 rows after removing 1,331 exact duplicates.

| Column | Type | How it was made |
|---|---|---|
| brand | text | From the file name: BMW, Ducati, KTM, Royal Enfield, Suzuki, Yamaha |
| bike | text | Model name, trimmed |
| model_key | text | Model name in upper case with spaces and `- / . '` removed. Used to match used bikes to new ones (`R 1250 GS` and `R1250GS` both become `R1250GS`) |
| is_new | 0/1 | 1 if the type field starts with "New" |
| model_year | integer | First 4 digits after any "New"/"Used" prefix |
| bike_type | text | The dealer's type, e.g. Sportbike, Dual Sport, Touring |
| segment | text | Types grouped into 8 segments: Sport, Standard, Adventure / Dual sport, Cruiser, Touring, Off-road, Classic / Vintage, Other |
| age_years | integer | 2023 minus model year (data collected April 2023). 2024 models count as 0 |
| price_usd | integer | Price without `$` and commas. NULL for "No Price Listed" and "Call For Price" (19 rows) |
| miles | integer | Mileage without text and commas. NULL if blank or the `999,999` placeholder |

## Analysis tables (built in `sql/04_analysis.sql`)

| Table | One row is | Key columns |
|---|---|---|
| new_prices | One model of one brand | median price of its new listings |
| used_matched | One used listing whose model also has new listings (1,380 rows) | `value_kept` = used price ÷ new median price, `age_band`, `mileage_band` |
