ci_builds
  .filter(F.lower(F.col('status')) == 'success')
  .groupBy('repo_name')
  .agg(F.count("*").alias('success_count'))
  .orderBy('success_count',ascending=False)
