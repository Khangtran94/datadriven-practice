(
cloud_costs
  .filter((F.col('amount')>=200) & (F.lower(F.col('provider')) == 'aws'))
  .groupBy('region')
  .agg(F.countDistinct(F.col('svc_name')).alias('service_count'))
  .orderBy(F.col('service_count'),ascending=False)
)
