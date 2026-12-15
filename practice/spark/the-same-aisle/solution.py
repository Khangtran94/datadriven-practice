(
products
  .filter(F.col('category') == 'Electronics')
  .join(transactions,'product_id')
  .groupBy('user_id')
  .agg(F.count("*").alias('purchase_count'))
  .orderBy('purchase_count',ascending=False)
)
