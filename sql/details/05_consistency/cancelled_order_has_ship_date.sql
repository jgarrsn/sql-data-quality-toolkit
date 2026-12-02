-- cancelled_order_has_ship_date (detail)
-- Returns the rows behind the check's failed_rows count.

SELECT order_id, customer_id, order_date, ship_date, status
FROM orders
WHERE status = 'CANCELLED' AND ship_date IS NOT NULL AND TRIM(ship_date) <> ''
ORDER BY order_id;
