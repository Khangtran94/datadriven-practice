def largest_arrangement(card):
  new = sorted(card, reverse=True)
  s = ''.join(new)
  if len(s) > 0:
    return int(s)
  else:
    return 0
