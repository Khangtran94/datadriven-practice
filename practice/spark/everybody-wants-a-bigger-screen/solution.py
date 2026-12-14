(
search_queries
  .filter(F.lower(F.col('search_term')).contains('mechanical keyboard'))
  .groupBy('user_id')
  .agg(F.count("*").alias('keyboard_searches'))
)
