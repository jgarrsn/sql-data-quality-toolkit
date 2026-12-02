-- customer_zip_format (detail)
-- Returns the rows behind the check's failed_rows count.

SELECT customer_id, first_name, last_name, zip
FROM customers
WHERE TRIM(zip) <> '' AND (LENGTH(TRIM(zip)) <> 5 OR TRIM(zip) GLOB '*[^0-9]*')
ORDER BY customer_id;
