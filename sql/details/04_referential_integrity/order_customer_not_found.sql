-- order_customer_not_found (detail)
-- Returns the rows behind the check's failed_rows count.

SELECT o.order_id, o.customer_id, o.order_date, o.status, o.order_total
FROM orders o
WHERE o.customer_id IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM customers c WHERE c.customer_id = o.customer_id)
ORDER BY o.order_id;
