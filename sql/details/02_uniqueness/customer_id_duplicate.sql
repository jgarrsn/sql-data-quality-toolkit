-- customer_id_duplicate (detail)
-- Returns the rows behind the check's failed_rows count.

-- Every row that shares a duplicated key, so the copies can be compared.
SELECT t.*
FROM customers t
WHERE t.customer_id IN (
    SELECT customer_id
    FROM customers
    GROUP BY customer_id
    HAVING COUNT(*) > 1
)
ORDER BY t.customer_id;
