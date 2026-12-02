"""Verify each check finds exactly the problems planted in the sample data,
and that each detail query returns the rows behind its check's count.

If a check's SQL is changed and starts over- or under-counting, or a detail
query drifts out of step with its check, these tests fail. Run with:
    python -m unittest discover tests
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
    # 2 planted short-name duplicates + the 3 email duplicates, which also
    # share name, ZIP and initial
    "customer_possible_duplicate_by_name_zip": 5,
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
    # anomalies
    "order_total_outlier": 2,
    "customer_stale": 35,
    "load_row_count_drop": 1,
}

# Checks whose failed_rows counts the extra copies in each duplicate group,
# while the detail query lists every member of the group so the copies can be
# compared side by side. Their detail output is larger than failed_rows.
GROUPED_DETAILS = {
    "customer_id_duplicate",
    "order_id_duplicate",
    "order_line_id_duplicate",
    "customer_duplicate_by_normalized_email",
    "customer_possible_duplicate_by_name_zip",
}

# Checks whose detail query is a single summary row rather than one row
# per failure.
SUMMARY_DETAILS = {"order_amount_control_total"}


class TestChecks(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        generate_sample_data.main()
        cls.conn = run_checks.load_database()
        cls.results = {r["check_name"]: r for r in run_checks.run_checks(cls.conn)}

    def test_every_check_is_covered(self):
        self.assertEqual(set(self.results), set(EXPECTED))

    def test_failed_row_counts(self):
        for name, expected in EXPECTED.items():
            with self.subTest(check=name):
                self.assertEqual(self.results[name]["failed_rows"], expected)

    def test_every_check_has_a_detail_query(self):
        for name, r in self.results.items():
            with self.subTest(check=name):
                self.assertIsNotNone(r["detail_file"], f"no detail query for {name}")

    def test_detail_queries_match_their_checks(self):
        for name, r in self.results.items():
            if name in SUMMARY_DETAILS:
                continue
            with self.subTest(check=name):
                _, rows = run_checks.run_detail(self.conn, r["detail_file"])
                if name in GROUPED_DETAILS:
                    # Each group has at least two members, one of which
                    # isn't counted as a failure.
                    if r["failed_rows"]:
                        self.assertGreater(len(rows), r["failed_rows"])
                    else:
                        self.assertEqual(len(rows), 0)
                else:
                    self.assertEqual(len(rows), r["failed_rows"])

    def test_tolerance_is_applied(self):
        # 8 of 206 emails missing is 3.9%, over the 2% tolerance: FAIL.
        r = self.results["customer_email_missing"]
        self.assertEqual(r["max_fail_pct"], 2.0)
        self.assertEqual(r["status"], "FAIL")
        # 35 of 169 stale customers is 20.7%, under the 25% tolerance: PASS
        # even though rows were found.
        r = self.results["customer_stale"]
        self.assertGreater(r["failed_rows"], 0)
        self.assertEqual(r["status"], "PASS")
        # A zero-tolerance check with zero failures passes.
        self.assertEqual(self.results["order_id_duplicate"]["status"], "PASS")


if __name__ == "__main__":
    unittest.main()
