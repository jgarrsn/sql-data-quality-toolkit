-- COMPLETENESS: are required fields populated?
--
-- Every check file returns the same six columns, so results from all
-- categories stack into one report:
--   check_category | check_name | table_name | failed_rows | total_rows | max_fail_pct
--
-- max_fail_pct is the tolerance: the check passes when
-- failed_rows / total_rows * 100 <= max_fail_pct. Use 0 for hard rules.
--
-- Blank and whitespace-only values count as missing, not just NULLs.

SELECT 'completeness' AS check_category,
       'customer_email_missing' AS check_name,
       'customers' AS table_name,
       SUM(CASE WHEN email IS NULL OR TRIM(email) = '' THEN 1 ELSE 0 END) AS failed_rows,
       COUNT(*) AS total_rows,
       2.0 AS max_fail_pct
FROM customers

UNION ALL
SELECT 'completeness', 'customer_last_name_missing', 'customers',
       SUM(CASE WHEN last_name IS NULL OR TRIM(last_name) = '' THEN 1 ELSE 0 END),
       COUNT(*), 0
FROM customers

UNION ALL
SELECT 'completeness', 'customer_state_missing', 'customers',
       SUM(CASE WHEN state IS NULL OR TRIM(state) = '' THEN 1 ELSE 0 END),
       COUNT(*), 0
FROM customers

UNION ALL
SELECT 'completeness', 'order_customer_id_missing', 'orders',
       SUM(CASE WHEN customer_id IS NULL THEN 1 ELSE 0 END),
       COUNT(*), 0
FROM orders

UNION ALL
-- Conditional completeness: shipped/delivered orders must have a ship date.
SELECT 'completeness', 'shipped_order_missing_ship_date', 'orders',
       SUM(CASE WHEN status IN ('SHIPPED', 'DELIVERED')
                 AND (ship_date IS NULL OR TRIM(ship_date) = '') THEN 1 ELSE 0 END),
       COUNT(*), 0
FROM orders;
