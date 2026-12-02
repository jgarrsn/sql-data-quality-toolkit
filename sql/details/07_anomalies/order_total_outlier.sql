-- order_total_outlier (detail)
-- Returns the rows behind the check's failed_rows count.

WITH stats AS (
    SELECT AVG(order_total) AS mean_total,
           AVG(order_total * order_total) - AVG(order_total) * AVG(order_total) AS var_total
    FROM orders
    WHERE order_total >= 0
)
SELECT o.order_id, o.customer_id, o.order_date, o.order_total,
       ROUND(s.mean_total, 2) AS mean_total,
       ROUND((o.order_total - s.mean_total) * (o.order_total - s.mean_total) / s.var_total, 1)
           AS z_squared
FROM orders o
CROSS JOIN stats s
WHERE o.order_total >= 0
  AND (o.order_total - s.mean_total) * (o.order_total - s.mean_total) > 9 * s.var_total
ORDER BY o.order_total DESC;
