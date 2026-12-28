def odd_positions(items):
  total = []
  for i,v in enumerate(items):
    if i % 2 != 0:
      total.append(v)
  return total
