-- REFERENTIAL INTEGRITY: child rows whose parent doesn't exist.
--
-- NOT EXISTS is used instead of LEFT JOIN ... IS NULL so that duplicate
-- parent keys can't inflate the counts.

SELECT 'referential_integrity' AS check_category,
       'order_customer_not_found' AS check_name,
       'orders' AS table_name,
       SUM(CASE WHEN o.customer_id IS NOT NULL
                 AND NOT EXISTS (SELECT 1 FROM customers c
                                 WHERE c.customer_id = o.customer_id)
                 THEN 1 ELSE 0 END) AS failed_rows,
       COUNT(*) AS total_rows,
       0 AS max_fail_pct
FROM orders o

UNION ALL
SELECT 'referential_integrity', 'order_line_order_not_found', 'order_lines',
       SUM(CASE WHEN NOT EXISTS (SELECT 1 FROM orders o
                                 WHERE o.order_id = l.order_id)
                 THEN 1 ELSE 0 END),
       COUNT(*), 0
FROM order_lines l

UNION ALL
-- The reverse direction: an order header with no lines at all.
SELECT 'referential_integrity', 'order_without_lines', 'orders',
       SUM(CASE WHEN NOT EXISTS (SELECT 1 FROM order_lines l
                                 WHERE l.order_id = o.order_id)
                 THEN 1 ELSE 0 END),
       COUNT(*), 0
FROM orders o;
