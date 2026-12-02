SELECT tbl_name, 
    ROUND(median(fail_pct)) AS median_fail_pct
FROM dq_checks
GROUP BY 1
