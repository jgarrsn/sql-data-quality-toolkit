-- customer_zip_format
-- US ZIP codes must be exactly 5 digits. Pattern syntax differs by engine:
--   SQLite:     zip GLOB '*[^0-9]*'          (used here)
--   SQL Server: zip LIKE '%[^0-9]%'
--   Oracle:     NOT REGEXP_LIKE(zip, '^[0-9]{5}$')

SELECT 'validity' AS check_category,
       'customer_zip_format' AS check_name,
       'customers' AS table_name,
       SUM(CASE WHEN TRIM(zip) <> '' AND (LENGTH(TRIM(zip)) <> 5 OR TRIM(zip) GLOB '*[^0-9]*') THEN 1 ELSE 0 END) AS failed_rows,
       COUNT(*) AS total_rows,
       0 AS max_fail_pct
FROM customers;
