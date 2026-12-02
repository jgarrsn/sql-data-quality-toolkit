-- orders_not_in_source
-- Orders in the target with no matching source row.

SELECT 'reconciliation' AS check_category,
       'orders_not_in_source' AS check_name,
       'orders' AS table_name,
       SUM(CASE WHEN NOT EXISTS (SELECT 1 FROM orders_source s WHERE s.order_id = t.order_id)
                THEN 1 ELSE 0 END) AS failed_rows,
       COUNT(*) AS total_rows,
       0 AS max_fail_pct
FROM orders t;
