# SQL Layer (T-SQL): Microsoft SQL Server 2019+ / Azure SQL Database

The ETL and star schema behind the Power BI model, written in T-SQL for SQL Server and Azure SQL, the database most Power BI teams report from.

## Architecture

```
CSV exports (../data)  ──BULK INSERT──▶  stg.*  ──dw.usp_load_batch_quality──▶  dw.* (star schema)  ──views──▶  rpt.*  ──▶  Power BI
   Extract                                  Landing               Transform + Load + data-quality gates              Reporting layer
```

| Schema | Role | Why it exists |
|---|---|---|
| `stg` | Raw landing tables, wide types, no keys | A bad file lands and is caught by explicit checks, instead of failing half-way through a load |
| `dw` | Star schema: 4 dimensions, 4 facts, surrogate keys, foreign keys, CHECK constraints | The single trusted version of the data; constraints enforce the business rules |
| `rpt` | Views with business-friendly columns | Power BI imports views, not tables, so storage can change without breaking the report |

## Scripts (run in order)

| File | What it does | Key techniques |
|---|---|---|
| `01_create_schemas_and_tables.sql` | Creates the three schemas, all tables, keys, constraints, an index and the ETL audit log; loads static dimension rows (business definitions) | `IDENTITY` surrogate keys, `PRIMARY KEY` / `FOREIGN KEY` / `UNIQUE` / `CHECK` constraints, `DROP TABLE IF EXISTS` for re-runs, covering index with `INCLUDE` |
| `02_load_staging.sql` | Extract: bulk-loads the four CSVs into staging and reports row counts | `BULK INSERT … WITH (FORMAT = 'CSV')`, dynamic SQL with `sp_executesql` for a configurable folder |
| `03_etl_load_dw.sql` | Transform and load: stored procedure `dw.usp_load_batch_quality` | `CREATE OR ALTER PROCEDURE`, `SET XACT_ABORT ON`, `TRY…CATCH` with `THROW`, one transaction, `MERGE` for the dimension, natural → surrogate key lookups, post-load reconciliation, audit logging |
| `04_reporting_views.sql` | The `rpt` views Power BI imports, plus the capacity curve and model scorecard | Window functions (`SUM() OVER (ORDER BY … ROWS UNBOUNDED PRECEDING)`), CTEs, table value constructors |
| `05_analysis_queries.sql` | 13 business questions, each with the technique used and how to read the result | `CROSS APPLY (VALUES …)` unpivot, `STDEV`, `RANK()`, `ROW_NUMBER()` top-N per group, running totals, `CROSS JOIN` scenarios |

## Data-quality gates in the ETL procedure
The load stops (`THROW`) and rolls back if any of these fail:
- Row counts: 1,599 red and 4,898 white batches
- No missing lab readings or scores
- pH within 2.5–4.5 and scores within 0–10
- No duplicate `batch_id`
- Every prediction references a known model; every queue row a known risk group
- After loading: fact row counts match staging, the review queue contains only held-out (test) batches, and the quality category derived from the score matches the analysis export

Every run is written to `dw.etl_run_log` with status, row counts and any error message.

## Run it on SQL Server
1. Copy `../data/*.csv` to a folder the SQL Server service can read and set `@DataFolder` in `02_load_staging.sql`.
2. Run `01` → `02` → `EXEC dw.usp_load_batch_quality;` (after creating it with `03`) → `04` → `05`.
3. In Power BI, point the model at SQL Server instead of the CSVs: Power Query → each table → `Sql.Database("<server>", "<database>")` and the matching `rpt` view.

**Azure SQL Database:** local files are not reachable; upload the CSVs to Blob Storage and add `DATA_SOURCE = '<external data source>'` to each `BULK INSERT` (see the note in `02`).

## How it was tested
`tests/test_tsql_logic.py` parses every script as T-SQL, then transpiles the DDL, the ETL insert statements, the views and the 13 queries to DuckDB and runs them on the real exports. All 18 result checks match the Python notebook (row counts, KPIs, risk groups, capacity curve, model scorecard, cost ranking).
Limits of the harness: it does not execute the stored procedure's control flow (`TRY…CATCH`, `THROW`, `MERGE`), `BULK INSERT` or SQL Server-specific features; those need a run on SQL Server itself.

```bash
pip install sqlglot duckdb pandas
python sql/tests/test_tsql_logic.py
```
