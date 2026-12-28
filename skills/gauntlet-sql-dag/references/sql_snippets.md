# SQL snippets (SQLite-style; check the week's function list)

## Null markers
```sql
CASE WHEN lower(trim(x)) IN ('', 'null', 'none', 'nil', 'n/a', 'na', 'nan', '-', '--', 'undefined') THEN NULL ELSE trim(x) END
```

## Shape checks before CAST
```sql
-- integer text
CASE WHEN s <> '' AND s NOT GLOB '*[^0-9]*' THEN CAST(s AS INTEGER) END
-- decimal text (one dot at most, optional sign handled before)
CASE WHEN s <> '' AND s NOT GLOB '*[^0-9.]*' AND s NOT GLOB '*.*.*' AND s <> '.' THEN CAST(s AS REAL) END
```

## Decimal comma versus thousands comma
```sql
-- "1.234,50" -> 1234.50 ; "1,234.50" -> 1234.50 ; "12,5" -> 12.5
CASE
  WHEN s GLOB '*.*,*' AND instr(s,'.') < instr(s,',') THEN replace(replace(s,'.',''),',','.')   -- EU: dot first
  WHEN s GLOB '*,*.*' THEN replace(s,',','')                                                   -- US: comma first
  WHEN s GLOB '*,[0-9][0-9][0-9]' AND s NOT GLOB '*,*,*[^0-9]*' THEN replace(s,',','')         -- 1,234 thousands
  ELSE replace(s,',','.')                                                                       -- 12,5 decimal comma
END
```
Ambiguous cases ("1,234") need the README rule.

## Keys
```sql
-- strip prefix, padding and a ".0" tail, then pad again
'ABC-' || printf('%07d', CAST(k AS INTEGER))     -- only after:  k <> '' AND k NOT GLOB '*[^0-9]*'
```

## Times (one UTC ISO output)
```sql
CASE
  WHEN t GLOB '[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'      -- 10 digits = epoch seconds (GLOB has no {n})
    THEN strftime('%Y-%m-%dT%H:%M:%SZ', CAST(t AS INTEGER), 'unixepoch')
  WHEN t GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]*' THEN strftime('%Y-%m-%dT%H:%M:%SZ', replace(t,' UTC','Z'))
END
-- hour 24: replace 'T24:' with 'T00:' and add one day
strftime('%Y-%m-%dT%H:%M:%SZ', replace(t,'T24:','T00:'), '+1 day')   -- only inside a WHEN t GLOB '*T24:*'
```

## JSON that may be cut
```sql
CASE WHEN json_valid(col) THEN json_extract(col, '$.field') END
```

## Newest non-null per column
```sql
ROW_NUMBER() OVER (PARTITION BY k ORDER BY col IS NULL, _loaded_at DESC) AS rn_col      -- one per column
MAX(CASE WHEN rn_col = 1 THEN col END) AS col                                           -- fold with GROUP BY k
```

## Newest copy per key (dedupe)
```sql
SELECT * FROM (SELECT *, ROW_NUMBER() OVER (PARTITION BY k ORDER BY _loaded_at DESC) rn FROM t) WHERE rn = 1
```

## As-of join
```sql
spans AS (SELECT k, valid_from, v, LEAD(valid_from) OVER (PARTITION BY k ORDER BY valid_from) AS valid_to FROM versions)
... LEFT JOIN spans s ON s.k = e.k AND e.ts >= s.valid_from AND (s.valid_to IS NULL OR e.ts < s.valid_to)
```

## Sessions / islands from event times
```sql
SELECT *, SUM(new_grp) OVER (PARTITION BY who ORDER BY ts) AS grp FROM (
  SELECT *, CASE WHEN prev_ts IS NULL OR (julianday(ts) - julianday(prev_ts)) * 86400 > 1800 THEN 1 ELSE 0 END AS new_grp
  FROM (SELECT *, LAG(ts) OVER (PARTITION BY who ORDER BY ts) AS prev_ts FROM events))
```

## Safe ratio
```sql
CAST(a AS REAL) / NULLIF(b, 0)
```

## Sentinels
```sql
CASE WHEN x IN (0, -1, 9999) THEN NULL ELSE x END   -- only when the README says they mean "no value"
```
