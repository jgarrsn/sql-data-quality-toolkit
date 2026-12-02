-- order_total_outlier
-- Orders more than 3 standard deviations above or below the mean total.
-- Compares squared distance to 9 x variance, which avoids SQRT/STDEV and
-- so runs unchanged on engines that lack them. Negative totals are left to
-- the validity check. On Oracle or SQL Server, STDDEV / STDEV works too.

WITH stats AS (
    SELECT AVG(order_total) AS mean_total,
           AVG(order_total * order_total) - AVG(order_total) * AVG(order_total) AS var_total
    FROM orders
    WHERE order_total >= 0
)
SELECT 'anomalies' AS check_category,
       'order_total_outlier' AS check_name,
       'orders' AS table_name,
       SUM(CASE WHEN (o.order_total - s.mean_total) * (o.order_total - s.mean_total)
                     > 9 * s.var_total THEN 1 ELSE 0 END) AS failed_rows,
       COUNT(*) AS total_rows,
       0 AS max_fail_pct
FROM orders o
CROSS JOIN stats s
WHERE o.order_total >= 0;
