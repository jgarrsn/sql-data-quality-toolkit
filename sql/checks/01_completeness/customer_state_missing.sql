-- customer_state_missing
-- Customers with no state.

SELECT 'completeness' AS check_category,
       'customer_state_missing' AS check_name,
       'customers' AS table_name,
       SUM(CASE WHEN (state IS NULL OR TRIM(state) = '') THEN 1 ELSE 0 END) AS failed_rows,
       COUNT(*) AS total_rows,
       0 AS max_fail_pct
FROM customers;
