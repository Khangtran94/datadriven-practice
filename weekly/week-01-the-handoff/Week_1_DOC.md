# Week 1 — The Handoff
*A CRM is being retired. Its nightly export is the only way the customer list gets out.*

You're a data engineer migrating away from a CRM your company has used since 2019, through 3 rewrites and a change of owner. Its nightly export is the only feed left: 1 JSON object per customer, written by whoever last touched the exporter. The finance team needs 1 clean row per customer to close the fiscal year. Your CRM team all left the company, but before they did, they set up 1 final data stream that you *must* capture accurately. Write the code to turn a messy stream of questionable data into a clean table of actionable financial raw data.

Treat the stream as what it is: 6 years of a product sold into several countries, rewritten 3 times, and maintained at the end by nobody in particular. Fields changed shape and were never migrated back. Free-text boxes stood in for picklists. Regional teams ran their own instance. Integrations wrote on customers' behalf, sometimes twice. And the exporter was patched under pressure, so not every line reads to the end.
## 1) Raw input

The source is a JSON-lines customer export from a legacy CRM, with one object per customer. It covers a six-year product history and has inconsistent field formats, free-text values, region-specific instances, duplicate integrations, and occasionally truncated lines. Documented fields include `customer_id`, `email`, `signup_ts`, `plan`, `seats`, and `mrr`.

**Sample size:** 10 input lines out of 1,000,000. The full stream has 1,000,000 lines.

| Field | Type | Description |
|---|---|---|
| `customer_id` | string | `C-#######` customer identifier |
| `email` | string | customer email; may be null |
| `signup_ts` | string | ISO 8601 UTC signup timestamp |
| `plan` | string | `free`, `pro`, `team`, or `enterprise` |
| `seats` | integer | may be null |
| `mrr` | number | USD per month; may be null |

Sample input rows: 10 records (of 1,000,000 stream lines). The columns below are the union of fields present in the sample; *not present* means the JSON key is absent, while `NULL` is an explicit JSON null.

| customer_id | email | signup_ts | plan | seats | mrr | ingested_at | source |
| --- | --- | --- | --- | --- | --- | --- | --- |
| C-0104553 | maria.lopez@acme.io | 2022-05-12T00:00:00Z | pro | 12 | 1204.5 | *not present* | *not present* |
| C-0112472 | NULL | 2019-11-02T09:14:00Z | free | 1 | 0.0 | *not present* | *not present* |
| C-0120391 | dev@northwind.co | 2024-01-30T18:02:11Z | team | 18 | 890 | 2026-03-04T11:00:21Z | *not present* |
|  c-0128310  | SAM@KITE.DEV | 1652312400 | Pro | 4 | 312.00 | *not present* | *not present* |
| C-0136229 | priya.shah@globex.com | 2021-06-03T14:22:00Z | team | 25 | 1225.0 | *not present* | *not present* |
| C-0144148 | omar_haddad@initech.net | 2025-02-14T08:00:00Z | enterprise | 120 | 11880.0 | *not present* | *not present* |
| C-0152067 | ivy.chen@gmail.com | 2020-09-09T21:45:13Z | free | NULL | NULL | *not present* | *not present* |
| C-0159986 | Felix.Berg@umbrella.org | 2023-12-01T00:00:00Z | PRO | 7 | 203.00 | *not present* | crm-v3 |
| C-0167905 | NULL | 1700000000 | team | 40 | 1960 | *not present* | *not present* |
| C-0175824 | zoe.park@hooli.xyz | 2018-03-27T16:10:41Z | free | 1 | 0.0 | *not present* | *not present* |

## 2) Target table

Produce one normalized row per customer with exactly:

| Column | Type | Requirements |
|---|---|---|
| `customer_id` | text, KEY, not null | Uppercase, trimmed `C-#######`; exact string identity |
| `email` | text, nullable | Lowercase, trimmed address only; unusable values become `NULL` |
| `signup_at` | timestamp, nullable | ISO 8601 UTC, seconds precision; unusable values become `NULL` |
| `plan` | enum, nullable | `free`, `pro`, `team`, or `enterprise`; anything else becomes `NULL` |
| `seats` | int, nullable | Whole number, not a string; unusable values become `NULL` |
| `mrr_usd` | numeric, nullable | USD per month as a string with exactly 2 decimals; unusable values become `NULL` |

Sample expected target rows: 10 rows.

| customer_id | email | signup_at | plan | seats | mrr_usd |
| --- | --- | --- | --- | --- | --- |
| C-0104553 | maria.lopez@acme.io | 2022-05-12T00:00:00Z | pro | 12 | 1204.50 |
| C-0112472 | NULL | 2019-11-02T09:14:00Z | free | 1 | 0.00 |
| C-0120391 | dev@northwind.co | 2024-01-30T18:02:11Z | team | 18 | 890.00 |
| C-0128310 | sam@kite.dev | 2022-05-11T23:40:00Z | pro | 4 | 312.00 |
| C-0136229 | priya.shah@globex.com | 2021-06-03T14:22:00Z | team | 25 | 1225.00 |
| C-0144148 | omar_haddad@initech.net | 2025-02-14T08:00:00Z | enterprise | 120 | 11880.00 |
| C-0152067 | ivy.chen@gmail.com | 2020-09-09T21:45:13Z | free | NULL | NULL |
| C-0159986 | felix.berg@umbrella.org | 2023-12-01T00:00:00Z | pro | 7 | 203.00 |
| C-0167905 | NULL | 2023-11-14T22:13:20Z | team | 40 | 1960.00 |
| C-0175824 | zoe.park@hooli.xyz | 2018-03-27T16:10:41Z | free | 1 | 0.00 |

## 3) Notes from finance

- **customer_id:** trim surrounding whitespace and uppercase; output a string matching `C-#######`, with one row per exact key.
- **email:** lowercase and trim; keep only a usable string; otherwise output `null`. A number or object is unusable.
- **signup_at:** parse to ISO 8601 UTC with seconds precision. In the US product, an ambiguous date is month first. A time with no zone is UTC.
- **plan:** normalize common capitalization such as `Pro` or `PRO`; allow only `free`, `pro`, `team`, or `enterprise`; otherwise output `null`.
- **seats:** accept only a whole number in the source, not a numeric string or another type; otherwise output `null`.
- **mrr_usd:** output numeric values as strings with exactly two decimal places, never as bare numbers or source strings; otherwise output `null`.
- `ingested_at`, `source`, and other export extras are bookkeeping and are not output columns.
- Lines are built by string concatenation and are not guaranteed to be validated or complete.
- The stream is one JSON object per line and may contain 1,000,000 records.
- Every line represents a real customer; the 10 sample lines become one output row each.

## 4) Expected sample output

The sample includes **10 input rows** and **10 expected output rows**, shown in Sections 1 and 2.

## 5) Execution schedule

This is a streaming handler challenge, not a calendar-based DAG. `Handler.process(raw)` receives each of 1,000,000 lines in order; `Handler.finalize()` can emit remaining rows. Use Python 3.12 and only the documented standard-library imports. The whole stream has a 10-minute runtime cap.
