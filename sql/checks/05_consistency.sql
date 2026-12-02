-- CONSISTENCY: fields that are each valid on their own but contradict
-- each other.

SELECT 'consistency' AS check_category,
       'order_shipped_before_ordered' AS check_name,
       'orders' AS table_name,
       SUM(CASE WHEN ship_date IS NOT NULL AND TRIM(ship_date) <> ''
                 AND ship_date < order_date THEN 1 ELSE 0 END) AS failed_rows,
       COUNT(*) AS total_rows,
       0 AS max_fail_pct
FROM orders

UNION ALL
-- Header total must equal the sum of its lines (to the cent).
SELECT 'consistency', 'order_total_ne_sum_of_lines', 'orders',
       SUM(CASE WHEN l.line_total IS NOT NULL
                 AND ABS(o.order_total - l.line_total) > 0.01 THEN 1 ELSE 0 END),
       COUNT(*), 0
FROM orders o
LEFT JOIN (
    SELECT order_id, SUM(quantity * unit_price) AS line_total
    FROM order_lines
    GROUP BY order_id
) l ON l.order_id = o.order_id

UNION ALL
-- Cancelled orders shouldn't carry a ship date.
SELECT 'consistency', 'cancelled_order_has_ship_date', 'orders',
       SUM(CASE WHEN status = 'CANCELLED'
                 AND ship_date IS NOT NULL AND TRIM(ship_date) <> ''
                 THEN 1 ELSE 0 END),
       COUNT(*), 0
FROM orders;
