-- order_total_negative (detail)
-- Returns the rows behind the check's failed_rows count.

SELECT order_id, customer_id, order_date, status, order_total
FROM orders
WHERE order_total < 0
ORDER BY order_id;
