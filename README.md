# SQL Data Quality Toolkit

[![checks](https://github.com/jgarrsn/sql-data-quality-toolkit/actions/workflows/checks.yml/badge.svg)](https://github.com/jgarrsn/sql-data-quality-toolkit/actions/workflows/checks.yml)
![Python 3.9+](https://img.shields.io/badge/python-3.9%2B-blue)
![License: MIT](https://img.shields.io/badge/license-MIT-green)

30 reusable SQL checks for validating data before it's trusted: missing values, duplicates, bad formats, orphaned records, fields that contradict each other, source-to-target reconciliation, and anomalies like outliers and row-count drops.

Each check is its own file and returns the same six columns, so results from any table or category stack into one report with a pass/fail status against a set tolerance. Each check also has a matching **detail query** that returns the actual failing rows, which is what you hand to whoever has to fix the data.

The repo includes a synthetic dataset with known problems planted in it, a runner, and tests that confirm every check finds exactly what was planted.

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
STATUS CHECK                                    TABLE           FAILED   TOTAL   FAIL %
---------------------------------------------------------------------------------------
[completeness]
FAIL   customer_email_missing                   customers            8     206    3.88%
PASS   customer_state_missing                   customers            0     206    0.00%
[uniqueness]
FAIL   customer_possible_duplicate_by_name_zip  customers            5     206    2.43%
[referential_integrity]
FAIL   order_customer_not_found                 orders               4     400    1.00%
[anomalies]
PASS   customer_stale                           customers           35     169   20.71%
FAIL   load_row_count_drop                      load_history         1       3   33.33%
FAIL   order_total_outlier                      orders               2     398    0.50%
...
30 checks run: 10 passed, 20 failed.
```

And the failing rows behind one of them, from `reports/details/load_row_count_drop.csv`:

```
table_name,prior_load,prior_rows,latest_load,latest_rows,pct_change
order_lines,2025-11-29,995,2025-11-30,594,-40.3
```

The runner writes:

| File | Contents |
|---|---|
| `reports/dq_report.md` | Summary table (also posted to the GitHub Actions job summary) |
| `reports/dq_report.csv` | Same summary, for loading elsewhere |
| `reports/details/<check>.csv` | Failing rows for every check that found any, including checks that passed within tolerance |

## The checks

| Category | Check | What it catches |
|---|---|---|
| Completeness | `customer_email_missing` | NULL, blank or whitespace-only emails (tolerates 2%) |
| | `customer_last_name_missing` | Missing last names |
| | `customer_state_missing` | Missing states |
| | `order_customer_id_missing` | Orders with no customer |
| | `shipped_order_missing_ship_date` | Shipped or delivered orders with no ship date |
| Uniqueness | `customer_id_duplicate` | Repeated customer IDs |
| | `order_id_duplicate` | Repeated order IDs |
| | `order_line_id_duplicate` | Repeated line IDs |
| | `customer_duplicate_by_normalized_email` | The same email, ignoring case and spaces, under different IDs |
| | `customer_possible_duplicate_by_name_zip` | Fuzzy match on last name, ZIP and first initial (catches "Jen" vs "Jennifer" with different emails) |
| Validity | `customer_email_format` | Emails that aren't `name@domain.tld` or contain spaces |
| | `customer_state_not_in_reference` | State codes not in the reference table |
| | `customer_zip_format` | ZIPs that aren't exactly 5 digits |
| | `customer_created_date_in_future` | Records dated after today |
| | `order_status_not_allowed` | Statuses outside the allowed list |
| | `order_total_negative` | Negative order totals |
| | `order_line_quantity_not_positive` | Zero or negative quantities |
| Referential integrity | `order_customer_not_found` | Orders whose customer doesn't exist |
| | `order_line_order_not_found` | Lines whose order doesn't exist |
| | `order_without_lines` | Orders with no lines |
| Consistency | `order_shipped_before_ordered` | Ship date earlier than order date |
| | `order_total_ne_sum_of_lines` | Header total that doesn't match its lines |
| | `cancelled_order_has_ship_date` | Cancelled orders with a ship date |
| Reconciliation | `orders_missing_from_target` | Source rows that never arrived |
| | `orders_not_in_source` | Target rows with no source |
| | `order_total_differs_from_source` | Matching keys with different amounts |
| | `order_amount_control_total` | Grand totals that disagree |
| Anomalies | `order_total_outlier` | Totals more than 3 standard deviations from the mean |
| | `customer_stale` | Customers with no order in 180 days (tolerates 25%) |
| | `load_row_count_drop` | A load with less than 80% of the previous load's rows |

A few design choices worth noting:

- **Missing and invalid are counted separately.** Validity checks skip blanks, so a missing email is reported once under completeness, not again under format.
- **Duplicate counts are "rows to remove."** `failed_rows` counts the extra copies; the detail query lists every member of each group so they can be compared.
- **`NOT EXISTS` over `LEFT JOIN ... IS NULL`** for orphan checks, so a duplicate parent key can't inflate the count.
- **The outlier check avoids `STDEV`/`SQRT`.** It compares squared distance from the mean to 9 × variance, which is the same as a 3-sigma test and runs on any engine.
- **Staleness is measured against the data's latest date, not today,** so results don't drift as time passes.
- **Tolerances live with the check.** `max_fail_pct` is 0 for hard rules. Two checks use soft thresholds to show the difference: one fails over its limit and one passes under it.
- **Staging tables have no constraints** on purpose. They model a landing zone, where the job is to find bad rows rather than reject them on insert.

## Adding a check

Add two files with the same name:

1. `sql/checks/<category>/<check_name>.sql`: one `SELECT` returning these columns, in this order:

   | Column | Meaning |
   |---|---|
   | `check_category` | Group name, e.g. `validity` |
   | `check_name` | Unique, descriptive, snake_case; matches the file name |
   | `table_name` | Table being tested |
   | `failed_rows` | Rows that break the rule |
   | `total_rows` | Rows tested |
   | `max_fail_pct` | Allowed failure rate; 0 for a hard rule |

2. `sql/details/<category>/<check_name>.sql`: a `SELECT` returning the rows behind `failed_rows`, with whatever columns someone needs to find and fix them.

Then add the expected count to `tests/test_checks.py`. The tests check that every check has a detail query and that the detail returns the same number of rows the check reports.

## Running on Oracle or SQL Server

The checks are written in standard SQL and run on SQLite for the demo. Moving them mostly means swapping a few functions:

| SQLite (here) | Oracle | SQL Server |
|---|---|---|
| `TRIM(x) = ''` | `TRIM(x) IS NULL` (Oracle treats `''` as NULL) | `LTRIM(RTRIM(x)) = ''` (`TRIM` is 2017+) |
| `zip GLOB '*[^0-9]*'` | `NOT REGEXP_LIKE(zip, '^[0-9]{5}$')` | `zip LIKE '%[^0-9]%'` |
| `LENGTH(x)` | `LENGTH(x)` | `LEN(x)` |
| `CURRENT_DATE` | `TRUNC(SYSDATE)` | `CAST(GETDATE() AS DATE)` |
| `DATE(x, '-180 days')` | `x - 180` | `DATEADD(day, -180, x)` |
| `a \|\| b` | `a \|\| b` | `CONCAT(a, b)` |
| A `SELECT` with no `FROM` | add `FROM dual` | works as-is |

CTEs (`WITH`) and window functions (`ROW_NUMBER() OVER`) work on all three.

## Project layout

```
data/
  generate_sample_data.py   synthetic data with planted problems (fixed seed)
  sample/                   generated CSVs
sql/
  schema.sql                staging tables, load history and the state reference table
  checks/<category>/        one file per check, returns the six-column summary
  details/<category>/       one file per check, returns the failing rows
run_checks.py               loads the data, runs checks and details, writes reports
tests/test_checks.py        expected count for every check, detail/check agreement
.github/workflows/          runs tests and checks on every push
```

All data in this repo is synthetic.

## License

MIT
