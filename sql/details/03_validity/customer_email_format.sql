-- customer_email_format (detail)
-- Returns the rows behind the check's failed_rows count.

SELECT customer_id, first_name, last_name, email
FROM customers
WHERE TRIM(email) <> '' AND (TRIM(email) NOT LIKE '%_@_%._%' OR TRIM(email) LIKE '% %')
ORDER BY customer_id;
