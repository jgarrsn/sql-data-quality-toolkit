-- customer_state_missing (detail)
-- Returns the rows behind the check's failed_rows count.

SELECT customer_id, first_name, last_name, state
FROM customers
WHERE (state IS NULL OR TRIM(state) = '')
ORDER BY customer_id;
