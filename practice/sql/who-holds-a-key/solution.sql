SELECT employee_id, 
      emp_name, department, email, account_status
FROM employees
INNER JOIN users
USING (user_id)
