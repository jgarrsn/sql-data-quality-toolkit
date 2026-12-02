-- RECONCILIATION: did the target receive what the source sent?
--
-- orders_source is the upstream extract; orders is what landed.
-- The classic three-way check: row counts, missing keys in each direction,
-- and value drift on keys present in both.

SELECT 'reconciliation' AS check_category,
       'orders_missing_from_target' AS check_name,
       'orders' AS table_name,
       SUM(CASE WHEN NOT EXISTS (SELECT 1 FROM orders t
                                 WHERE t.order_id = s.order_id)
                 THEN 1 ELSE 0 END) AS failed_rows,
       COUNT(*) AS total_rows,
       0 AS max_fail_pct
FROM orders_source s

UNION ALL
SELECT 'reconciliation', 'orders_not_in_source', 'orders',
       SUM(CASE WHEN NOT EXISTS (SELECT 1 FROM orders_source s
                                 WHERE s.order_id = t.order_id)
                 THEN 1 ELSE 0 END),
       COUNT(*), 0
FROM orders t

UNION ALL
SELECT 'reconciliation', 'order_total_differs_from_source', 'orders',
       SUM(CASE WHEN ABS(t.order_total - s.order_total) > 0.01 THEN 1 ELSE 0 END),
       COUNT(*), 0
FROM orders t
JOIN orders_source s ON s.order_id = t.order_id

UNION ALL
-- Control total: one row that fails if the grand totals disagree at all.
SELECT 'reconciliation', 'order_amount_control_total', 'orders',
       CASE WHEN ABS((SELECT SUM(order_total) FROM orders_source)
                   - (SELECT SUM(order_total) FROM orders)) > 0.01
            THEN 1 ELSE 0 END,
       1, 0;
