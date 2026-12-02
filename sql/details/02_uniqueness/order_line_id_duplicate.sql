-- order_line_id_duplicate (detail)
-- Returns the rows behind the check's failed_rows count.

-- Every row that shares a duplicated key, so the copies can be compared.
SELECT t.*
FROM order_lines t
WHERE t.line_id IN (
    SELECT line_id
    FROM order_lines
    GROUP BY line_id
    HAVING COUNT(*) > 1
)
ORDER BY t.line_id;
