(
content_views
  .filter((F.col('view_id').isNotNull()) & (F.col('user_id').isNotNull()) & (F.col('device_id').isNotNull()) & (F.col('watch_seconds').isNotNull()))
)
