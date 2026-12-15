(
employees
  .join(users,'user_id')
  .select('employee_id','emp_name','department','email','account_status')
)
