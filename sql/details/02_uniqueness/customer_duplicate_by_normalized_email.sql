-- customer_duplicate_by_normalized_email (detail)
-- Returns the rows behind the check's failed_rows count.

SELECT LOWER(TRIM(c.email)) AS email_key,
       c.customer_id, c.first_name, c.last_name, c.email, c.created_date
FROM customers c
WHERE LOWER(TRIM(c.email)) IN (
    SELECT LOWER(TRIM(email))
    FROM customers
    WHERE email IS NOT NULL AND TRIM(email) <> ''
    GROUP BY LOWER(TRIM(email))
    HAVING COUNT(DISTINCT customer_id) > 1
)
ORDER BY email_key, c.customer_id;
