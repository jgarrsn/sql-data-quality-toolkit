-- customer_last_name_missing
-- Customers with no last name.

SELECT 'completeness' AS check_category,
       'customer_last_name_missing' AS check_name,
       'customers' AS table_name,
       SUM(CASE WHEN (last_name IS NULL OR TRIM(last_name) = '') THEN 1 ELSE 0 END) AS failed_rows,
       COUNT(*) AS total_rows,
       0 AS max_fail_pct
FROM customers;
