-- orders_not_in_source (detail)
-- Returns the rows behind the check's failed_rows count.

SELECT t.order_id, t.customer_id, t.order_date, t.status, t.order_total
FROM orders t
WHERE NOT EXISTS (SELECT 1 FROM orders_source s WHERE s.order_id = t.order_id)
ORDER BY t.order_id;
