SELECT distinct product_id, product_name
FROM products 
WHERE in_stock = True 
UNION
SELECT distinct product_id, product_name
FROM products
WHERE product_id IN (SELECT DISTINCT product_id
FROM transactions 
WHERE transaction_date >= CURRENT_DATE() - interval 7 day)
