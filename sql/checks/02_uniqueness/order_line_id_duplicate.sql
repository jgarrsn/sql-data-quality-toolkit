-- order_line_id_duplicate
-- Order line IDs that appear more than once. failed_rows is the number of extra rows, i.e. how many you would remove to make the key unique.

SELECT 'uniqueness' AS check_category,
       'order_line_id_duplicate' AS check_name,
       'order_lines' AS table_name,
       COUNT(*) - COUNT(DISTINCT line_id) AS failed_rows,
       COUNT(*) AS total_rows,
       0 AS max_fail_pct
FROM order_lines;
