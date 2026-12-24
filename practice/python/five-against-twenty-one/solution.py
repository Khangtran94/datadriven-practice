def count_vowels_consonants(s: str) -> dict:
  s = s.replace(' ','').lower()
  vo = 'aeoiu'
  vowels = 0
  consonants = 0
  for i in s:
    if i in vo:
      vowels += 1
    elif i.isalpha():
      consonants += 1
  return {'vowels':vowels, 'consonants':consonants}
