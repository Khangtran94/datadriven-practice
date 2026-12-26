(
feat_flags
  .groupBy('flag_name','enabled')
  .agg(F.count("*").alias('flag_count'))
)
