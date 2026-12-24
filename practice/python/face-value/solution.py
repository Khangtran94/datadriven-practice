def cast_to_int(values: list) -> list:
  total = []
  for v in values:
    try:
      total.append(int(v))
    except (ValueError, TypeError):
      total.append(None)
  return total
