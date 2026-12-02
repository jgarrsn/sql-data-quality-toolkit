"""Generate a small, deterministic sample dataset with known data quality problems.

The data is entirely synthetic. Every problem is planted on purpose so the
checks in sql/checks/ have something to find, and so the expected results
are predictable (see tests/test_checks.py).

Tables produced (CSV, written to data/sample/):
  customers.csv          - customer master
  orders.csv             - order headers
  order_lines.csv        - order line items
  orders_source.csv      - the "source system" extract used for reconciliation
  load_history.csv       - row counts per table per nightly load

Usage:
  python data/generate_sample_data.py
"""

import csv
import random
from datetime import date, timedelta
from pathlib import Path

SEED = 42
OUT_DIR = Path(__file__).parent / "sample"

FIRST = ["James", "Mary", "Robert", "Patricia", "John", "Jennifer", "Michael",
         "Linda", "David", "Elizabeth", "William", "Barbara", "Richard", "Susan"]
LAST = ["Smith", "Johnson", "Williams", "Brown", "Jones", "Garcia", "Miller",
        "Davis", "Wilson", "Moore", "Taylor", "Anderson", "Thomas", "Jackson"]
STATES = ["TN", "MS", "AR", "AL", "GA", "KY", "TX", "MO"]
STATUSES = ["NEW", "SHIPPED", "DELIVERED", "CANCELLED"]
OUTLIER_ORDERS = (1080, 1180)


def build():
    rng = random.Random(SEED)
    start = date(2025, 1, 1)

    # ---------------------------------------------------------------- customers
    customers = []
    for cid in range(1, 201):
        first, last = rng.choice(FIRST), rng.choice(LAST)
        customers.append({
            "customer_id": cid,
            "first_name": first,
            "last_name": last,
            "email": f"{first.lower()}.{last.lower()}{cid}@example.com",
            "state": rng.choice(STATES),
            "zip": f"{rng.randint(37000, 39999)}",
            "created_date": (start + timedelta(days=rng.randint(0, 300))).isoformat(),
        })

    # Planted problems -------------------------------------------------------
    for cid in (5, 17, 33, 48, 61, 77, 90, 104):          # 8 missing emails
        customers[cid - 1]["email"] = ""
    for cid in (12, 140):                                  # 2 missing last names
        customers[cid - 1]["last_name"] = ""
    for cid in (21, 66, 150):                              # 3 malformed emails
        customers[cid - 1]["email"] = customers[cid - 1]["email"].replace("@", "_at_")
    for cid in (30, 120):                                  # 2 invalid state codes
        customers[cid - 1]["state"] = "XX"
    for cid in (44, 171):                                  # 2 bad ZIPs
        customers[cid - 1]["zip"] = "12"
    customers[9]["created_date"] = "2031-06-01"            # 1 future date

    # 3 near-duplicate customers: same person, different case/whitespace
    for src_id in (2, 3, 4):
        src = customers[src_id - 1]
        customers.append({
            **src,
            "customer_id": 200 + src_id - 1,               # 201, 202, 203
            "first_name": src["first_name"].upper(),
            "email": "  " + src["email"].upper() + " ",
        })
    # 1 exact duplicate primary key
    customers.append({**customers[49]})                   # customer_id 50 twice

    # 2 fuzzy duplicates: the same person keyed in with a shortened first
    # name and a different email, so key and email checks both miss them.
    for new_id, src_id in ((204, 7), (205, 8)):
        src = customers[src_id - 1]
        short = src["first_name"][:3]
        customers.append({
            **src,
            "customer_id": new_id,
            "first_name": short,
            "email": f"{short.lower()}{src['last_name'].lower()}@example.net",
        })

    # ------------------------------------------------------------------- orders
    orders, lines = [], []
    line_id = 1
    for oid in range(1001, 1401):
        cust = rng.randint(1, 200)
        odate = start + timedelta(days=rng.randint(0, 330))
        status = rng.choice(STATUSES)
        ship = (odate + timedelta(days=rng.randint(1, 7))).isoformat() \
            if status in ("SHIPPED", "DELIVERED") else ""
        n_lines = rng.randint(1, 4)
        total = 0.0
        for _ in range(n_lines):
            qty = rng.randint(1, 5)
            price = round(rng.uniform(5, 250), 2)
            lines.append({"line_id": line_id, "order_id": oid,
                          "sku": f"SKU-{rng.randint(100, 999)}",
                          "quantity": qty, "unit_price": f"{price:.2f}"})
            total += qty * price
            line_id += 1
        if oid in OUTLIER_ORDERS:
            # Planted outlier: a bulk line that is internally consistent
            # (header still matches lines) but far outside the normal range.
            lines.append({"line_id": line_id, "order_id": oid, "sku": "SKU-BULK",
                          "quantity": 60, "unit_price": "245.00"})
            total += 60 * 245.00
            line_id += 1
        orders.append({"order_id": oid, "customer_id": cust,
                       "order_date": odate.isoformat(), "ship_date": ship,
                       "status": status, "order_total": f"{total:.2f}"})

    # Planted problems -------------------------------------------------------
    for oid in (1010, 1100, 1200, 1300):                   # 4 orphan orders
        orders[oid - 1001]["customer_id"] = 9000 + oid
    for oid in (1050, 1250):                               # 2 negative totals
        orders[oid - 1001]["order_total"] = "-" + orders[oid - 1001]["order_total"]
    for oid in (1020, 1220, 1320):                         # 3 ship before order
        o = orders[oid - 1001]
        o["status"] = "SHIPPED"
        o["ship_date"] = (date.fromisoformat(o["order_date"]) - timedelta(days=3)).isoformat()
    for oid in (1060, 1160, 1260, 1360, 1399):             # 5 header/line mismatches
        o = orders[oid - 1001]
        if not o["order_total"].startswith("-"):
            o["order_total"] = f"{float(o['order_total']) + 10:.2f}"
    orders[1399 - 1001]["status"] = "PENDING??"            # 1 bad status (order 1399)
    lines.append({"line_id": line_id, "order_id": 5555,    # 1 orphan line
                  "sku": "SKU-000", "quantity": 1, "unit_price": "9.99"})

    # ------------------------------------------- source extract (reconciliation)
    # The source system has 3 orders the target never received, and one order
    # whose total changed in flight.
    source = [dict(o) for o in orders]
    for oid in (1401, 1402, 1403):
        source.append({"order_id": oid, "customer_id": 1, "order_date": "2025-11-30",
                       "ship_date": "", "status": "NEW", "order_total": "100.00"})
    for s in source:
        if s["order_id"] == 1111:
            s["order_total"] = f"{float(s['order_total']) + 25:.2f}"

    # ------------------------------------------------ load history (row counts)
    # One row per table per nightly load. The last order_lines load arrives
    # 40% short, which is what a partial file or a failed upstream job looks
    # like from the receiving end.
    history = []
    load_day = date(2025, 11, 24)
    for day in range(7):
        load_date = (load_day + timedelta(days=day)).isoformat()
        for table, base in (("customers", 200), ("orders", 395), ("order_lines", 990)):
            count = base + day * rng.randint(0, 2)
            if table == "order_lines" and day == 6:
                count = int(count * 0.6)
            history.append({"load_date": load_date, "table_name": table,
                            "row_count": count})

    return customers, orders, lines, source, history


def write(path, rows):
    with open(path, "w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0].keys()))
        w.writeheader()
        w.writerows(rows)


def main():
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    customers, orders, lines, source, history = build()
    write(OUT_DIR / "customers.csv", customers)
    write(OUT_DIR / "orders.csv", orders)
    write(OUT_DIR / "order_lines.csv", lines)
    write(OUT_DIR / "orders_source.csv", source)
    write(OUT_DIR / "load_history.csv", history)
    print(f"Wrote {len(customers)} customers, {len(orders)} orders, "
          f"{len(lines)} order lines, {len(source)} source orders, "
          f"{len(history)} load history rows to {OUT_DIR}")


if __name__ == "__main__":
    main()
