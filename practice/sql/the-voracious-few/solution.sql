SELECT user_id, SUM(quantity) AS books_bought
FROM transactions
WHERE extract(year from transaction_date) = '2026'
    AND product_id IN (SELECT product_id FROM products WHERE category = 'Books')
GROUP BY 1
ORDER BY 2 desc, 1
LIMIT 2
