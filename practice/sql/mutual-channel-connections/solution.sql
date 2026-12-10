SELECT distinct sender_id
FROM chat_msgs
WHERE channel = '#engineering'
INTERSECT
SELECT distinct sender_id
FROM chat_msgs
WHERE channel = '#data-team'
