SELECT product_id, product_name
FROM products
WHERE in_stock = true
  AND product_id IN (SELECT product_id FROM transactions GROUP BY 1 HAVING COUNT(*) = 2)
