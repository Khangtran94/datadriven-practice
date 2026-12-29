with old_check AS
(SELECT *
FROM feat_flags
WHERE created <= DATE '2026-05-01' - INTERVAL '730 days')

SELECT flag_name, 
      owner,
      CASE WHEN enabled = True THEN 'Yes'
      ELSE 'No' END AS still_enabled,
      EXTRACT(YEAR FROM AGE(DATE '2026-05-01', created)) AS years_since_creation
FROM old_check
ORDER BY 1,2
