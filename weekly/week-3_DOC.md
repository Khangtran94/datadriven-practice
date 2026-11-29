## 1) Raw input

The stream contains 1,000,000 JSON-line meter reports. It represents 30-minute energy intervals across multiple meter makers. The sample below contains 10 records. The metering team documented these fields:

| Field | Type | Description |
|---|---|---|
| `meter_id` | string | `M-#######` meter identifier |
| `interval_end` | string | end of the 30-minute interval, ISO 8601 UTC |
| `kwh` | number | energy used in the interval |
| `register` | number | cumulative kWh register at interval end |
| `quality` | string | `A` actual or `E` estimated |

Extra fields `received_at`, `collector`, and `_seq` are head-end or collection bookkeeping.

In the sample table, `*not present*` distinguishes an absent JSON key from `NULL`, an explicitly present JSON null.

| meter_id | interval_end | kwh | register | quality | received_at | collector | _seq |
|---|---|---|---|---|---|---|---|
| `M-0231257` | `2026-10-29T23:00:00Z` | `1.872` | `41310.757` | `A` | *not present* | *not present* | *not present* |
| `M-0144148` | `2026-10-29T23:00:00Z` | `0.921` | `19614.204` | `A` | *not present* | *not present* | *not present* |
| `M-0231257` | `2026-10-29T23:30:00Z` | `1.51` | `41312.267` | `A` | `2026-10-29T23:34:12Z` | *not present* | *not present* |
| `M-0144148` | `2026-10-29T23:30:00Z` | `1.996` | `19616.200` | `A` | *not present* | *not present* | *not present* |
| `M-0231257` | `1793318400` | `2.294` | `41314.561` | `A` | *not present* | *not present* | *not present* |
| `  m-0144148` | `2026-10-30T00:00:00Z` | `0.989` | `19617.189` | `a` | *not present* | *not present* | *not present* |
| `M-0231257` | `2026-10-30T00:30:00Z` | `1.329` | `41315.89` | `A` | *not present* | `C-0000` | *not present* |
| `M-0144148` | `2026-10-30T00:30:00Z` | `1.057` | `19618.246` | `A` | *not present* | *not present* | *not present* |
| `M-0231257` | `1793322000` | `1.103` | `41316.993` | `A` | *not present* | *not present* | *not present* |
| `M-0144148 ` | `2026-10-30T01:00:00Z` | `1.961` | `19620.207` | `A` | *not present* | *not present* | `4471093` |

Absent keys are shown as `*not present*`; no sample field has a JSON `null` value.

## 2) Target table

The billing target is a normalized table with exactly these columns:

| Column | Type | Requirements |
|---|---|---|
| `meter_id` | text, KEY, not null | Uppercase, trimmed `M-#######`; exact string identity |
| `interval_end` | text, KEY, not null | End of a 30-minute interval in UTC, formatted `2026-10-30T14:30:00Z` |
| `usage_kwh` | numeric, nullable | kWh as a string with exactly 3 decimals; unusable values become `NULL` |
| `register_kwh` | numeric, nullable | Register kWh as a string with exactly 3 decimals; unusable values become `NULL` |
| `quality` | enum, nullable | `actual` or `estimated`; unusable values become `NULL` |

The sample contains 10 expected target rows.

| meter_id | interval_end | usage_kwh | register_kwh | quality |
|---|---|---|---|---|
| `M-0231257` | `2026-10-29T23:00:00Z` | `1.872` | `41310.757` | `actual` |
| `M-0144148` | `2026-10-29T23:00:00Z` | `0.921` | `19614.204` | `actual` |
| `M-0231257` | `2026-10-29T23:30:00Z` | `1.510` | `41312.267` | `actual` |
| `M-0144148` | `2026-10-29T23:30:00Z` | `1.996` | `19616.200` | `actual` |
| `M-0231257` | `2026-10-30T00:00:00Z` | `2.294` | `41314.561` | `actual` |
| `M-0144148` | `2026-10-30T00:00:00Z` | `0.989` | `19617.189` | `actual` |
| `M-0231257` | `2026-10-30T00:30:00Z` | `1.329` | `41315.890` | `actual` |
| `M-0144148` | `2026-10-30T00:30:00Z` | `1.057` | `19618.246` | `actual` |
| `M-0231257` | `2026-10-30T01:00:00Z` | `1.103` | `41316.993` | `actual` |
| `M-0144148` | `2026-10-30T01:00:00Z` | `1.961` | `19620.207` | `actual` |

## 3) Notes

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

The table in **2) Target table** is the complete expected sample output. It contains 10 rows in stream order.

## 5) Execution schedule

- Implement `class Handler` with `process(raw: str) -> list[dict]` and `finalize() -> list[dict]`.
- Process each of the 1,000,000 stream lines in order, then call `finalize()` once.
- Python 3.12 standard library only; the permitted import set is `collections`, `csv`, `dataclasses`, `datetime`, `decimal`, `enum`, `functools`, `hashlib`, `html`, `itertools`, `json`, `math`, `re`, `string`, `time`, `typing`, `unicodedata`, and `zoneinfo`.
- Full-stream memory limit: 512 MB; runtime cap: 10 minutes.
- Week 3 drops Monday 28 Sep at 16:00 UTC.
- Submissions freeze Sunday 04 Oct at 16:00 UTC.
- Full-stream results post at the freeze; the next drop is Monday 05 Oct at 16:00 UTC.
