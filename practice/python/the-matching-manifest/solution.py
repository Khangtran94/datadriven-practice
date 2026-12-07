def find_intersection(list1: list, list2: list) -> list:
  return sorted(list(set(list1).intersection(set(list2))))
