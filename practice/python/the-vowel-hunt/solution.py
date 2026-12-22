def the_vowel_hunt(s: str):
  check = 'aoeiu'
  total = [i for i in s.lower() if i in check]
  return len(total)
