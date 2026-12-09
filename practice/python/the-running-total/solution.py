def prefix_sum(nums):
  total = []
  new = 0
  for i in nums:
    new += i
    total.append(new)
  return total
