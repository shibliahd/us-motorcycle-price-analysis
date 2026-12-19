# US Motorcycle Price Analysis

**📊 [Live interactive dashboard](https://shibliahd.github.io/dashboards/motorcycles/)**: filter the data and hover any chart.

How fast do motorcycles lose value in the US, and which brands, types and mileages hold their price best? I used to launch and manage motorcycle brands (KTM and Royal Enfield) in Bangladesh, so I wanted to see how the US market prices the same bikes.

**Tools:** Python (combining messy files) · MySQL (string parsing, window functions, medians with ROW_NUMBER) · Python for charts

**Data:** 7,628 dealer listings from 6 brands (BMW, Ducati, KTM, Royal Enfield, Suzuki, Yamaha), 6,297 after cleaning

---

## Key findings

1. **A used bike keeps about 78% of its value at 4–5 years.** Compared with the new price of the same model, used bikes keep **94%** in their first year, **86%** at 2–3 years, **78%** at 4–5, **69%** at 6–8 and **54%** after 9 years.
2. **BMW loses value fastest.** A used BMW keeps **72%** of the new price, against **84–89%** for Yamaha, Ducati, Suzuki and KTM. At the same age (4–5 years), BMW keeps **68%** and Yamaha **91%**.
3. **Miles matter as much as age.** Bikes under 1,000 miles keep **91%**. Over 20,000 miles, they keep only **56%**.
4. **Touring bikes lose the most.** They keep **68%**, and cruisers **77%**. Standard, adventure, sport and off-road bikes all keep **85–87%**.
5. **Royal Enfield is the low-price entry in the US, and its market is still young.** Its median new price is **$5,299**, against **$8,099** for Yamaha and **$22,780** for BMW. **91%** of its listings are new bikes, and only 83 are used. Its used bikes keep **94%**, but they are mostly 0–3 years old, so it's too early to judge its resale value.

![Value kept by age](images/value_by_age.png)

![Value kept by brand](images/value_by_brand.png)

![Value kept by mileage](images/value_by_mileage.png)

![Value kept by segment](images/value_by_segment.png)

![New price by brand](images/new_price_by_brand.png)

## What I'd recommend

- **Dealers: price used bikes by mileage band, not only by age.** Value drops steadily with miles, and bikes over 20,000 miles need a much lower price to move.
- **Buyers looking for value: look at 3–5 year-old BMWs and touring bikes.** They sell at the deepest discounts to new.
- **Royal Enfield: start a certified pre-owned program.** Almost all its US listings are new bikes. A visible used market would show buyers that the bikes hold their value, which helps sell new ones.
- **KTM: use resale value in marketing.** It costs more than the Japanese brands, yet holds value about as well (84%).

---

## Business questions

1. How do new and used prices differ by brand?
2. How much value does a used bike keep as it gets older?
3. Which brands hold their value best?
4. Which types of bike hold their value best?
5. How much do miles ridden cut the price?
6. Where does each brand sit on price within each segment?

## Data

| | |
|---|---|
| Source | [USA Comprehensive Motorcycles Dataset 9k+](https://www.kaggle.com/datasets/joyshil0599/comprehensive-motorcycles-dataset) by Joy Shil, Kaggle |
| License | CC0: Public Domain |
| Type | Real dealer listings scraped from US motorcycle sale websites |
| Collected | April 2023 (one snapshot) |
| Rows | 7,628 raw, 6,297 after removing duplicates |
| One row is | One motorcycle for sale: brand, model, year, new or used, type, mileage, asking price |

Full field list: [docs/data-dictionary.md](docs/data-dictionary.md)

## How I cleaned the data

The raw files needed real work before any analysis:

| Problem | What I did |
|---|---|
| 6 files in Windows-1252 encoding, each with different column names | Combined them into one UTF-8 file with standard names ([prep/combine_files.py](prep/combine_files.py)) |
| 5 rows split into extra columns because long descriptions had unquoted commas | Joined the extra fields back into the description |
| 1,331 exact duplicate rows (the same listing scraped twice) | Kept one copy with `ROW_NUMBER()` |
| New/used, year, brand and type packed into one field: `New 2023 BMW Dual Sport` | Split it with string functions in SQL; handled 84 rows that start with "Used" |
| Prices and mileage stored as text (`$20,995`, `16,479 miles`) | Removed symbols and converted to numbers |
| 19 listings with "No Price Listed" or "Call For Price" | Set price to NULL and left them out of price analysis |
| One mileage of 999,999 (a placeholder) | Set to NULL |
| Model names typed in different ways (`R 1250 GS`, `R1250GS`) | Built a `model_key` (upper case, no spaces or symbols) to match them |
| 18 dealer types | Grouped into 8 segments |

## Method: measuring value kept

There's no original sticker price in the data. So for each used listing, I found new listings of the **same brand and model** in the data and took their median price. **Value kept = used price ÷ new price.** 1,380 of 3,081 priced used listings had a matching new model.

I use **medians**, not averages, because a few rare collector bikes are listed at $75,000–$100,000.

## Limits

- These are **asking prices**, not sale prices.
- Value kept compares with **today's** new price of the model, not the price the first owner paid. New prices have risen, so older bikes may look a little worse than they are.
- Only matched models are in the value-kept results. Older and discontinued models are under-represented.
- Royal Enfield has only 54 matched used bikes, almost all under 4 years old.
- It's one snapshot from April 2023, from dealer websites only.

## Repo structure

```
data/raw/                     the 6 original Kaggle files
prep/combine_files.py         combines them into data/motorcycles_combined.csv
sql/01_create_and_load.sql    raw table + LOAD DATA
sql/02_clean.sql              data-quality checks + clean "listings" table
sql/03_explore.sql            first look: mix, prices, ages
sql/04_analysis.sql           business questions (Q1–Q6)
images/                       charts used above
docs/data-dictionary.md       every field, raw and clean
```

## How to run it

1. Run `python prep/combine_files.py` from the repo folder.
2. In MySQL 8, run the SQL files in order: `01` → `04`.
