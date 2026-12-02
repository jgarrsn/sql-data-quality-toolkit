-- customer_email_missing (detail)
-- Returns the rows behind the check's failed_rows count.

SELECT customer_id, first_name, last_name, email
FROM customers
WHERE (email IS NULL OR TRIM(email) = '')
ORDER BY customer_id;
