with calculate AS
(SELECT svc_name, 
      AVG(uptime) AS avg_uptime
FROM svc_health
GROUP BY 1),

orders AS
(SELECT *, 
    NTILE(4) OVER(ORDER BY avg_uptime) AS tier,
    RANK() OVER(ORDER BY avg_uptime DESC) AS rnk
FROM calculate),

total AS
(SELECT svc_name,
      avg_uptime,
      tier,
      MAX(avg_uptime) OVER() AS best,
      MAX(avg_uptime) OVER(PARTITION BY tier) AS tier_best
FROM orders)

SELECT svc_name, 
      avg_uptime, 
      best - avg_uptime AS gap_to_best,
      ROUND(tier_best - avg_uptime, 3) AS gap_to_tier_best
FROM total
WHERE tier <= 2
ORDER BY 1
