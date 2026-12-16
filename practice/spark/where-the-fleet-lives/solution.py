(
infra_nodes
  .filter(F.col('region').isin(['us-east-1','us-west-2','eu-west-1','eu-central-1','ap-southeast-1','ap-northest-1']))
  .groupBy('region')
  .agg(F.count("*").alias('node_count'))
  .orderBy('node_count',ascending=False)
)
