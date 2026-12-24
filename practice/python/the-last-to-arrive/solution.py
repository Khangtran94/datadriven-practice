def ordered_character_check(s: str):
  for i in range(len(s) - 1):
    if s[i] == 'B' and s[i+1] == 'A':
      return False
  return True
