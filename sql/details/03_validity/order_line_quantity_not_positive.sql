-- order_line_quantity_not_positive (detail)
-- Returns the rows behind the check's failed_rows count.

SELECT line_id, order_id, sku, quantity, unit_price
FROM order_lines
WHERE quantity <= 0
ORDER BY line_id;
