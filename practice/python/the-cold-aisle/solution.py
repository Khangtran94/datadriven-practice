def nth_highest_level(readings, n):
  new = sorted(list(set(readings)), reverse = True)
  if n > len(new):
    return None
  else:
    return new[n-1]
