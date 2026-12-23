SELECT sender_id
FROM chat_msgs
WHERE channel IN ('#engineering','#data-team')
GROUP BY 1
HAVING COUNT(DISTINCT channel) = 2
