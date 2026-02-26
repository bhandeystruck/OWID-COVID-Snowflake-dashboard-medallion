/*
  setup.sql — Snowflake setup for OWID COVID data

  Actions performed:
  - Create database and schema objects and set warehouse/schema context.
  - Define a CSV `FILE FORMAT` and a `STAGE` for incoming OWID CSV files.
  - Infer schema from CSVs to build raw JSON-like tables (`COVID_DEATHS`, `COVID_VACCINATIONS`).
  - COPY CSV files into the raw tables (with `ON_ERROR='CONTINUE'`).
  
  Notes:
  - Update warehouse, stage, and file paths to match your environment before running.
  - This script is intended for Snowflake SQL; adjust dialect-specific bits if needed.
*/

CREATE OR REPLACE DATABASE COVID_DB;
CREATE OR REPLACE SCHEMA COVID_DB.PUBLIC;

USE WAREHOUSE COVID_WH;
USE DATABASE COVID_DB;
USE SCHEMA PUBLIC;

CREATE OR REPLACE FILE FORMAT COVID_CSV
  TYPE = CSV
  SKIP_HEADER = 1
  FIELD_OPTIONALLY_ENCLOSED_BY = '"'
  NULL_IF = ('', 'NA', 'N/A', 'null', 'NULL')
  TRIM_SPACE = TRUE
  ERROR_ON_COLUMN_COUNT_MISMATCH = FALSE;

CREATE OR REPLACE STAGE COVID_STAGE
  FILE_FORMAT = COVID_CSV;


