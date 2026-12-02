with diff AS
(SELECT DISTINCT feat_name, LOWER(dtype) AS dtype
FROM ml_features
WHERE source = 'transactions'
EXCEPT
SELECT DISTINCT feat_name, LOWER(dtype) AS dtype
FROM ml_features
WHERE source IN ('page_views','ad_impressions'))

SELECT m.feat_name,
       LOWER(m.dtype) AS dtype,
       ROUND(AVG(avg_val),2) AS avg_val,
       ROUND(AVG(null_pct),2) AS null_pct
FROM ml_features AS m
INNER JOIN diff AS d
ON m.feat_name = d.feat_name
  AND LOWER(m.dtype) = d.dtype
  AND m.source = 'transactions'
GROUP BY 1,2
