(
alert_events
  .withColumn('responder',F.coalesce('ack_by',F.lit('unassigned')))
  .groupBy('responder')
  .agg(F.count("*").alias('alert_count'))
)
