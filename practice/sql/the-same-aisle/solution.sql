SELECT user_id, COUNT(transaction_id) AS purchase_count
FROM transactions
INNER JOIN products
USING (product_id)
WHERE category = 'Electronics'
GROUP BY 1 
ORDER BY 2 desc
