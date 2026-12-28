SELECT product_id, product_name, category
FROM products AS p 
WHERE NOT EXISTS (SELECT product_id FROM transactions AS t WHERE t.product_id = p.product_id)
