def remove_dupes(items):
  total = []
  for i in items:
    if i not in total:
      total.append(i)
  return total
