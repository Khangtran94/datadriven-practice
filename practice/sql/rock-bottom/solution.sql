SELECT svc_name, MIN(uptime) AS min_uptime
FROM svc_health
GROUP BY 1
order by 2
LIMIT 10
