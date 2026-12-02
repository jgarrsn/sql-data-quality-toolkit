-- order_without_lines (detail)
-- Returns the rows behind the check's failed_rows count.

SELECT o.order_id, o.customer_id, o.order_date, o.status, o.order_total
FROM orders o
WHERE NOT EXISTS (SELECT 1 FROM order_lines l WHERE l.order_id = o.order_id)
ORDER BY o.order_id;
