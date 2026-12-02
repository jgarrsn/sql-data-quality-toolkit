-- customer_created_date_in_future (detail)
-- Returns the rows behind the check's failed_rows count.

SELECT customer_id, first_name, last_name, created_date
FROM customers
WHERE created_date > CURRENT_DATE
ORDER BY customer_id;
