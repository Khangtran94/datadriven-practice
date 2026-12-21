SELECT COUNT(user_id)
FROM users 
WHERE account_status = 'active' 
  AND user_id IN (SELECT distinct user_id FROM user_segment_memberships WHERE valid_to IS NULL)
