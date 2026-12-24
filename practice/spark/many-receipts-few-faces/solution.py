(
transactions  
  .agg(F.sum('total_amount').alias('total_revenue'),
    countDistinct(F.col('user_id').alias('unique_customers')).alias('unique_customers'))
)
