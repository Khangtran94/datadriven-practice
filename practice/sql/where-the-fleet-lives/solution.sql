SELECT region, COUNT(*) AS node_count
FROM infra_nodes
WHERE region IN ('us-east-1','us-west-2','eu-west-1','eu-central-1','ap-southeast-1','ap-northest-1')
GROUP BY 1 order by 2 desc
