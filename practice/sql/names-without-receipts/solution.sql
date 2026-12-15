SELECT user_id,username, signup_date
FROM users
WHERE NOT EXISTS (SELECT 1 FROM transactions WHERE users.user_id = transactions.user_id)
