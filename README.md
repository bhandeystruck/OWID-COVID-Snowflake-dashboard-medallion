# COVID-19 Analytics in Snowflake (Bronze → Silver → Gold + Dashboard)

## Overview
This project loads two COVID-19 datasets (deaths/cases and vaccinations) into Snowflake, normalizes them into a clean “Silver” layer, builds a “Gold” fact table plus dashboard marts, and uses those marts to create a Snowsight dashboard.

The end result is a reproducible pipeline and a set of tables/views designed specifically for fast dashboard queries.

## Data
Source files (CSV):
- `data/raw/CovidDeaths.csv`
- `data/raw/CovidVaccinations.csv`

These files were loaded into Snowflake and initially landed into raw tables with generic column names (`"c1"`, `"c2"`, ...). The Silver layer converts those raw columns into named, typed fields.

## Architecture
Layers:
- Bronze (raw landing): as-loaded tables with minimal assumptions.
- Silver (cleaned): renamed columns, typed values (dates/numbers), header-row removed.
- Gold (analytics): joined daily fact table + marts designed for dashboards.

Object flow:
1. BRONZE TABLES
   - `COVID_DB.PUBLIC.COVID_DEATHS`
   - `COVID_DB.PUBLIC.COVID_VACCINATIONS`

2. SILVER TABLES
   - `COVID_DB.PUBLIC.SILVER_COVID_DEATHS`
   - `COVID_DB.PUBLIC.SILVER_COVID_VACCINATIONS`

3. GOLD FACT TABLE
   - `COVID_DB.PUBLIC.GOLD_COVID_DAILY`

4. GOLD MART VIEWS (dashboard-friendly shapes)
   - `COVID_DB.PUBLIC.MART_COUNTRY_LATEST`
   - `COVID_DB.PUBLIC.MART_GLOBAL_DAILY`
   - `COVID_DB.PUBLIC.MART_GLOBAL_KPIS`
   - `COVID_DB.PUBLIC.MART_COUNTRY_PEAKS`

## Why separate Gold marts
Dashboards need different “shapes” of data:
- KPI tiles want a single row of precomputed totals.
- Trend charts want one row per date.
- Rankings want one row per country for the latest available day.
- Peak-wave charts want one row per country with max 7-day averages.

If every chart computes joins, window functions, and “latest-date” logic on the fly, the dashboard gets slower and definitions drift across tiles. The marts make tiles fast, consistent, and easy to maintain.

## Setup and Run Order

### 1) Create database objects
Create warehouse/database/schema and (if you’re loading via stage) file format/stage.

Run: `sql/setup.sql`

### 2) Load Bronze tables
Load the CSVs into the two Bronze tables.

If you used Snowsight load wizard, this step is already done.
If you scripted it, keep your COPY/PUT commands in: `sql/bronze_load.sql`

Bronze tables:
- `COVID_DB.PUBLIC.COVID_DEATHS`
- `COVID_DB.PUBLIC.COVID_VACCINATIONS`

Note: Bronze columns may appear as quoted lowercase names like `"c1"` and must be referenced with quotes.

### 3) Build Silver tables
Silver tables rename `"c#"` columns into meaningful names and convert types safely using `TO_VARCHAR` + `TRY_TO_NUMBER` / `TRY_TO_DATE` to handle mixed input types.

Run: `sql/silver_transform.sql`

Silver tables:
- `COVID_DB.PUBLIC.SILVER_COVID_DEATHS`
- `COVID_DB.PUBLIC.SILVER_COVID_VACCINATIONS`

### 4) Build Gold fact table
The Gold daily fact table joins deaths + vaccinations by location and date, and precomputes key metrics used by the dashboard (CFR, 7-day averages, rolling vaccination totals and %).

Run: `sql/gold_fact.sql`

Gold fact:
- `COVID_DB.PUBLIC.GOLD_COVID_DAILY`

### 5) Build Gold marts (views)
These views power the dashboard tiles and keep queries fast and consistent.

Run: `sql/gold_marts.sql`

Marts:
- `MART_COUNTRY_LATEST` (one row per country, latest available date)
- `MART_GLOBAL_DAILY` (one row per date, global totals + 7-day averages)
- `MART_GLOBAL_KPIS` (single row for KPI tiles)
- `MART_COUNTRY_PEAKS` (one row per country, peak 7-day averages)

## Dashboard (Snowsight)
The dashboard is built directly in Snowsight using the marts and Gold fact table.

Global Overview tiles (example set):
1. Total Cases (Latest)            → `MART_GLOBAL_KPIS`
2. Total Deaths (Latest)           → `MART_GLOBAL_KPIS`
3. Case Fatality Rate (Latest %)   → `MART_GLOBAL_KPIS`
4. Total Vaccinations (Latest)     → `MART_GLOBAL_KPIS`
5. Vaccination Coverage (Latest %) → `MART_GLOBAL_KPIS` (weighted or unweighted, depending on view definition)
6. Global New Cases (7-day avg)    → `MART_GLOBAL_DAILY` (line)
7. Global New Deaths (7-day avg)   → `MART_GLOBAL_DAILY` (line)
8. Top 10 Total Cases (Latest)     → `MART_COUNTRY_LATEST` (bar)
9. Top 10 Total Deaths (Latest)    → `MART_COUNTRY_LATEST` (bar)
10. Top 10 Vaccinated % (Latest)   → `MART_COUNTRY_LATEST` (bar)

Tile query snippets and notes can be kept in:
- `dashboard/snowsight_tiles.md`

## Notes / Assumptions
- Key join for deaths ↔ vaccinations is `(LOCATION, REPORT_DATE)`.
- `ROLLING_VAX_PCT_POP` is computed using cumulative `NEW_VACCINATIONS` divided by population. In some datasets, `PEOPLE_VACCINATED` can be used directly; this project uses a consistent rolling approach from new vaccinations.
- CFR here is computed as `TOTAL_DEATHS / TOTAL_CASES * 100` (case fatality rate), not infection fatality rate.

## Reproducibility checks
After running all scripts:
- `SELECT COUNT(*) FROM GOLD_COVID_DAILY;`
- `SELECT COUNT(*) FROM MART_COUNTRY_LATEST;`
- `SELECT * FROM MART_GLOBAL_KPIS;`
- Confirm `MIN(REPORT_DATE)` and `MAX(REPORT_DATE)` look correct in `GOLD_COVID_DAILY`.

## Repository layout
Recommended structure:
- `data/raw/`        CSV inputs
- `sql/`             setup + transforms + marts
- `dashboard/`       tile queries and screenshots
- `README.md`        this file