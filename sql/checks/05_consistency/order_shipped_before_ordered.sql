-- order_shipped_before_ordered
-- Orders with a ship date earlier than the order date.

SELECT 'consistency' AS check_category,
       'order_shipped_before_ordered' AS check_name,
       'orders' AS table_name,
       SUM(CASE WHEN ship_date IS NOT NULL AND TRIM(ship_date) <> '' AND ship_date < order_date THEN 1 ELSE 0 END) AS failed_rows,
       COUNT(*) AS total_rows,
       0 AS max_fail_pct
FROM orders;
