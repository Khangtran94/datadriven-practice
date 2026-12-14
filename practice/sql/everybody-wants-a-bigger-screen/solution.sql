SELECT user_id, COUNT(*) AS keyboard_searches
FROM search_queries
WHERE search_term ILIKE '%mechanical keyboard%'
GROUP BY 1
