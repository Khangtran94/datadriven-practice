SELECT distinct department, 
      salary AS fifth_highest_salary
FROM employees
QUALIFY DENSE_RANK() OVER(PARTITION BY department ORDER BY fifth_highest_salary DESC) = 5
