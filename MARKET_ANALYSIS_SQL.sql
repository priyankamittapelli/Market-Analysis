use project_orders;
show tables;
select * from orders limit 5;

DESCRIBE aisles;
DESCRIBE departments;
DESCRIBE order_products_train;
DESCRIBE orders;
DESCRIBE products;

SELECT * FROM aisles LIMIT 5;
select * from departments limit 5;
SELECT * FROM order_products_train limit 5;
select * from orders limit 5;
select * from products limit 5;

SELECT 'aisles' as tbl, count(*) as total_rows 
from aisles
UNION ALL SELECT 'departments',count(*) from departments
UNION ALL SELECT 'order_products_train',count(*) from order_products_train
UNION ALL SELECT 'orders',count(*) from orders
UNION ALL SELECT 'products',count(*) from products;

--- NULLs in orders (expected for days_since_prior_order on first orders)
SELECT
SUM(days_since_prior_order IS NULL) AS null_days,
COUNT(*) AS total_orders
FROM orders;

--- Duplicate order IDs? (should return 0 rows)
SELECT order_id,
COUNT(*) FROM orders
GROUP BY order_id 
HAVING COUNT(*)>1;

--- Q1: top 10 aisles by number of products
SELECT
	a.aisle_id,
    a.aisle,
    COUNT(p.product_id) AS total_products
FROM aisles AS a
JOIN products AS p
	ON a.aisle_id=p.aisle_id
GROUP BY a.aisle_id,a.aisle
ORDER BY total_products DESC
LIMIT 10;

--- Q2: unique departments
SELECT COUNT(DISTINCT department_id) AS total_departments
FROM departments;

--- Q3: products per department (the distribution)
SELECT 
	d.department_id,d.department,
    COUNT(p.product_id) AS total_products
FROM departments AS d
LEFT JOIN products AS p
	ON d.department_id = p.department_id
GROUP BY d.department_id,d.department
ORDER BY total_products DESC;

--- Q4: top 10 most reorder rate
SELECT
    p.product_id,
    p.product_name,
    COUNT(*) AS total_orders,
    SUM(op.reordered) AS reorder_count,
    ROUND(AVG(op.reordered) * 100, 2) AS reorder_rate_percentage
FROM order_products_train AS op
JOIN products AS p
    ON op.product_id = p.product_id
GROUP BY p.product_id, p.product_name
ORDER BY reorder_rate_percentage DESC, total_orders DESC
LIMIT 10;

--- Q5: unique users
SELECT COUNT(DISTINCT(user_id)) AS total_unique_users
FROM orders;

--- Q6: avg days between orders per user
SELECT 
	user_id,
    ROUND(AVG(days_since_prior_order),2) AS avg_days_between_orders
FROM orders
WHERE days_since_prior_order IS NOT NULL
GROUP BY user_id
ORDER BY avg_days_between_orders DESC;

--- Q7: orders by hour
SELECT
    order_hour_of_day,
    COUNT(order_id) AS total_orders
FROM orders
GROUP BY order_hour_of_day
ORDER BY total_orders DESC;

--- Q8: order volume by day of the week
SELECT
	order_dow,
    COUNT(order_id) AS total_orders
FROM orders
GROUP BY order_dow
ORDER BY total_orders DESC;

--- Q9: top 10 most ordered products
SELECT 
	p.product_id,
    p.product_name,
    COUNT(*) AS total_orders
FROM order_products_train AS op
JOIN products AS p
	ON op.product_id = p.product_id
GROUP BY p.product_id,p.product_name
ORDER BY total_orders DESC
LIMIT 10;

--- Q10: users who orderd in each department
SELECT
    d.department_id,
    d.department,
    COUNT(DISTINCT o.user_id) AS total_users
FROM orders AS o
JOIN order_products_train AS op
    ON o.order_id = op.order_id
JOIN products AS p			
    ON op.product_id = p.product_id
JOIN departments AS d
    ON p.department_id = d.department_id
GROUP BY d.department_id, d.department
ORDER BY total_users DESC;

--- Q11: avg num of products per order
SELECT
	ROUND(AVG(products_per_order),2) AS avg_products_per_order
FROM(
	SELECT
		order_id,
        COUNT(*) AS products_per_order
	FROM order_products_train
    GROUP BY order_id
) AS order_summary;
		
--- Q12: most reordered products in each department
SELECT
    d.department,
    p.product_id,
    p.product_name,
    SUM(op.reordered) AS reorder_count
FROM order_products_train AS op
JOIN products AS p
    ON op.product_id = p.product_id
JOIN departments AS d
    ON p.department_id = d.department_id
GROUP BY
    d.department_id,
    d.department,
    p.product_id,
    p.product_name
HAVING SUM(op.reordered) = (
    SELECT MAX(pr.reorder_count)
    FROM (
        SELECT
            p2.department_id,
            p2.product_id,
            SUM(op2.reordered) AS reorder_count
        FROM order_products_train AS op2
        JOIN products AS p2
            ON op2.product_id = p2.product_id
        GROUP BY
            p2.department_id,
            p2.product_id
    ) AS pr
    WHERE pr.department_id = d.department_id
)
ORDER BY d.department;

--- Q13: products reordered more than once
SELECT COUNT(*) AS products_reordered_more_than_once
FROM (
	SELECT
		product_id,
        SUM(reordered) AS total_reorders
	FROM order_products_train
    GROUP BY product_id
    HAVING SUM(reordered) > 1
) AS product_summary;

--- Q14: avg products added to cart per order
SELECT
	ROUND(AVG(products_added_to_cart),2) AS avg_products_added_to_cart
FROM(
	SELECT
		order_id,
        MAX(add_to_cart_order) AS products_added_to_cart
	FROM order_products_train
    GROUP BY order_id
) AS order_summary;

--- Q15: full breakdown by hour
SELECT
	order_hour_of_day,
    COUNT(order_id) AS total_orders
FROM orders
GROUP BY order_hour_of_day
ORDER BY order_hour_of_day ASC;

--- Q16: distribution of order sizes
SELECT
	products_per_order,
    COUNT(*) AS number_of_orders
FROM (
	SELECT
		order_id,
        COUNT(*) AS products_per_order
	FROM order_products_train
    GROUP BY order_id
) AS order_summary
GROUP BY products_per_order
ORDER BY products_per_order ASC;

--- Q17: avg reorder rate per aisle
SELECT
    a.aisle_id,
    a.aisle,
    ROUND(AVG(op.reordered) * 100, 2) AS avg_reorder_rate,
    COUNT(*) AS total_product_records
FROM order_products_train AS op
JOIN products AS p
    ON op.product_id = p.product_id
JOIN aisles AS a
    ON p.aisle_id = a.aisle_id
GROUP BY a.aisle_id, a.aisle
ORDER BY avg_reorder_rate DESC;

--- Q18: avg order size by day of week
SELECT
    o.order_dow,
    ROUND(AVG(order_summary.products_per_order), 2)
        AS avg_order_size
FROM orders AS o
JOIN (
    SELECT
        order_id,
        COUNT(*) AS products_per_order
    FROM order_products_train
    GROUP BY order_id
) AS order_summary
    ON o.order_id = order_summary.order_id
GROUP BY o.order_dow
ORDER BY o.order_dow ASC;

--- Q19: top 10 users by number of orders
SELECT
	user_id,
    COUNT(order_id) AS total_orders
FROM orders
GROUP BY user_id
ORDER BY total_orders DESC
LIMIT 10;

--- Q20: number of products in each aisle and department
SELECT
    d.department_id,
    d.department,
    a.aisle_id,
    a.aisle,
    COUNT(p.product_id) AS total_products
FROM products AS p
JOIN aisles AS a
    ON p.aisle_id = a.aisle_id
JOIN departments AS d
    ON p.department_id = d.department_id
GROUP BY
    d.department_id,
    d.department,
    a.aisle_id,
    a.aisle
ORDER BY
    d.department,
    a.aisle;
    
SELECT 1;
USE project_orders;
SELECT COUNT(*) FROM products;
SELECT COUNT(*) FROM order_products_train;
SELECT
    TABLE_NAME,
    TABLE_ROWS,
    DATA_LENGTH / 1024 / 1024 AS size_MB
FROM information_schema.TABLES
WHERE TABLE_SCHEMA = 'project_orders'
AND TABLE_NAME = 'order_products_train';
SELECT *
FROM project_orders.order_products_train
LIMIT 5;
SHOW INDEX FROM order_products_train;
SHOW INDEX FROM products;
SHOW TABLE STATUS
WHERE Name = 'order_products_train';
CREATE INDEX idx_product_id
ON order_products_train(product_id);

USE project_orders;

SELECT
    p.product_id,
    p.product_name,
    t.total_orders
FROM
(
    SELECT
        product_id,
        COUNT(*) AS total_orders
    FROM order_products_train
    GROUP BY product_id
) AS t
JOIN products AS p
    ON t.product_id = p.product_id
ORDER BY t.total_orders DESC
LIMIT 10;