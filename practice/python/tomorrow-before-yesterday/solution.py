def the_rotated_array(nums: list[int], target: int):
  if target in nums:
    return nums.index(target)
  else:
    return -1
