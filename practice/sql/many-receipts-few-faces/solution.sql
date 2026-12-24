SELECT SUM(total_amount) AS total_revenue,
    COUNT(DISTINCT user_id) AS unique_customers
FROM transactions
