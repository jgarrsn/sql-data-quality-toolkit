-- order_line_quantity_not_positive
-- Order lines with zero or negative quantity.

SELECT 'validity' AS check_category,
       'order_line_quantity_not_positive' AS check_name,
       'order_lines' AS table_name,
       SUM(CASE WHEN quantity <= 0 THEN 1 ELSE 0 END) AS failed_rows,
       COUNT(*) AS total_rows,
       0 AS max_fail_pct
FROM order_lines;
