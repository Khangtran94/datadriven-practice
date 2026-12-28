(
content_items
  .groupBy('creator_id')
  .agg(F.count("*").alias('cnt'))
  .filter((F.col('cnt') >= 4) & (F.col('creator_id').isNotNull()))
  .select('creator_id')  
)
