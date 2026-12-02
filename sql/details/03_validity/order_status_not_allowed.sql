-- order_status_not_allowed (detail)
-- Returns the rows behind the check's failed_rows count.

SELECT order_id, customer_id, order_date, status
FROM orders
WHERE status NOT IN ('NEW', 'SHIPPED', 'DELIVERED', 'CANCELLED')
ORDER BY order_id;
