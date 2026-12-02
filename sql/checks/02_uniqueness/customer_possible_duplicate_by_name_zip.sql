-- customer_possible_duplicate_by_name_zip
-- Fuzzy match: same last name, same ZIP and same first initial under different customer IDs. Catches 'Jen Jones' vs 'Jennifer Jones' even when the emails differ. These are candidates for review, not confirmed duplicates.

SELECT 'uniqueness' AS check_category,
       'customer_possible_duplicate_by_name_zip' AS check_name,
       'customers' AS table_name,
       COALESCE(SUM(id_count - 1), 0) AS failed_rows,
       (SELECT COUNT(*) FROM customers) AS total_rows,
       0 AS max_fail_pct
FROM (
    SELECT COUNT(DISTINCT customer_id) AS id_count
    FROM customers
    WHERE TRIM(last_name) <> '' AND TRIM(first_name) <> '' AND TRIM(zip) <> ''
    GROUP BY LOWER(TRIM(last_name)),
             TRIM(zip),
             LOWER(SUBSTR(TRIM(first_name), 1, 1))
    HAVING COUNT(DISTINCT customer_id) > 1
) d;
