-- customer_email_missing
-- Customers with no email. Blank and whitespace-only values count as missing. Tolerates up to 2%.

SELECT 'completeness' AS check_category,
       'customer_email_missing' AS check_name,
       'customers' AS table_name,
       SUM(CASE WHEN (email IS NULL OR TRIM(email) = '') THEN 1 ELSE 0 END) AS failed_rows,
       COUNT(*) AS total_rows,
       2.0 AS max_fail_pct
FROM customers;
