"""Verify each check finds exactly the problems planted in the sample data.

If a check's SQL is changed and starts over- or under-counting, these tests
fail. Run with:  python -m unittest discover tests
"""

import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))
sys.path.insert(0, str(ROOT / "data"))

import generate_sample_data  # noqa: E402
import run_checks  # noqa: E402

# check_name -> failed_rows planted by data/generate_sample_data.py
EXPECTED = {
    # completeness
    "customer_email_missing": 8,
    "customer_last_name_missing": 2,
    "customer_state_missing": 0,
    "order_customer_id_missing": 0,
    "shipped_order_missing_ship_date": 0,
    # uniqueness
    "customer_id_duplicate": 1,
    "order_id_duplicate": 0,
    "order_line_id_duplicate": 0,
    "customer_duplicate_by_normalized_email": 3,
    # validity
    "customer_email_format": 3,
    "customer_state_not_in_reference": 2,
    "customer_zip_format": 2,
    "customer_created_date_in_future": 1,
    "order_status_not_allowed": 1,
    "order_total_negative": 2,
    "order_line_quantity_not_positive": 0,
    # referential integrity
    "order_customer_not_found": 4,
    "order_line_order_not_found": 1,
    "order_without_lines": 0,
    # consistency (5 planted mismatches + the 2 negative totals)
    "order_shipped_before_ordered": 3,
    "order_total_ne_sum_of_lines": 7,
    "cancelled_order_has_ship_date": 0,
    # reconciliation
    "orders_missing_from_target": 3,
    "orders_not_in_source": 0,
    "order_total_differs_from_source": 1,
    "order_amount_control_total": 1,
}


class TestChecks(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        generate_sample_data.main()
        conn = run_checks.load_database()
        cls.results = {r["check_name"]: r for r in run_checks.run_checks(conn)}

    def test_every_check_is_covered(self):
        self.assertEqual(set(self.results), set(EXPECTED))

    def test_failed_row_counts(self):
        for name, expected in EXPECTED.items():
            with self.subTest(check=name):
                self.assertEqual(self.results[name]["failed_rows"], expected)

    def test_tolerance_is_applied(self):
        # customer_email_missing tolerates up to 2%; 8 of 204 is 3.9%, so FAIL.
        r = self.results["customer_email_missing"]
        self.assertEqual(r["max_fail_pct"], 2.0)
        self.assertEqual(r["status"], "FAIL")
        # A zero-tolerance check with zero failures passes.
        self.assertEqual(self.results["order_id_duplicate"]["status"], "PASS")


if __name__ == "__main__":
    unittest.main()
