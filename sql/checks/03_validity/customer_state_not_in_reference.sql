-- customer_state_not_in_reference
-- State codes not found in the ref_states lookup table.

SELECT 'validity' AS check_category,
       'customer_state_not_in_reference' AS check_name,
       'customers' AS table_name,
       SUM(CASE WHEN TRIM(c.state) <> '' AND r.state_code IS NULL THEN 1 ELSE 0 END) AS failed_rows,
       COUNT(*) AS total_rows,
       0 AS max_fail_pct
FROM customers c
LEFT JOIN ref_states r ON r.state_code = UPPER(TRIM(c.state));
