SELECT feat_name,
       LOWER(dtype) AS dtype,
       ROUND(AVG(avg_val),2) AS avg_val,
       ROUND(AVG(null_pct),2) AS null_pct
FROM ml_features AS m
WHERE source = 'transactions'
  AND NOT EXISTS (
SELECT 1
FROM ml_features AS x
WHERE m.feat_name = x.feat_name
    AND LOWER(m.dtype) = LOWER(x.dtype)
    AND x.source IN ('page_views','ad_impressions'))
GROUP BY 1,2
