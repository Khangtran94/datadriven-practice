with dedup AS
(SELECT user_id, 
      event_name,
      ROW_NUMBER() OVER(PARTITION BY user_id ORDER BY event_ts, event_uuid, delivery_id) AS rn
FROM app_event_deliveries
WHERE user_id IS NOT NULL)

SELECT user_id, event_name
FROM dedup 
WHERE rn = 1
