-- order_shipped_before_ordered (detail)
-- Returns the rows behind the check's failed_rows count.

SELECT order_id, customer_id, order_date, ship_date, status
FROM orders
WHERE ship_date IS NOT NULL AND TRIM(ship_date) <> '' AND ship_date < order_date
ORDER BY order_id;
