-- customer_state_not_in_reference (detail)
-- Returns the rows behind the check's failed_rows count.

SELECT c.customer_id, c.first_name, c.last_name, c.state
FROM customers c
LEFT JOIN ref_states r ON r.state_code = UPPER(TRIM(c.state))
WHERE TRIM(c.state) <> '' AND r.state_code IS NULL
ORDER BY c.customer_id;
