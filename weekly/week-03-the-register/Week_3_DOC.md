# Week 3 — The Register
*A utility's new billing system goes live on the 1st. Every half hour of every smart meter has to move over, and the meter feed is the only copy.*

You're a data engineer at an electric utility. Each half hour, every smart meter reports the energy it used and its register, the total it has counted since it was installed. A feed forwards each report as 1 JSON line, and billing needs 1 clean row per meter per half hour from it. Write the code that turns the feed into that table.

The meters came from 3 makers over 12 years, and each maker's system reports in its own way. Meters that lose signal keep their reads and send them when it returns. Every line crosses a message queue on its way to you. A collector that times out sends its whole batch again. Some collectors assemble lines by hand, and a few were cut short.
## 1) Raw input

The source is a JSON-lines smart-meter feed. Each record reports energy used and/or a cumulative register for a half-hour interval. Three meter makers have different formats; delayed readings, repeated collector batches, hand-assembled or truncated records, and change-event corrections can occur. Documented fields include `meter_id`, `interval_end`, `kwh`, `register`, and `quality`.

**Sample size:** 10 input lines out of 1,000,000. The full stream has 1,000,000 lines.The metering team documented these fields:

| Field | Type | Description |
|---|---|---|
| `meter_id` | string | `M-#######` meter identifier |
| `interval_end` | string | end of the 30-minute interval, ISO 8601 UTC |
| `kwh` | number | energy used in the interval |
| `register` | number | cumulative kWh register at interval end |
| `quality` | string | `A` actual or `E` estimated |

Sample input rows: 10 records (of 1,000,000 stream lines). The columns below are the union of fields present in the sample; *not present* means the JSON key is absent, while `NULL` is an explicit JSON null.

| meter_id | interval_end | kwh | register | quality | received_at | collector | _seq |
| --- | --- | --- | --- | --- | --- | --- | --- |
| M-0231257 | 2026-10-29T23:00:00Z | 1.872 | 41310.757 | A | *not present* | *not present* | *not present* |
| M-0144148 | 2026-10-29T23:00:00Z | 0.921 | 19614.204 | A | *not present* | *not present* | *not present* |
| M-0231257 | 2026-10-29T23:30:00Z | 1.51 | 41312.267 | A | 2026-10-29T23:34:12Z | *not present* | *not present* |
| M-0144148 | 2026-10-29T23:30:00Z | 1.996 | 19616.200 | A | *not present* | *not present* | *not present* |
| M-0231257 | 1793318400 | 2.294 | 41314.561 | A | *not present* | *not present* | *not present* |
|   m-0144148 | 2026-10-30T00:00:00Z | 0.989 | 19617.189 | a | *not present* | *not present* | *not present* |
| M-0231257 | 2026-10-30T00:30:00Z | 1.329 | 41315.89 | A | *not present* | C-0000 | *not present* |
| M-0144148 | 2026-10-30T00:30:00Z | 1.057 | 19618.246 | A | *not present* | *not present* | *not present* |
| M-0231257 | 1793322000 | 1.103 | 41316.993 | A | *not present* | *not present* | *not present* |
| M-0144148  | 2026-10-30T01:00:00Z | 1.961 | 19620.207 | A | *not present* | *not present* | 4471093 |

## 2) Target table

The billing target is a normalized table with exactly these columns:

| Column | Type | Requirements |
|---|---|---|
| `meter_id` | text, KEY, not null | Uppercase, trimmed `M-#######`; exact string identity |
| `interval_end` | text, KEY, not null | End of a 30-minute interval in UTC, formatted `2026-10-30T14:30:00Z` |
| `usage_kwh` | numeric, nullable | kWh as a string with exactly 3 decimals; unusable values become `NULL` |
| `register_kwh` | numeric, nullable | Register kWh as a string with exactly 3 decimals; unusable values become `NULL` |
| `quality` | enum, nullable | `actual` or `estimated`; unusable values become `NULL` |
Sample expected target rows: 10 rows.

| meter_id | interval_end | usage_kwh | register_kwh | quality |
| --- | --- | --- | --- | --- |
| M-0231257 | 2026-10-29T23:00:00Z | 1.872 | 41310.757 | actual |
| M-0144148 | 2026-10-29T23:00:00Z | 0.921 | 19614.204 | actual |
| M-0231257 | 2026-10-29T23:30:00Z | 1.510 | 41312.267 | actual |
| M-0144148 | 2026-10-29T23:30:00Z | 1.996 | 19616.200 | actual |
| M-0231257 | 2026-10-30T00:00:00Z | 2.294 | 41314.561 | actual |
| M-0144148 | 2026-10-30T00:00:00Z | 0.989 | 19617.189 | actual |
| M-0231257 | 2026-10-30T00:30:00Z | 1.329 | 41315.890 | actual |
| M-0144148 | 2026-10-30T00:30:00Z | 1.057 | 19618.246 | actual |
| M-0231257 | 2026-10-30T01:00:00Z | 1.103 | 41316.993 | actual |
| M-0144148 | 2026-10-30T01:00:00Z | 1.961 | 19620.207 | actual |

## 3) Notes from billing

- Produce 1 row per meter per 30-minute interval.
- Normalize `meter_id` to an uppercase, trimmed string.
- Convert interval-end Unix seconds or ISO 8601 UTC strings to `2026-10-30T14:30:00Z` form.
- Format `usage_kwh` and `register_kwh` as strings with exactly 3 decimal places.
- Normalize quality `A` to `actual` and `E` or its estimate meaning to `estimated`; everything else becomes `null`.
- Use `null` only for a source with no usable value.
- Ignore collector, received-at, sequence, and other head-end bookkeeping fields.
- An actual read beats an estimated read for the same interval.
- Corrections are copied from the meter database as change events.

## 4) Expected sample output

The sample includes **10 input rows** and **10 expected output rows**, shown in Sections 1 and 2.

## 5) Execution schedule

This is a streaming handler challenge, not a calendar-based DAG. `Handler.process(raw)` receives each of 1,000,000 lines in order; `Handler.finalize()` can emit remaining rows. Use Python 3.12 and only the documented standard-library imports. The stream has a 512 MB memory budget and a 10-minute runtime cap.
