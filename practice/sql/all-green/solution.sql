SELECT repo_name, COUNT(*) AS success_count
FROM ci_builds
WHERE lower(status) = 'success'
GROUP BY 1
order by 2 desc
