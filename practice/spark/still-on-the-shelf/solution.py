(
products
  .filter((F.col('category') == 'Electronics') & (F.col('in_stock') == True))
  .select('product_id')
)
