-- order_amount_control_total
-- Control total: a single row that fails if the grand totals disagree at all.
-- Oracle needs FROM dual on the SELECT below.

SELECT 'reconciliation' AS check_category,
       'order_amount_control_total' AS check_name,
       'orders' AS table_name,
       CASE WHEN ABS((SELECT SUM(order_total) FROM orders_source)
                   - (SELECT SUM(order_total) FROM orders)) > 0.01
            THEN 1 ELSE 0 END AS failed_rows,
       1 AS total_rows,
       0 AS max_fail_pct;
