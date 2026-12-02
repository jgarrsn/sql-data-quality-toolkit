# SQL Data Quality Toolkit

A set of reusable SQL checks for validating data before it's trusted: missing values, duplicates, bad formats, orphaned records, fields that contradict each other, and source-to-target reconciliation.

Every check returns the same six columns, so results from any table or category stack into one report with a pass/fail status against a set tolerance. The repo includes a synthetic dataset with known problems planted in it, a runner, and tests that confirm each check finds exactly what was planted.

## Quick start

Needs Python 3.9+ and nothing else (SQLite ships with Python).

```bash
python data/generate_sample_data.py   # build the sample CSVs
python run_checks.py                  # run all checks, write reports/
python -m unittest discover tests     # confirm every check counts correctly
```

Use `python run_checks.py --strict` in a pipeline to exit with status 1 when any check fails.

## Sample output

```
STATUS CHECK                                   TABLE           FAILED   TOTAL   FAIL %
--------------------------------------------------------------------------------------
FAIL   customer_email_missing                  customers            8     204    3.92%
PASS   order_id_duplicate                      orders               0     400    0.00%
FAIL   customer_duplicate_by_normalized_email  customers            3     204    1.47%
FAIL   order_customer_not_found                orders               4     400    1.00%
FAIL   order_total_ne_sum_of_lines             orders               7     400    1.75%
FAIL   orders_missing_from_target              orders               3     403    0.74%
...
26 checks run: 9 passed, 17 failed.
```

The runner also writes `reports/dq_report.md` and `reports/dq_report.csv`. On GitHub, the Actions run publishes the Markdown report to the job summary.

## The checks

| Category | File | What it catches |
|---|---|---|
| Completeness | `01_completeness.sql` | NULL **and** blank/whitespace values in required fields; conditional rules (shipped orders need a ship date) |
| Uniqueness | `02_uniqueness.sql` | Duplicate primary keys, plus duplicate *entities*: the same email under different customer IDs once case and whitespace are normalized |
| Validity | `03_validity.sql` | Email and ZIP format, state codes against a reference table, future dates, disallowed status values, negative amounts |
| Referential integrity | `04_referential_integrity.sql` | Orders with no matching customer, lines with no matching order, orders with no lines |
| Consistency | `05_consistency.sql` | Ship date before order date, header total not equal to the sum of its lines, cancelled orders with a ship date |
| Reconciliation | `06_reconciliation.sql` | Rows missing in either direction between source and target, value drift on matching keys, and a control total |

A few design choices worth noting:

- **Missing and invalid are counted separately.** Validity checks skip NULLs, so a missing email is reported once under completeness, not again under format.
- **`NOT EXISTS` over `LEFT JOIN ... IS NULL`** for orphan checks, so a duplicate parent key can't inflate the count.
- **Tolerances live with the check.** `max_fail_pct` is 0 for hard rules; `customer_email_missing` allows 2% to show how a soft threshold works.
- **Staging tables have no constraints** on purpose. They model a landing zone, where the job is to find bad rows rather than reject them on insert.

## Adding a check

Add a `SELECT` (or a `UNION ALL` branch to an existing file) that returns these columns, in this order:

| Column | Meaning |
|---|---|
| `check_category` | Group name, e.g. `validity` |
| `check_name` | Unique, descriptive, snake_case |
| `table_name` | Table being tested |
| `failed_rows` | Rows that break the rule |
| `total_rows` | Rows tested |
| `max_fail_pct` | Allowed failure rate; 0 for a hard rule |

Files in `sql/checks/` run in name order. The runner stops with an error if a file returns different columns. Add the expected count to `tests/test_checks.py` so the check is covered.

## Running on Oracle or SQL Server

The checks are written in standard SQL and run on SQLite for the demo. Moving them to another engine mostly means swapping a few functions:

| SQLite (here) | Oracle | SQL Server |
|---|---|---|
| `TRIM(x) = ''` | `TRIM(x) IS NULL` (Oracle treats `''` as NULL) | `LTRIM(RTRIM(x)) = ''` (`TRIM` is 2017+) |
| `zip GLOB '*[^0-9]*'` | `NOT REGEXP_LIKE(zip, '^[0-9]{5}$')` | `zip LIKE '%[^0-9]%'` |
| `LENGTH(x)` | `LENGTH(x)` | `LEN(x)` |
| `CURRENT_DATE` | `TRUNC(SYSDATE)` | `CAST(GETDATE() AS DATE)` |
| A `SELECT` with no `FROM` | add `FROM dual` | works as-is |

## Project layout

```
data/
  generate_sample_data.py   synthetic data with planted problems (fixed seed)
  sample/                   generated CSVs
sql/
  schema.sql                staging tables and the state reference table
  checks/                   one file per check category
run_checks.py               loads the data, runs the checks, writes reports
tests/test_checks.py        expected failure count for every check
.github/workflows/          runs tests and checks on every push
```

All data in this repo is synthetic.

## License

MIT
