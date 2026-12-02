-- customer_created_date_in_future
-- Customer records dated after today.

SELECT 'validity' AS check_category,
       'customer_created_date_in_future' AS check_name,
       'customers' AS table_name,
       SUM(CASE WHEN created_date > CURRENT_DATE THEN 1 ELSE 0 END) AS failed_rows,
       COUNT(*) AS total_rows,
       0 AS max_fail_pct
FROM customers;
