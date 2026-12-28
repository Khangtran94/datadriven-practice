SELECT creator_id
FROM content_items
where creator_id is not null
GROUP BY 1
HAVING COUNT(*) >= 4
