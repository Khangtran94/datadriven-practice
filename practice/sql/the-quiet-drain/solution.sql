SELECT region, 
    COUNT(DISTINCT svc_name) AS service_count
FROM cloud_costs
WHERE lower(provider) = 'aws' AND amount >= 200
GROUP BY 1
ORDER BY 2 desc
