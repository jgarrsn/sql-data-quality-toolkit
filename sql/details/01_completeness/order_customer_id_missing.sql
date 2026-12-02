-- order_customer_id_missing (detail)
-- Returns the rows behind the check's failed_rows count.

SELECT order_id, customer_id, order_date, status, order_total
FROM orders
WHERE customer_id IS NULL
ORDER BY order_id;
