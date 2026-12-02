-- load_row_count_drop (detail)
-- Returns the rows behind the check's failed_rows count.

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
SELECT table_name, prior_load, prior_rows, latest_load, latest_rows,
       ROUND(100.0 * (latest_rows - prior_rows) / prior_rows, 1) AS pct_change
FROM latest_vs_prior
WHERE latest_rows < 0.8 * prior_rows
ORDER BY table_name;
