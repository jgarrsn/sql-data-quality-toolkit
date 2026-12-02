-- shipped_order_missing_ship_date (detail)
-- Returns the rows behind the check's failed_rows count.

SELECT order_id, customer_id, order_date, ship_date, status
FROM orders
WHERE status IN ('SHIPPED', 'DELIVERED') AND (ship_date IS NULL OR TRIM(ship_date) = '')
ORDER BY order_id;
