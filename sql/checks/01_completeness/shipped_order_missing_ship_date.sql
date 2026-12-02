-- shipped_order_missing_ship_date
-- Conditional completeness: shipped or delivered orders must have a ship date.

SELECT 'completeness' AS check_category,
       'shipped_order_missing_ship_date' AS check_name,
       'orders' AS table_name,
       SUM(CASE WHEN status IN ('SHIPPED', 'DELIVERED') AND (ship_date IS NULL OR TRIM(ship_date) = '')
                THEN 1 ELSE 0 END) AS failed_rows,
       COUNT(*) AS total_rows,
       0 AS max_fail_pct
FROM orders;
