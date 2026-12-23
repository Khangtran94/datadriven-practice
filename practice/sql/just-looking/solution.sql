with pur AS
(SELECT user_id 
FROM transactions AS t
WHERE EXISTS (SELECT 1 
  FROM products AS p
  WHERE category = 'Electronics'
  AND p.product_id = t.product_id)),
  
total AS  
(SELECT user_id, COUNT(*) AS views
FROM page_views
WHERE user_id IN (SELECT user_id FROM pur)
GROUP BY 1)

SELECT AVG(views) AS avg_page_views
FROM total
