# SQL condition catalog

Every row: the mess, the SQL fix, and where the fix lives. "Template" = already in `assets/dag_template.sql`; "Snippet" = in `sql_snippets.md`.
The Python weeks taught the same data messes; the SQL-specific ones are in the last two sections.

## Values (same mess as the Python weeks)

| Mess | SQL fix | Where |
|---|---|---|
| Nulls spelled as strings (`'NULL'`, `'n/a'`, `'-'`, empty) | one `CASE WHEN lower(trim(x)) IN (...) THEN NULL` list, applied to every text column first | Template |
| Padding and casing | `trim`, `upper` / `lower` as the contract says, in the clean layer | Template |
| Numbers as strings: symbols, thousands separators, units, `.0` tail | `replace` chain, then shape check with `GLOB`, then `CAST` | Template |
| Decimal comma (EU) | decide by position of the last separator; see snippet | Snippet |
| Keys with prefix, padding, case, `.0` tail, dashes | normalize in one parse expression, valid only after a shape check | Template |
| Epoch seconds / millis (int or text) | `GLOB` on digit count, then `strftime(..., 'unixepoch')` | Template |
| ISO with `Z` / offsets, `T` or space, fractions | `strftime('%Y-%m-%dT%H:%M:%SZ', x)` after a `GLOB` on the date prefix | Template |
| 12-hour clock text, other textual formats | `substr` + `printf`; one `WHEN` per format | Template |
| Time without zone | UTC unless the README names a rule | Template |
| Hour 24, month names, locale digits | add a `WHEN` for each format the README hints at | Snippet |
| Enums with case / padding variants, values outside the contract | lower + trim, `IN (...)` else NULL | Template |
| Sentinels (0, -1, 9999) | treat as NULL when the README says "not a value" | Snippet |
| JSON columns, possibly truncated | `CASE WHEN json_valid(x) THEN json_extract(...) END` | Template |
| Delimited text packed in a column | `instr` + `substr` splitting, guard empty parts | Snippet |

## Entities and history (SQL specific)

| Mess | SQL fix | Where |
|---|---|---|
| Source keeps only N nights | `*_history` task, merge on `[key, _loaded_at]` | Template, `history_table_config` |
| Overlapping windows resend the same entity | history keeps every copy; final picks one per column | Template |
| A later copy is missing fields | newest NON-NULL per column (`ROW_NUMBER` ordered by `col IS NULL, _loaded_at DESC`) | Template |
| Corrections sent again with a fix | newest copy by load stamp or by the README's version column | Snippet |
| Deletes / tombstones / status flags | filter after picking the newest state, not before | Snippet |
| Same entity under several spellings of its key | canonical key in history; one function for every join | Template |
| Test, internal or outside-contract records | filter in the last step, after canonicalizing the flag | Template |
| Parts of one record arriving separately | aggregate parts by canonical key (`MAX(CASE ...)`, `SUM`) as the README states | Snippet |

## Joins and time logic (SQL specific)

| Mess | SQL fix | Where |
|---|---|---|
| Reference data with effective dates (rates, prices, assignments) | as-of join: end-date with `LEAD`, join on `>= from AND < to` | Template |
| Join fan-out (right side not unique) | dedupe the right side first; assert one row per grain at the end | Template |
| Orphans (child without parent, parent without child) | `LEFT JOIN` + keep or drop per README | Snippet |
| Gaps and islands, sessions, dwell times | `LAG`/`LEAD` on event time, running sum of "new group" flags | Snippet |
| Intervals stamped at start vs end | convert once in parse layer, document the convention | Snippet |
| Local time, DST fall-back hour | explicit offset table or README rule; keep the zone label | Snippet |
| Ratios, averages | cast to REAL; `NULLIF` on the denominator | Snippet |
| Late data (event time older than load time) | order by event time for logic, by load stamp only for picking copies | Template |
