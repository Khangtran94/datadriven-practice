(
users
  .join(transactions,'user_id',how = 'left_anti')
  .select('user_id','username','signup_date')
)
