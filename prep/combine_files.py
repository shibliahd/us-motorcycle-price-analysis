"""Combine the six brand files into one clean-encoded CSV for MySQL.

The Kaggle files have three problems that stop a plain LOAD DATA:
  1. They are saved in Windows-1252, not UTF-8.
  2. Each file names its columns differently ("Bike", "BIke name", "Types ", ...).
  3. In 5 rows (BMW and Ducati) a long description has commas that were not
     quoted, so the row splits into 6-11 fields instead of 5.

This script fixes only those three things and adds the brand from the file name.
All other cleaning (types, prices, mileage, duplicates) happens in SQL.

Run from the repo folder:  python prep/combine_files.py
"""
import csv
from pathlib import Path

RAW = Path("data/raw")
OUT = Path("data/motorcycles_combined.csv")
FILES = {
    "BMW": "BMW_bike.csv",
    "Ducati": "ducatti_bike.csv",
    "KTM": "KTM_bike.csv",
    "Royal Enfield": "Royal_Enfield_Standard_bike.csv",
    "Suzuki": "Suzuki_bike.csv",
    "Yamaha": "Yamaha_bike.csv",
}

rows, fixed = [], 0
for brand, name in FILES.items():
    with open(RAW / name, encoding="cp1252", newline="") as f:
        reader = csv.reader(f)
        next(reader)  # each file has its own header names; we use one standard set
        for r in reader:
            if len(r) > 5:  # description spilled into extra fields: join it back
                r = r[:4] + [",".join(r[4:])]
                fixed += 1
            mileage, price, bike, type_and_year, description = (v.replace("\xa0", " ").strip() for v in r)
            description = " ".join(description.split())  # one line, single spaces
            rows.append([brand, mileage, price, bike, type_and_year, description])

with open(OUT, "w", encoding="utf-8", newline="") as f:
    w = csv.writer(f, quoting=csv.QUOTE_MINIMAL, lineterminator="\n")
    w.writerow(["brand", "mileage", "price", "bike", "type_and_year", "description"])
    w.writerows(rows)

print(f"{len(rows):,} rows written to {OUT} ({fixed} split rows repaired)")
