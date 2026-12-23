def invert_dict(d: dict) -> dict:
  new = {}
  for k, v in d.items():
    if v not in new:
      new[v] = [str(k)]
    else:
      new[v].append(k)
  return {v:sorted(k) for v,k in new.items()}
