-- order_line_order_not_found
-- Order lines whose order header doesn't exist.

SELECT 'referential_integrity' AS check_category,
       'order_line_order_not_found' AS check_name,
       'order_lines' AS table_name,
       SUM(CASE WHEN NOT EXISTS (SELECT 1 FROM orders o WHERE o.order_id = l.order_id)
                THEN 1 ELSE 0 END) AS failed_rows,
       COUNT(*) AS total_rows,
       0 AS max_fail_pct
FROM order_lines l;
