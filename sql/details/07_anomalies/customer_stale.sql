-- customer_stale (detail)
-- Returns the rows behind the check's failed_rows count.

WITH as_of AS (
    SELECT MAX(order_date) AS as_of_date FROM orders
),
last_order AS (
    SELECT customer_id, MAX(order_date) AS last_order_date
    FROM orders
    GROUP BY customer_id
)
SELECT lo.customer_id, lo.last_order_date, a.as_of_date
FROM last_order lo
CROSS JOIN as_of a
WHERE EXISTS (SELECT 1 FROM customers c WHERE c.customer_id = lo.customer_id)
  AND lo.last_order_date < DATE(a.as_of_date, '-180 days')
ORDER BY lo.last_order_date, lo.customer_id;
