def nested_access(config, path):
  result = config
  for p in path:
    if not isinstance(result, dict):
      return None
    result = result.get(p)
  return result
