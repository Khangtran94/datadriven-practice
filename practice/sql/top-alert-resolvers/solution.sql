SELECT ack_by, COUNT(resolved)
FROM alert_events
WHERE ack_by IS NOT NULL
GROUP BY 1
ORDER BY 2 desc,1
LIMIT 3
