-- load_row_count_drop
-- Tables whose latest load has fewer than 80% of the rows of the load before it.
-- A sudden drop usually means a partial file or a failed upstream job.
-- One row per table: failed_rows is the number of tables that dropped.

WITH ranked AS (
    SELECT table_name, load_date, row_count,
           ROW_NUMBER() OVER (PARTITION BY table_name ORDER BY load_date DESC) AS rn
    FROM load_history
),
latest_vs_prior AS (
    SELECT cur.table_name,
           cur.load_date AS latest_load,
           cur.row_count AS latest_rows,
           prv.load_date AS prior_load,
           prv.row_count AS prior_rows
    FROM ranked cur
    JOIN ranked prv ON prv.table_name = cur.table_name AND prv.rn = 2
    WHERE cur.rn = 1
)
SELECT 'anomalies' AS check_category,
       'load_row_count_drop' AS check_name,
       'load_history' AS table_name,
       SUM(CASE WHEN latest_rows < 0.8 * prior_rows THEN 1 ELSE 0 END) AS failed_rows,
       COUNT(*) AS total_rows,
       0 AS max_fail_pct
FROM latest_vs_prior;
