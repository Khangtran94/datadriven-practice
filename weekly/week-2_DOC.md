## 1) Raw input

The stream is a 6-year encoding feed containing 1,000,000 JSON-line records. Each line represents one title rendition. The sample below contains 10 records. The encoding team documented these fields:

| Field | Type | Description |
|---|---|---|
| `title_id` | string | `T-#######` title identifier |
| `variant` | string | quality variant: `240p`, `360p`, `480p`, `720p`, `1080p`, or `2160p` |
| `codec` | string | documented codec name; may require normalization |
| `bitrate` | integer | kbps; may be null |
| `duration` | number | seconds; may be null |
| `packaged` | string | ISO 8601 UTC packaging timestamp |

Extra fields `packager`, `ingested_at`, and `_batch` are feed or collection bookkeeping.

In the sample table, `*not present*` distinguishes an absent JSON key from `NULL`, an explicitly present JSON null.

| title_id | variant | codec | bitrate | duration | packaged | packager | ingested_at | _batch |
|---|---|---|---:|---:|---|---|---|---:|
| T-0104553 | 240p | h264 | 399 | 10186.24 | 2025-04-09T23:11:50Z | *not present* | *not present* | *not present* |
| T-0104553 | 360p | h264 | 737 | 10186.24 | 2025-04-09T23:25:25Z | shaka-packager/2.6.1 | *not present* | *not present* |
| T-0104553 | 480p | h264 | "943" | "10186.240" | 2025-04-09T23:15:52Z | *not present* | *not present* | *not present* |
|  t-0104553  | 720P | H264 | 3469 | 10186.24 | 2025-04-09T23:34:26Z | *not present* | *not present* | *not present* |
| T-0104553 | 1080p | h264 | 4821 | 10186.24 | 1744243442 | *not present* | *not present* | *not present* |
| T-0112472 | 360p | h264 | NULL | 8090.625 | 2025-01-19T08:37:23Z | *not present* | *not present* | *not present* |
| T-0112472 | 480p | h264 | 1096 | 8090.625 | 2025-01-19T08:41:05Z | *not present* | 2026-03-04T11:00:21Z | *not present* |
| T-0112472 | 720p | " h264" | 3391 | "8090.625" | 2025-01-19T09:04:19Z | *not present* | *not present* | *not present* |
| T-0112472 | 1080p | h265 | 2826 | 8090.625 | 2025-01-19T08:58:53Z | *not present* | *not present* | *not present* |
| T-0112472 | 2160p | h265 | 12682 | 8090.625 | 1737279187 | *not present* | *not present* | 4471 |

## 2) Target table

The delivery target is a normalized table with exactly these columns:

| Column | Type | Requirements |
|---|---|---|
| `title_id` | text, KEY, not null | Uppercase, trimmed `T-#######`; exact string identity |
| `rendition` | text, KEY, not null | `240p`, `360p`, `480p`, `720p`, `1080p`, or `2160p` |
| `codec` | enum, nullable | `h264`, `h265`, `av1`, or `vp9`; unusable values become `NULL` |
| `bitrate_kbps` | int, nullable | Whole kbps number, not a string; unusable values become `NULL` |
| `duration_s` | numeric, nullable | Seconds as a string with exactly 3 decimals; unusable values become `NULL` |
| `packaged_at` | timestamp, nullable | ISO 8601 UTC, seconds precision; unusable values become `NULL` |

The sample contains 10 expected target rows.

| title_id | rendition | codec | bitrate_kbps | duration_s | packaged_at |
|---|---|---|---:|---|---|
| T-0104553 | 240p | h264 | 399 | 10186.240 | 2025-04-09T23:11:50Z |
| T-0104553 | 360p | h264 | 737 | 10186.240 | 2025-04-09T23:25:25Z |
| T-0104553 | 480p | h264 | 943 | 10186.240 | 2025-04-09T23:15:52Z |
| T-0104553 | 720p | h264 | 3469 | 10186.240 | 2025-04-09T23:34:26Z |
| T-0104553 | 1080p | h264 | 4821 | 10186.240 | 2025-04-10T00:04:02Z |
| T-0112472 | 360p | h264 | NULL | 8090.625 | 2025-01-19T08:37:23Z |
| T-0112472 | 480p | h264 | 1096 | 8090.625 | 2025-01-19T08:41:05Z |
| T-0112472 | 720p | h264 | 3391 | 8090.625 | 2025-01-19T09:04:19Z |
| T-0112472 | 1080p | h265 | 2826 | 8090.625 | 2025-01-19T08:58:53Z |
| T-0112472 | 2160p | h265 | 12682 | 8090.625 | 2025-01-19T09:33:07Z |

## 3) Notes

- 1 row per rendition of a title.
- Latest `packaged_at` wins for a rendition.
- A time with no zone is UTC.
- `packager`, `ingested_at`, and other feed extras are bookkeeping.
- Each output logs under its job; the job's close line comes last.
- Blank table cells denote absent JSON keys; `null` denotes a JSON null value.
- A number or object is wrong for `title_id` or `rendition`.
- `codec` accepts only `h264`, `h265`, `av1`, or `vp9`; all other usable values normalize to `null`.
- `h264` means AVC and `h265` means HEVC.
- `bitrate_kbps` must be a whole-number integer, not a string.
- `duration_s` must be a string with exactly three decimals.
- `packaged_at` must use ISO 8601 UTC with seconds precision.

## 4) Expected sample output

- Stream input: 10 sample JSON lines.
- Full stream: 1,000,000 lines.
- Target output: 10 sample rows.

The detailed expected rows are shown only in Section 2.

## 5) Execution schedule

| Event | Schedule |
|---|---|
| Drops | Mon 21 Sep 16:00 UTC |
| Freezes | Sun 27 Sep 16:00 UTC |
| Results post | Freeze day |
| Next drop | Mon 28 Sep 16:00 UTC |
