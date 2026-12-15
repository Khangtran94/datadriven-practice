def dedup(items: list) -> list:
  total = []
  for i in items:
    if i not in total:
      total.append(i)
  return total
