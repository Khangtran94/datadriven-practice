(
content_items
  .filter(F.col('creator_id').isNotNull())
  .groupBy('creator_id')
  .agg(F.count("*").alias('piece_count'))
  .filter(F.col('piece_count')>=4)
)
