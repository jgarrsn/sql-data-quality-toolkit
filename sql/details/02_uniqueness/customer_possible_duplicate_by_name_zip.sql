-- customer_possible_duplicate_by_name_zip (detail)
-- Returns the rows behind the check's failed_rows count.

WITH match_keys AS (
    SELECT customer_id,
           LOWER(TRIM(last_name)) || '|' || TRIM(zip) || '|'
               || LOWER(SUBSTR(TRIM(first_name), 1, 1)) AS match_key
    FROM customers
    WHERE TRIM(last_name) <> '' AND TRIM(first_name) <> '' AND TRIM(zip) <> ''
),
dup_keys AS (
    SELECT match_key
    FROM match_keys
    GROUP BY match_key
    HAVING COUNT(DISTINCT customer_id) > 1
)
SELECT DISTINCT m.match_key, c.customer_id, c.first_name, c.last_name,
       c.email, c.zip, c.created_date
FROM match_keys m
JOIN dup_keys d ON d.match_key = m.match_key
JOIN customers c ON c.customer_id = m.customer_id
ORDER BY m.match_key, c.customer_id;
