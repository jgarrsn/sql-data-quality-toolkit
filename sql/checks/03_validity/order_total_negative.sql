-- order_total_negative
-- Orders with a negative total.

SELECT 'validity' AS check_category,
       'order_total_negative' AS check_name,
       'orders' AS table_name,
       SUM(CASE WHEN order_total < 0 THEN 1 ELSE 0 END) AS failed_rows,
       COUNT(*) AS total_rows,
       0 AS max_fail_pct
FROM orders;
