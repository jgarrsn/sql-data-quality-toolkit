-- customer_duplicate_by_normalized_email
-- The same email, after trimming and lowercasing, held under different customer IDs. A primary key check never catches this kind of duplicate.

SELECT 'uniqueness' AS check_category,
       'customer_duplicate_by_normalized_email' AS check_name,
       'customers' AS table_name,
       COALESCE(SUM(id_count - 1), 0) AS failed_rows,
       (SELECT COUNT(*) FROM customers) AS total_rows,
       0 AS max_fail_pct
FROM (
    SELECT LOWER(TRIM(email)) AS email_key,
           COUNT(DISTINCT customer_id) AS id_count
    FROM customers
    WHERE email IS NOT NULL AND TRIM(email) <> ''
    GROUP BY LOWER(TRIM(email))
    HAVING COUNT(DISTINCT customer_id) > 1
) d;
