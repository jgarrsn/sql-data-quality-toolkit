"""Run every SQL check in sql/checks/ and report the results.

Each check file returns rows with the same six columns:
    check_category, check_name, table_name, failed_rows, total_rows, max_fail_pct

This script loads the sample CSVs into an in-memory SQLite database, runs the
checks in file order, compares each failure rate to its tolerance, and writes
a summary to the console plus reports/dq_report.md and reports/dq_report.csv.

Usage:
    python run_checks.py               # report only, exit 0
    python run_checks.py --strict      # exit 1 if any check fails (for CI/pipelines)

Only the Python standard library is used.
"""

import argparse
import csv
import sqlite3
import sys
from datetime import datetime
from pathlib import Path

ROOT = Path(__file__).parent
DATA_DIR = ROOT / "data" / "sample"
SCHEMA = ROOT / "sql" / "schema.sql"
CHECKS_DIR = ROOT / "sql" / "checks"
REPORT_DIR = ROOT / "reports"

TABLES = ["customers", "orders", "order_lines", "orders_source"]
COLUMNS = ["check_category", "check_name", "table_name",
           "failed_rows", "total_rows", "max_fail_pct"]


def load_database():
    """Create the schema and load each CSV. Empty strings become NULL."""
    missing = [t for t in TABLES if not (DATA_DIR / f"{t}.csv").exists()]
    if missing:
        sys.exit(f"Missing sample data ({', '.join(missing)}). "
                 "Run: python data/generate_sample_data.py")

    conn = sqlite3.connect(":memory:")
    conn.executescript(SCHEMA.read_text())
    for table in TABLES:
        with open(DATA_DIR / f"{table}.csv", newline="") as f:
            reader = csv.DictReader(f)
            cols = reader.fieldnames
            rows = [[(v if v != "" else None) for v in (r[c] for c in cols)]
                    for r in reader]
        placeholders = ", ".join("?" for _ in cols)
        conn.executemany(
            f"INSERT INTO {table} ({', '.join(cols)}) VALUES ({placeholders})", rows)
    conn.commit()
    return conn


def run_checks(conn):
    """Run every .sql file in CHECKS_DIR and return a list of result dicts."""
    results = []
    for path in sorted(CHECKS_DIR.glob("*.sql")):
        cur = conn.execute(path.read_text())
        names = [d[0] for d in cur.description]
        if names != COLUMNS:
            sys.exit(f"{path.name} returned columns {names}, expected {COLUMNS}")
        for row in cur.fetchall():
            r = dict(zip(COLUMNS, row))
            r["failed_rows"] = int(r["failed_rows"] or 0)
            r["total_rows"] = int(r["total_rows"] or 0)
            r["max_fail_pct"] = float(r["max_fail_pct"])
            r["fail_pct"] = (100.0 * r["failed_rows"] / r["total_rows"]
                             if r["total_rows"] else 0.0)
            r["status"] = "PASS" if r["fail_pct"] <= r["max_fail_pct"] else "FAIL"
            r["source_file"] = path.name
            results.append(r)
    return results


def print_summary(results):
    w = max(len(r["check_name"]) for r in results)
    print(f"\n{'STATUS':<7}{'CHECK':<{w + 2}}{'TABLE':<14}{'FAILED':>8}{'TOTAL':>8}{'FAIL %':>9}")
    print("-" * (w + 48))
    for r in results:
        print(f"{r['status']:<7}{r['check_name']:<{w + 2}}{r['table_name']:<14}"
              f"{r['failed_rows']:>8}{r['total_rows']:>8}{r['fail_pct']:>8.2f}%")
    failed = sum(r["status"] == "FAIL" for r in results)
    print(f"\n{len(results)} checks run: {len(results) - failed} passed, {failed} failed.\n")


def write_reports(results):
    REPORT_DIR.mkdir(exist_ok=True)

    with open(REPORT_DIR / "dq_report.csv", "w", newline="") as f:
        fields = COLUMNS + ["fail_pct", "status", "source_file"]
        w = csv.DictWriter(f, fieldnames=fields)
        w.writeheader()
        for r in results:
            w.writerow({**r, "fail_pct": f"{r['fail_pct']:.2f}"})

    failed = [r for r in results if r["status"] == "FAIL"]
    lines = [
        "# Data Quality Report",
        "",
        f"Run at {datetime.now():%Y-%m-%d %H:%M}. "
        f"{len(results)} checks, {len(results) - len(failed)} passed, {len(failed)} failed.",
        "",
        "| Status | Category | Check | Table | Failed | Total | Fail % | Tolerance |",
        "|---|---|---|---|---:|---:|---:|---:|",
    ]
    for r in results:
        mark = "✅ PASS" if r["status"] == "PASS" else "❌ FAIL"
        lines.append(
            f"| {mark} | {r['check_category']} | `{r['check_name']}` | {r['table_name']} "
            f"| {r['failed_rows']} | {r['total_rows']} | {r['fail_pct']:.2f}% "
            f"| {r['max_fail_pct']:g}% |")
    (REPORT_DIR / "dq_report.md").write_text("\n".join(lines) + "\n")


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--strict", action="store_true",
                        help="exit with status 1 if any check fails")
    args = parser.parse_args()

    conn = load_database()
    results = run_checks(conn)
    print_summary(results)
    write_reports(results)
    print(f"Reports written to {REPORT_DIR.relative_to(ROOT)}/")

    if args.strict and any(r["status"] == "FAIL" for r in results):
        sys.exit(1)


if __name__ == "__main__":
    main()
