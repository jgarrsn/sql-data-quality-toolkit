-- order_total_ne_sum_of_lines
-- Header total must equal the sum of its lines, to the cent.

SELECT 'consistency' AS check_category,
       'order_total_ne_sum_of_lines' AS check_name,
       'orders' AS table_name,
       SUM(CASE WHEN l.line_total IS NOT NULL
                 AND ABS(o.order_total - l.line_total) > 0.01 THEN 1 ELSE 0 END) AS failed_rows,
       COUNT(*) AS total_rows,
       0 AS max_fail_pct
FROM orders o
LEFT JOIN (
    SELECT order_id, SUM(quantity * unit_price) AS line_total
    FROM order_lines
    GROUP BY order_id
) l ON l.order_id = o.order_id;
