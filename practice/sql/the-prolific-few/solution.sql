SELECT creator_id, COUNT(*) AS piece_count
FROM content_items
WHERE creator_id IS NOT NULL
GROUP BY 1
HAVING COUNT(*) >= 4
