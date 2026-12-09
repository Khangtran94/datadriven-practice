def prefix_sum(nums):
  total = []
  for i in range(len(nums)):
    total.append(sum(nums[:i+1]))
  return total
