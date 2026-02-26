/*
  gold_facts.sql — Build gold-level daily fact table for analytics

  Actions performed:
  - Reads cleaned `SILVER_COVID_DEATHS` and `SILVER_COVID_VACCINATIONS` tables.
  - Produces `GOLD_COVID_DAILY` with joined vaccination data, derived metrics, and windowed aggregates
    (7-day averages and cumulative vaccinations expressed as percent of population).
  - Includes simple sanity SELECTs at the end for quick row counts and sample inspection.

  Notes:
  - Ensure silver tables are up-to-date before running this transformation.
  - Window functions assume one row per (location, report_date); deduplicate upstream if needed.
*/

CREATE OR REPLACE TABLE GOLD_COVID_DAILY AS
SELECT
  d.ISO_CODE,
  d.CONTINENT,
  d.LOCATION,
  d.REPORT_DATE,
  d.POPULATION,

  -- cases/deaths
  d.TOTAL_CASES,
  d.NEW_CASES,
  d.TOTAL_DEATHS,
  d.NEW_DEATHS,

  -- vaccinations (joined)
  v.NEW_VACCINATIONS,
  v.TOTAL_VACCINATIONS,
  v.PEOPLE_VACCINATED,
  v.PEOPLE_FULLY_VACCINATED,

  -- derived metrics
  (d.TOTAL_DEATHS / NULLIF(d.TOTAL_CASES, 0)) * 100 AS CASE_FATALITY_PCT,

  -- 7-day moving averages (per country)
  AVG(d.NEW_CASES) OVER (
    PARTITION BY d.LOCATION
    ORDER BY d.REPORT_DATE
    ROWS BETWEEN 6 PRECEDING AND CURRENT ROW
  ) AS NEW_CASES_7D_AVG,

  AVG(d.NEW_DEATHS) OVER (
    PARTITION BY d.LOCATION
    ORDER BY d.REPORT_DATE
    ROWS BETWEEN 6 PRECEDING AND CURRENT ROW
  ) AS NEW_DEATHS_7D_AVG,

  -- rolling vaccinations (per country)
  SUM(COALESCE(v.NEW_VACCINATIONS, 0)) OVER (
    PARTITION BY d.LOCATION
    ORDER BY d.REPORT_DATE
  ) AS ROLLING_VACCINATIONS,

  (SUM(COALESCE(v.NEW_VACCINATIONS, 0)) OVER (
    PARTITION BY d.LOCATION
    ORDER BY d.REPORT_DATE
  ) / NULLIF(d.POPULATION, 0)) * 100 AS ROLLING_VAX_PCT_POP

FROM SILVER_COVID_DEATHS d
LEFT JOIN SILVER_COVID_VACCINATIONS v
  ON d.LOCATION = v.LOCATION
 AND d.REPORT_DATE = v.REPORT_DATE
WHERE d.CONTINENT IS NOT NULL
  AND d.REPORT_DATE IS NOT NULL;

SELECT COUNT(*) AS Total_Rows FROM GOLD_COVID_DAILY;

SELECT *
FROM GOLD_COVID_DAILY
LIMIT 10;
