-- order_without_lines
-- The reverse direction: order headers with no lines at all.

SELECT 'referential_integrity' AS check_category,
       'order_without_lines' AS check_name,
       'orders' AS table_name,
       SUM(CASE WHEN NOT EXISTS (SELECT 1 FROM order_lines l WHERE l.order_id = o.order_id)
                THEN 1 ELSE 0 END) AS failed_rows,
       COUNT(*) AS total_rows,
       0 AS max_fail_pct
FROM orders o;
