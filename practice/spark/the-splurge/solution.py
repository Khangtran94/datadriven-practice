(
products
  .join(transactions,'product_id')
  .groupBy('category')
  .agg(F.round(F.avg('total_amount'),3).alias('avg_amount'))
  .orderBy('avg_amount',ascending=False)
  .limit(3)
)
