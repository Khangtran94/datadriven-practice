/* Grok Postgres port of gold_submit.sql (original SQLite dialect).
   Mappings applied:
   - GLOB 'pat' / NOT GLOB          → ~ / !~  (POSIX regex)
   - STRFTIME('%s', ts)             → EXTRACT(EPOCH FROM ts::timestamptz)::bigint
   - STRFTIME('%Y-...Z', ep, 'unixepoch') → to_char(to_timestamp(ep), 'YYYY-MM-DD"T"HH24:MI:SS"Z"')
   - CAST(x AS REAL)                → x::float8
   - INSTR(hay, needle)             → STRPOS(hay, needle)
   - LENGTH / SUBSTR / TRIM         → kept (compatible)
   Logic of sensors, history merges, rate-gated 16-bit wrap, cavity SCD and multi-unit scrap is preserved.
*/
