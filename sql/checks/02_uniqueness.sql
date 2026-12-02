-- UNIQUENESS: duplicate keys and duplicate entities.
--
-- failed_rows counts every row involved in a duplicate group beyond the first,
-- i.e. the number of rows you would need to remove to make the key unique.

SELECT 'uniqueness' AS check_category,
       'customer_id_duplicate' AS check_name,
       'customers' AS table_name,
       COUNT(*) - COUNT(DISTINCT customer_id) AS failed_rows,
       COUNT(*) AS total_rows,
       0 AS max_fail_pct
FROM customers

UNION ALL
SELECT 'uniqueness', 'order_id_duplicate', 'orders',
       COUNT(*) - COUNT(DISTINCT order_id), COUNT(*), 0
FROM orders

UNION ALL
SELECT 'uniqueness', 'order_line_id_duplicate', 'order_lines',
       COUNT(*) - COUNT(DISTINCT line_id), COUNT(*), 0
FROM order_lines

UNION ALL
-- Entity-level duplicates: the same email after normalizing case and
-- whitespace, held under different customer IDs. This is the kind of
-- duplicate a primary key check never catches.
SELECT 'uniqueness', 'customer_duplicate_by_normalized_email', 'customers',
       COALESCE(SUM(dup_count - 1), 0),
       (SELECT COUNT(*) FROM customers),
       0
FROM (
    SELECT LOWER(TRIM(email)) AS email_key,
           COUNT(DISTINCT customer_id) AS dup_count
    FROM customers
    WHERE email IS NOT NULL AND TRIM(email) <> ''
    GROUP BY LOWER(TRIM(email))
    HAVING COUNT(DISTINCT customer_id) > 1
) d;
