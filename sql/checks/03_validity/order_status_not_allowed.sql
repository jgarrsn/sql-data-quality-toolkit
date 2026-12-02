-- order_status_not_allowed
-- Order statuses outside the allowed list.

SELECT 'validity' AS check_category,
       'order_status_not_allowed' AS check_name,
       'orders' AS table_name,
       SUM(CASE WHEN status NOT IN ('NEW', 'SHIPPED', 'DELIVERED', 'CANCELLED') THEN 1 ELSE 0 END) AS failed_rows,
       COUNT(*) AS total_rows,
       0 AS max_fail_pct
FROM orders;
