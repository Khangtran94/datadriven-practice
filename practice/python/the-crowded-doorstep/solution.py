def top_destination(shipments):
  from collections import Counter
  new = []
  if not shipments:
    return None
  for v in shipments.values():
    if v:
      new.extend(v)
  if not new:
    return None
  check = Counter(new)
  result = sorted(check.items(), key = lambda x:(-x[1],x[0]))
  return result[0][0]
