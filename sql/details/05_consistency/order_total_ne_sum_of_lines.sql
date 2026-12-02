-- order_total_ne_sum_of_lines (detail)
-- Returns the rows behind the check's failed_rows count.

SELECT o.order_id, o.order_total AS header_total,
       ROUND(l.line_total, 2) AS sum_of_lines,
       ROUND(o.order_total - l.line_total, 2) AS difference
FROM orders o
JOIN (
    SELECT order_id, SUM(quantity * unit_price) AS line_total
    FROM order_lines
    GROUP BY order_id
) l ON l.order_id = o.order_id
WHERE ABS(o.order_total - l.line_total) > 0.01
ORDER BY o.order_id;
