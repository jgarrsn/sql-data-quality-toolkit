"""Run every SQL check in sql/checks/ and report the results.

Each check file holds one query returning the same six columns:
    check_category, check_name, table_name, failed_rows, total_rows, max_fail_pct

This script loads the sample CSVs into an in-memory SQLite database, runs the
checks in folder and file order, and compares each failure rate to its
tolerance. For every check that finds anything, it also runs the matching
query in sql/details/ and saves the failing rows so they can be reviewed and
fixed.

Output:
    console summary
    reports/dq_report.md       summary table
    reports/dq_report.csv      same, machine-readable
    reports/details/*.csv      failing rows, one file per check that found any

Usage:
    python run_checks.py               # report only, exit 0
    python run_checks.py --strict      # exit 1 if any check fails (for CI/pipelines)

Only the Python standard library is used.
"""

import argparse
import csv
import shutil
import sqlite3
import sys
from datetime import datetime
from pathlib import Path

ROOT = Path(__file__).parent
DATA_DIR = ROOT / "data" / "sample"
SCHEMA = ROOT / "sql" / "schema.sql"
CHECKS_DIR = ROOT / "sql" / "checks"
DETAILS_DIR = ROOT / "sql" / "details"
REPORT_DIR = ROOT / "reports"

TABLES = ["customers", "orders", "order_lines", "orders_source", "load_history"]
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


def check_files():
    """All check files, in category-folder then file-name order."""
    return sorted(CHECKS_DIR.rglob("*.sql"), key=lambda p: p.relative_to(CHECKS_DIR).parts)


def detail_file(check_path):
    """The detail query that mirrors a check file, if there is one."""
    path = DETAILS_DIR / check_path.relative_to(CHECKS_DIR)
    return path if path.exists() else None


def run_checks(conn):
    """Run every check and return a list of result dicts."""
    results = []
    for path in check_files():
        cur = conn.execute(path.read_text())
        names = [d[0] for d in cur.description]
        if names != COLUMNS:
            sys.exit(f"{path.relative_to(ROOT)} returned columns {names}, "
                     f"expected {COLUMNS}")
        for row in cur.fetchall():
            r = dict(zip(COLUMNS, row))
            r["failed_rows"] = int(r["failed_rows"] or 0)
            r["total_rows"] = int(r["total_rows"] or 0)
            r["max_fail_pct"] = float(r["max_fail_pct"])
            r["fail_pct"] = (100.0 * r["failed_rows"] / r["total_rows"]
                             if r["total_rows"] else 0.0)
            r["status"] = "PASS" if r["fail_pct"] <= r["max_fail_pct"] else "FAIL"
            r["check_file"] = path
            r["detail_file"] = detail_file(path)
            results.append(r)
    return results


def run_detail(conn, path):
    """Run a detail query and return (column_names, rows)."""
    cur = conn.execute(path.read_text())
    return [d[0] for d in cur.description], cur.fetchall()


def export_details(conn, results):
    """Save the failing rows for every check that found any, including checks
    that passed because they were within tolerance."""
    out_dir = REPORT_DIR / "details"
    if out_dir.exists():
        shutil.rmtree(out_dir)
    out_dir.mkdir(parents=True)
    for r in results:
        r["detail_rows"] = None
        if r["failed_rows"] == 0 or r["detail_file"] is None:
            continue
        cols, rows = run_detail(conn, r["detail_file"])
        with open(out_dir / f"{r['check_name']}.csv", "w", newline="") as f:
            w = csv.writer(f)
            w.writerow(cols)
            w.writerows(rows)
        r["detail_rows"] = len(rows)


def print_summary(results):
    w = max(len(r["check_name"]) for r in results)
    print(f"\n{'STATUS':<7}{'CHECK':<{w + 2}}{'TABLE':<14}{'FAILED':>8}{'TOTAL':>8}{'FAIL %':>9}")
    print("-" * (w + 48))
    category = None
    for r in results:
        if r["check_category"] != category:
            category = r["check_category"]
            print(f"[{category}]")
        print(f"{r['status']:<7}{r['check_name']:<{w + 2}}{r['table_name']:<14}"
              f"{r['failed_rows']:>8}{r['total_rows']:>8}{r['fail_pct']:>8.2f}%")
    failed = sum(r["status"] == "FAIL" for r in results)
    print(f"\n{len(results)} checks run: {len(results) - failed} passed, {failed} failed.")


def write_reports(results):
    REPORT_DIR.mkdir(exist_ok=True)

    with open(REPORT_DIR / "dq_report.csv", "w", newline="") as f:
        fields = COLUMNS + ["fail_pct", "status", "check_file"]
        w = csv.DictWriter(f, fieldnames=fields, extrasaction="ignore")
        w.writeheader()
        for r in results:
            w.writerow({**r, "fail_pct": f"{r['fail_pct']:.2f}",
                        "check_file": r["check_file"].relative_to(ROOT).as_posix()})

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
    if any(r["failed_rows"] for r in results):
        lines += ["", "Failing rows for every check that found any are in `reports/details/`."]
    (REPORT_DIR / "dq_report.md").write_text("\n".join(lines) + "\n")


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--strict", action="store_true",
                        help="exit with status 1 if any check fails")
    args = parser.parse_args()

    conn = load_database()
    results = run_checks(conn)
    export_details(conn, results)
    print_summary(results)
    write_reports(results)
    print(f"Reports written to {REPORT_DIR.relative_to(ROOT)}/ "
          f"(failing rows in {REPORT_DIR.relative_to(ROOT)}/details/)\n")

    if args.strict and any(r["status"] == "FAIL" for r in results):
        sys.exit(1)


if __name__ == "__main__":
    main()
