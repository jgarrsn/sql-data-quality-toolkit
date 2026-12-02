-- order_id_duplicate (detail)
-- Returns the rows behind the check's failed_rows count.

-- Every row that shares a duplicated key, so the copies can be compared.
SELECT t.*
FROM orders t
WHERE t.order_id IN (
    SELECT order_id
    FROM orders
    GROUP BY order_id
    HAVING COUNT(*) > 1
)
ORDER BY t.order_id;
