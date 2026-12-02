-- order_amount_control_total (detail)
-- Returns the rows behind the check's failed_rows count.

SELECT (SELECT COUNT(*) FROM orders_source) AS source_rows,
       (SELECT COUNT(*) FROM orders) AS target_rows,
       ROUND((SELECT SUM(order_total) FROM orders_source), 2) AS source_total,
       ROUND((SELECT SUM(order_total) FROM orders), 2) AS target_total,
       ROUND((SELECT SUM(order_total) FROM orders_source)
           - (SELECT SUM(order_total) FROM orders), 2) AS difference;
