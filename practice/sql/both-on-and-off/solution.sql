SELECT flag_name, enabled, COUNT(*) AS flag_count
FROM feat_flags
GROUP BY 1,2
