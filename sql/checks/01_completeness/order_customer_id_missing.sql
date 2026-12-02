-- order_customer_id_missing
-- Orders with no customer ID.

SELECT 'completeness' AS check_category,
       'order_customer_id_missing' AS check_name,
       'orders' AS table_name,
       SUM(CASE WHEN customer_id IS NULL THEN 1 ELSE 0 END) AS failed_rows,
       COUNT(*) AS total_rows,
       0 AS max_fail_pct
FROM orders;
