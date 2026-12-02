-- customer_last_name_missing (detail)
-- Returns the rows behind the check's failed_rows count.

SELECT customer_id, first_name, last_name, email
FROM customers
WHERE (last_name IS NULL OR TRIM(last_name) = '')
ORDER BY customer_id;
