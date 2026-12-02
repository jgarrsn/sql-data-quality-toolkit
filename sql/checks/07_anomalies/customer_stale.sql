-- customer_stale
-- Customers whose most recent order is more than 180 days before the latest
-- order in the data. Measured against the data's own latest date rather than
-- today, so the result doesn't drift as time passes. Tolerates up to 25%.
-- Date math by engine:
--   SQLite:     DATE(x, '-180 days')   (used here)
--   Oracle:     x - 180
--   SQL Server: DATEADD(day, -180, x)

WITH as_of AS (
    SELECT MAX(order_date) AS as_of_date FROM orders
),
last_order AS (
    SELECT customer_id, MAX(order_date) AS last_order_date
    FROM orders
    GROUP BY customer_id
)
SELECT 'anomalies' AS check_category,
       'customer_stale' AS check_name,
       'customers' AS table_name,
       SUM(CASE WHEN lo.last_order_date < DATE(a.as_of_date, '-180 days') THEN 1 ELSE 0 END) AS failed_rows,
       COUNT(*) AS total_rows,
       25.0 AS max_fail_pct
FROM last_order lo
CROSS JOIN as_of a
WHERE EXISTS (SELECT 1 FROM customers c WHERE c.customer_id = lo.customer_id);
