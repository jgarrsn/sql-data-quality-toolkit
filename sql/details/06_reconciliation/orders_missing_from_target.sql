-- orders_missing_from_target (detail)
-- Returns the rows behind the check's failed_rows count.

SELECT s.order_id, s.customer_id, s.order_date, s.status, s.order_total
FROM orders_source s
WHERE NOT EXISTS (SELECT 1 FROM orders t WHERE t.order_id = s.order_id)
ORDER BY s.order_id;
