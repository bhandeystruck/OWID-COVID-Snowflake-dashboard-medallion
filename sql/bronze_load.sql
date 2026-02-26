/*
  bronze_load.sql — Load raw OWID CSVs into Snowflake bronze tables

  Actions performed:
  - Infer schema from staged OWID CSV files and create raw JSON-like tables (`COVID_DEATHS`, `COVID_VACCINATIONS`).
  - COPY staged CSV files into the raw tables using the `COVID_CSV` file format.
  - Uses `ON_ERROR='CONTINUE'` to tolerate row-level issues during bulk load.
  - These tables are intended as bronze/raw landing tables; downstream scripts should cast and clean into silver tables.

  Notes: Ensure `@COVID_STAGE` and `COVID_CSV` file format are defined before running.
*/

CREATE OR REPLACE TABLE COVID_DEATHS
USING TEMPLATE (
  SELECT ARRAY_AGG(OBJECT_CONSTRUCT(*))
  FROM TABLE(
    INFER_SCHEMA(
      LOCATION => '@COVID_STAGE/CovidDeaths.csv',
      FILE_FORMAT => 'COVID_CSV'
    )
  )
);

COPY INTO COVID_DEATHS
FROM @COVID_STAGE
FILES = ('CovidDeaths.csv')
FILE_FORMAT = (FORMAT_NAME = 'COVID_CSV')
ON_ERROR = 'CONTINUE';

SELECT * FROM COVID_DB.PUBLIC.COVID_DEATHS
LIMIT 5;


CREATE OR REPLACE TABLE COVID_VACCINATIONS
USING TEMPLATE (
  SELECT ARRAY_AGG(OBJECT_CONSTRUCT(*))
  FROM TABLE(
    INFER_SCHEMA(
      LOCATION => '@COVID_STAGE/CovidVaccinations.csv',
      FILE_FORMAT => 'COVID_CSV'
    )
  )
);

COPY INTO COVID_VACCINATIONS
FROM @COVID_STAGE
FILES = ('CovidVaccinations.csv')
FILE_FORMAT = (FORMAT_NAME = 'COVID_CSV')
ON_ERROR = 'CONTINUE';


SELECT COUNT(*) FROM COVID_DEATHS;
SELECT COUNT(*) FROM COVID_VACCINATIONS;