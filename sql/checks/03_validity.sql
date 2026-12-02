-- VALIDITY: values that are present but wrong.
--
-- Only populated values are tested here; missing values are the
-- completeness checks' job, so a NULL is not counted twice.

SELECT 'validity' AS check_category,
       'customer_email_format' AS check_name,
       'customers' AS table_name,
       SUM(CASE WHEN TRIM(email) <> ''
                 AND (TRIM(email) NOT LIKE '%_@_%._%'
                      OR TRIM(email) LIKE '% %') THEN 1 ELSE 0 END) AS failed_rows,
       COUNT(*) AS total_rows,
       0 AS max_fail_pct
FROM customers

UNION ALL
SELECT 'validity', 'customer_state_not_in_reference', 'customers',
       SUM(CASE WHEN TRIM(c.state) <> '' AND r.state_code IS NULL THEN 1 ELSE 0 END),
       COUNT(*), 0
FROM customers c
LEFT JOIN ref_states r ON r.state_code = UPPER(TRIM(c.state))

UNION ALL
-- US ZIP: exactly 5 digits. Pattern syntax differs by engine:
--   SQLite:     zip GLOB '*[^0-9]*'          (used here)
--   SQL Server: zip LIKE '%[^0-9]%'
--   Oracle:     NOT REGEXP_LIKE(zip, '^[0-9]{5}$')
SELECT 'validity', 'customer_zip_format', 'customers',
       SUM(CASE WHEN TRIM(zip) <> ''
                 AND (LENGTH(TRIM(zip)) <> 5
                      OR TRIM(zip) GLOB '*[^0-9]*') THEN 1 ELSE 0 END),
       COUNT(*), 0
FROM customers

UNION ALL
SELECT 'validity', 'customer_created_date_in_future', 'customers',
       SUM(CASE WHEN created_date > CURRENT_DATE THEN 1 ELSE 0 END),
       COUNT(*), 0
FROM customers

UNION ALL
SELECT 'validity', 'order_status_not_allowed', 'orders',
       SUM(CASE WHEN status NOT IN ('NEW', 'SHIPPED', 'DELIVERED', 'CANCELLED')
                 THEN 1 ELSE 0 END),
       COUNT(*), 0
FROM orders

UNION ALL
SELECT 'validity', 'order_total_negative', 'orders',
       SUM(CASE WHEN order_total < 0 THEN 1 ELSE 0 END),
       COUNT(*), 0
FROM orders

UNION ALL
SELECT 'validity', 'order_line_quantity_not_positive', 'order_lines',
       SUM(CASE WHEN quantity <= 0 THEN 1 ELSE 0 END),
       COUNT(*), 0
FROM order_lines;
