-- order_line_order_not_found (detail)
-- Returns the rows behind the check's failed_rows count.

SELECT l.line_id, l.order_id, l.sku, l.quantity, l.unit_price
FROM order_lines l
WHERE NOT EXISTS (SELECT 1 FROM orders o WHERE o.order_id = l.order_id)
ORDER BY l.line_id;
