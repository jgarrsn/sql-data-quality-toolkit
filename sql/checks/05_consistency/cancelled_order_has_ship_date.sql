-- cancelled_order_has_ship_date
-- Cancelled orders shouldn't carry a ship date.

SELECT 'consistency' AS check_category,
       'cancelled_order_has_ship_date' AS check_name,
       'orders' AS table_name,
       SUM(CASE WHEN status = 'CANCELLED' AND ship_date IS NOT NULL AND TRIM(ship_date) <> '' THEN 1 ELSE 0 END) AS failed_rows,
       COUNT(*) AS total_rows,
       0 AS max_fail_pct
FROM orders;
