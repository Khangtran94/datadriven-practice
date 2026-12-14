def fibonacci_iterative(n: int) -> list[int]:
  start = [0,1,1]
  if n <= len(start):
    return start[:n]
  while len(start) < n:
    start.append(start[-2] + start[-1])
  return start
