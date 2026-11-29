SELECT DISTINCT user_id, 
      FIRST_VALUE(event_name) OVER(PARTITION BY user_id ORDER BY event_ts, event_uuid, delivery_id) AS event_name
FROM app_event_deliveries
WHERE user_id IS NOT NULL
