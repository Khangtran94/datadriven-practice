SELECT tbl_name, 
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY fail_pct) AS median_fail_pct
FROM dq_checks
GROUP BY 1
