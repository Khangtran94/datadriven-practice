SELECT mdl_name,
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY accuracy) AS median_accuracy
FROM ml_models
WHERE accuracy IS NOT NULL
GROUP BY 1
ORDER BY 1
