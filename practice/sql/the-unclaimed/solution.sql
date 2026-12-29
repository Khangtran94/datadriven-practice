with id_range AS
(SELECT MIN(user_id) AS min_id,
        MAX(user_id) AS max_id
FROM employees),

check_user AS
(SELECT generate_series(min_id,max_id) AS user_id
FROM id_range)

SELECT user_id AS missing_user_id
FROM check_user AS c
WHERE NOT EXISTS (SELECT user_id FROM employees AS e WHERE e.user_id = c.user_id)
