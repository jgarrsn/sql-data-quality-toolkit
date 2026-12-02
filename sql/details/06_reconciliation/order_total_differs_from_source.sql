-- order_total_differs_from_source (detail)
-- Returns the rows behind the check's failed_rows count.

SELECT t.order_id, s.order_total AS source_total, t.order_total AS target_total,
       ROUND(t.order_total - s.order_total, 2) AS difference
FROM orders t
JOIN orders_source s ON s.order_id = t.order_id
WHERE ABS(t.order_total - s.order_total) > 0.01
ORDER BY t.order_id;
