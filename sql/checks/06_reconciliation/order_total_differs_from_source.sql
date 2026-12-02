-- order_total_differs_from_source
-- Orders present on both sides whose totals don't match.

SELECT 'reconciliation' AS check_category,
       'order_total_differs_from_source' AS check_name,
       'orders' AS table_name,
       SUM(CASE WHEN ABS(t.order_total - s.order_total) > 0.01 THEN 1 ELSE 0 END) AS failed_rows,
       COUNT(*) AS total_rows,
       0 AS max_fail_pct
FROM orders t
JOIN orders_source s ON s.order_id = t.order_id;
