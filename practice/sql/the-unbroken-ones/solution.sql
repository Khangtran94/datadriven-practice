SELECT *
FROM content_views
WHERE view_id IS NOT NULL
  AND user_id IS NOT NULL
  AND device_id IS NOT NULL
  AND watch_seconds IS NOT NULL
