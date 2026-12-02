-- order_customer_not_found
-- Orders whose customer doesn't exist. NOT EXISTS is used instead of LEFT JOIN ... IS NULL so duplicate parent keys can't inflate the count.

SELECT 'referential_integrity' AS check_category,
       'order_customer_not_found' AS check_name,
       'orders' AS table_name,
       SUM(CASE WHEN o.customer_id IS NOT NULL
                 AND NOT EXISTS (SELECT 1 FROM customers c WHERE c.customer_id = o.customer_id)
                THEN 1 ELSE 0 END) AS failed_rows,
       COUNT(*) AS total_rows,
       0 AS max_fail_pct
FROM orders o;
