(
employees
  .filter(F.col('salary')>100000)
  .select('employee_id','emp_name','department','salary')
)
