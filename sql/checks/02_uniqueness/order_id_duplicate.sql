-- order_id_duplicate
-- Order IDs that appear more than once. failed_rows is the number of extra rows, i.e. how many you would remove to make the key unique.

SELECT 'uniqueness' AS check_category,
       'order_id_duplicate' AS check_name,
       'orders' AS table_name,
       COUNT(*) - COUNT(DISTINCT order_id) AS failed_rows,
       COUNT(*) AS total_rows,
       0 AS max_fail_pct
FROM orders;
