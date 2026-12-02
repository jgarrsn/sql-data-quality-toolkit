-- customer_email_format
-- Populated emails that don't look like name@domain.tld or contain spaces. Missing emails are left to the completeness check so nothing is counted twice.

SELECT 'validity' AS check_category,
       'customer_email_format' AS check_name,
       'customers' AS table_name,
       SUM(CASE WHEN TRIM(email) <> '' AND (TRIM(email) NOT LIKE '%_@_%._%' OR TRIM(email) LIKE '% %') THEN 1 ELSE 0 END) AS failed_rows,
       COUNT(*) AS total_rows,
       0 AS max_fail_pct
FROM customers;
