# Condition catalog (what the hidden data holds, how to fix it)
 
Each row: the mess, what to do, and the week where it appeared or cost points. Use it as a checklist against a new DOC.
"Template" = already handled by `assets/handler_template.py`.
 
## Line and structure
 
| Mess | Fix | Seen | Template |
|---|---|---|---|
| Key order changes | read by key name, never by position | 1, 2, 3 | yes |
| Key names in another case (camelCase, UPPER, kebab) | normalize key to lower alphanumerics, then alias lookup | 2, Tap | yes |
| Localized key names | add the translations to ALIASES (week 1 lost almost all of them) | 1 | config |
| Nesting and flattening, fields at different depth | flatten level by level, shallow key wins, parent name as prefix (`device.id` -> `deviceid`) | 1, 2, 3 | yes |
| CDC envelope (`op`, `before`, `after`) | use `after`, skip `before` | 3 | yes |
| JSON as a quoted string / serialized twice / inside a queue envelope | decode until it is a dict; decode string values that start with `{` | 3, Tap | yes |
| Log prefix, BOM, stray trailing character, unescaped tab | slice first `{` to last `}`, `strict=False`, strip `\ufeff` | 2, 3, Tap | yes |
| Broken quoting from hand-built lines | regex key/value fallback | 1, 3 | yes |
| Truncated line | cut back to the last comma, close braces; mark `partial`, wait for a complete copy | 1, 2, 3, 10 | yes |
| Record split over two lines | carry the first half, join with the next non-`{` line | 10, 11 | yes |
| Python repr (single quotes, `None`, `False`) | the regex fallback reads it | Tap | yes |
| Query string / pixel line (`a=1&b=2`) | regex fallback; fields may be missing | Tap | yes |
| Export bookkeeping fields (`_batch`, `collector`, `ip_country`) | not in ALIASES = ignored | all | yes |
 
## Values
 
| Mess | Fix | Seen | Template |
|---|---|---|---|
| Nulls spelled as strings, NaN, sentinels (0, -1, "n/a", "-") | `NULLS` set; decide per field whether 0/-1 is a value or a sentinel | all | yes |
| Padding, casing, zero-width characters | strip, NFKC, lower or upper as the contract says | all | yes |
| Numbers as strings, `.0` or `.000` tails, `1e3`, `2.95e7` | `_text` / `parse_number` | 1, 2, 3, Tap | yes |
| Thousands separators, decimal comma, currency symbols, units | `parse_number`; units and scale (Wh vs kWh, bps vs kbps) are week specific | 1, 2, 3 | partial |
| Localized digits (Arabic-Indic, full-width) | `_text` converts to ASCII | Tap | yes |
| Letter O typed for zero in numbers | `_epoch` repairs numeric strings | 10 | yes |
| Trailing zero in versions (`3.4.10` vs `3.4.1`) | never trim numeric components as text; parse each part as int | Tap | yes |
| Enum values with casing/separator/camel variants | `norm_enum`; anything else is null | 1, 2, Tap | yes |
| Alias tables (plan names, codec tags, cause codes) | only when the DOC says the alias maps to a value | 1, 2, 11 | config |
| Ids with prefix/padding/dashes/braces | `norm_id` with a pattern; strict regex for the final format | 1, 3, Tap | yes |
| Placeholder ids that cannot identify anything (all zeros, emulator ids, too short) | treat as null | Tap | week |
 
## Time
 
| Mess | Fix | Seen | Template |
|---|---|---|---|
| Epoch seconds, millis, micros, nanos, as int or string | decide by magnitude | 1, 2, 3, Tap | yes |
| ISO with `Z`, offsets (`+07:00`, `+0700`), fractions, space separator | `datetime.fromisoformat` (3.12) | all | yes |
| No zone | UTC unless the DOC names a rule | 10, Tap | yes |
| Local time with CDT/CST labels, fall-back hour | week specific: use `zoneinfo`, label decides | 3 | week |
| Hour 24 (`T24:00:00`) | parse as 00:00 plus one day | 10 | yes |
| RFC 2822, other textual formats | small `strptime` list | Tap | yes |
| Non-Gregorian year (Buddhist 2569) | year > 2200: subtract 543 | Tap | yes |
| "Zero for a time that never was" | 0 is a sentinel: null | 11 | week |
| Device clock wrong | use differences between stamps from the same clock, never the absolute value | Tap | week |
| Interval stamped at the start instead of the end | convention per source; DOC says which | 3 | week |
 
## Semantics
 
| Mess | Fix | Seen |
|---|---|---|
| Duplicates / retries | emit once; first copy unless the DOC says newest wins | all |
| Retry that carries a field the first copy lacked | merge the missing field | Tap |
| Re-delivery of an older run / sent again with a fix | newest version wins; decide by a version or time field, not by arrival | 2, 10 |
| Late arrivals, out-of-order lines | order by event time, never by line order; keep per-key state | 3, Tap |
| Estimates replaced by real reads | rank quality, higher wins | 3 |
| Running totals instead of deltas | difference from previous in time order | 3 |
| Parts of one record closed later (call closed in parts) | merge parts, last or combined as the DOC says | 11 |
| Events without a user belong to the next sign-in on the device | keep compact tuples per device, resolve when the sign-in is seen | Tap |
| Test builds / internal / outside-contract records | no row | 1, 3, Tap |
 
## Prior: how much of a stream each mess usually takes
 
Numbers come from the platform READMEs of graded weeks 1, 2 and 3 (published after grading, so use them as a prior for new weeks, not as facts about the new week). Cover the top of this list first.
 
| Mess | Share of the stream seen |
|---|---|
| Key order changes | 30% in all three weeks |
| Nulls spelled as strings | 15% to 30% |
| Export / head-end bookkeeping fields | 10% |
| Padding and casing | 6% to 12% |
| Nesting and flattening | 4% to 10% |
| Epoch seconds or millis | 4% to 8% |
| Mixed date formats | 4% to 8% |
| Numbers as strings | 5% |
| Broken JSON structure | 2% to 6% |
| Duplicate records | 2% to 4% |
| Truncated lines | 0.5% to 0.8% |
| Week-specific semantics (running totals 20%, estimates replaced by real reads 10%, local time 8%) | up to 20% each; always read the Notes for these |
 
