SELECT category, 
    ROUND(AVG(total_amount),3) AS avg_amount
FROM products
INNER JOIN transactions 
USING (product_id)
GROUP BY 1 
ORDER BY 2 desc
LIMIT 3
