-- orders_missing_from_target
-- Orders in the source extract that never arrived in the target table.

SELECT 'reconciliation' AS check_category,
       'orders_missing_from_target' AS check_name,
       'orders' AS table_name,
       SUM(CASE WHEN NOT EXISTS (SELECT 1 FROM orders t WHERE t.order_id = s.order_id)
                THEN 1 ELSE 0 END) AS failed_rows,
       COUNT(*) AS total_rows,
       0 AS max_fail_pct
FROM orders_source s;
