# Week 5 — The Close
*A payments company is closing its books. The numbers come out of 30 nightly copies of its production database, and the landing does not keep them for long.*

You're a data engineer at a card payments company. Every night, a job copies the day's changes from its database into 3 raw tables, which keep only recent copies. Finance is closing its books through 2026-10-12 and needs 1 clean row per payment. Write the DAG that builds that table from 2026-09-18 to 2026-10-17: it runs on the schedule you set, and each run sees only what the raw tables hold then.

3 services write to the database, each in its own format and on its own clock, and each records only what it knows. Columns changed meaning, and old rows were never updated. Support fixes stuck payments in the database. A night that fails, or a day with wrong figures, is sent again days later. A copy can still be running when a run starts, or arrive empty. Each export tool writes NULL its own way.
## 1) Raw tables

Three nightly-copy tables feed the payments close:

| Table | Contents and retention | Full-table rows | Sample rows |
|---|---|---:|---:|
| `raw_payments` | Daily payment changes; last 7 nights | 281,166 | 11 |
| `raw_fx_rates` | Currency rates per business day; last 2 nights | 350 | 14 |
| `raw_merchants` | Full merchants snapshot; latest copy only | 18,487 | 24 |

Inputs include payment identifiers, amounts in currency minor units, statuses, settlement values, timestamps, JSON metadata, correction/batch markers, FX rates, and merchant country/test status.

### `raw_payments` — sample rows (11)

- Copied nightly: every payment that changed that day.
- The landing keeps the last 7 nights.
- 281,166 rows in the full table.

| Field | Type | Description |
|---|---|---|
| payment_id | TEXT | Payment ID, prefixed with `pay_` followed by 8 characters. |
| merchant_id | TEXT | Merchant ID, prefixed with `M` followed by 6 digits. |
| amount | TEXT | Amount in minor units of the currency. |
| currency | TEXT | Currency code following ISO 4217. |
| status | TEXT | Payment status: `authorized`, `captured`, `failed`, `voided`, or `disputed`. |
| settled | TEXT | Amount in minor units paid out that night. |
| created_at | TEXT | Creation timestamp in UTC. |
| captured_at | TEXT | Capture timestamp in UTC; NULL until captured. |
| updated_at | TEXT | UTC timestamp, set by the application on every change. |
| metadata | TEXT | Data stored in JSON format. |
| _batch_id | TEXT | The day the batch was copied. |
| _correction_for | TEXT | The day this row restates. |
| _loaded_at | TEXT | Timestamp indicating when the batch was loaded. |

| payment_id | merchant_id | amount | currency | status | settled | created_at | captured_at | updated_at | metadata | _batch_id | _correction_for | _loaded_at |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| pay_ps8ppu1l | M050484 | 3463 | JPY | captured | 1522 | 2026-09-20 17:29:33+00 | 2026-09-20 19:33:07+00 | 2026-09-20 19:33:07+00 | {"channel": "web", "attempt": 1, "order_ref": "ORD-9385051"} | 2026-09-20 | NULL | 2026-09-21 02:13:50+00 |
| pay_xb7l91vy | M095042 | 17507 | USD | authorized | 0 | 2026-09-20 12:13:27+00 | NULL | 2026-09-20 12:13:27+00 | {"channel": "web", "attempt": 1, "order_ref": "ORD-3237835"} | 2026-09-20 | NULL | 2026-09-21 02:15:24+00 |
| pay_53oh8afo | M034646 | 12611 | EUR | Captured | 5355 | 2026-09-22 11:37:07+00 | 2026-09-22 16:28:13+00 | 2026-09-22 16:28:13+00 | {"channel": "web", "attempt": 1} | 2026-09-22 | NULL | 2026-09-23 02:10:12+00 |
| pay_ps8ppu1l | M050484 | 3463 | JPY | captured | 1941 | 2026-09-20 17:29:33+00 | 2026-09-20 19:33:07+00 | 2026-09-20 19:33:07+00 | {"channel": "web", "attempt": 1, "order_ref": "ORD-9385051"} | 2026-09-22 | NULL | 2026-09-23 02:13:38+00 |
| pay_6rvwidtt | M050484 | 2936 | JPY | captured | 1228 | 2026-09-23 05:58:43+00 | 2026-09-23 09:40:21+00 | 2026-09-23 09:40:21+00 | {"channel": "web", "attempt": 2, "order_ref": "ORD-6115410"} | 2026-09-23 | NULL | 2026-09-24 02:13:42+00 |
| pay_qm0o4man | M034646 | 31443 | EUR | captured | 31443 | 2026-09-24 18:44:19+00 | 2026-09-24 20:22:45+00 | 2026-09-24 20:22:45+00 | {"channel": "pos", "attempt": 1, "order_ref": "ORD-2834038"} | 2026-09-24 | NULL | 2026-09-25 02:13:59+00 |
| pay_53oh8afo | M034646 | 12611 | EUR | Captured | 7256 | 2026-09-22 11:37:07+00 | 2026-09-22 16:28:13+00 | 2026-09-22 16:28:13+00 | {"channel": "web", "attempt": 1} | 2026-09-24 | NULL | 2026-09-25 02:32:13+00 |
| pay_6rvwidtt | M050484 | 2936 | JPY | captured | 1708 | 2026-09-23 05:58:43+00 | 2026-09-23 09:40:21+00 | 2026-09-23 09:40:21+00 | {"channel": "web", "attempt": 2, "order_ref": "ORD-6115410"} | 2026-09-24 | NULL | 2026-09-25 02:33:57+00 |
| pay_0h2ld1wn | M095042 | 70550 | USD | captured | 70550 | 2026-09-26 12:59:06+00 | 2026-09-26 16:39:21+00 | 2026-09-26 16:39:21+00 | {"channel": "pos", "attempt": 1, "order_ref": "ORD-6286975"} | 2026-09-26 | NULL | 2026-09-27 06:07:17+00 |
| pay_1dacjdn3 | M095042 | 2265 | USD | authorized | 0 | 2026-09-27 00:02:59+00 | \N | 2026-09-27 00:02:59+00 | {"channel": "web", "attempt": 2, "order_ref": "ORD-9874699"} | 2026-09-27 | NULL | 2026-09-28 02:13:51+00 |
| pay_1b3qdzdw | M095042 | 4554 | USD | captured | 4554 | 2026-09-27 09:36:29+00 | 2026-09-27 13:14:22+00 | 2026-09-27 13:14:22+00 | {"channel": "app", "attempt": 3, "order_ref": "ORD-1526262"} | 2026-09-27 | NULL | 2026-09-28 02:27:53+00 |

### `raw_fx_rates` — sample rows (14)
- 1 row per currency per business day, published that night.
- The landing keeps the last 2 nights.
- 350 rows in the full table.
  
| Field | Type | Description |
|---|---|---|
| rate_date | TEXT | The date the exchange rate applies to. |
| currency | TEXT | Currency code following ISO 4217. |
| usd_rate | TEXT | USD equivalent of 1 unit of the specified currency. |
| _batch_id | TEXT | The day the batch was copied. |
| _loaded_at | TEXT | Timestamp indicating when the batch was loaded. |

| rate_date | currency | usd_rate | _batch_id | _loaded_at |
| --- | --- | --- | --- | --- |
| 2026-09-17 | EUR | 1.0863 | 2026-09-18 | 2026-09-19 02:29:21+00 |
| 2026-09-17 | JPY | 0.006750 | 2026-09-18 | 2026-09-19 02:19:12+00 |
| 2026-09-18 | EUR | 1.0859 | 2026-09-18 | 2026-09-19 02:17:38+00 |
| 2026-09-18 | JPY | 0.006749 | 2026-09-18 | 2026-09-19 02:34:55+00 |
| 2026-09-21 | EUR | 1.0847 | 2026-09-21 | 2026-09-22 02:22:03+00 |
| 2026-09-21 | JPY | 0.006730 | 2026-09-21 | 2026-09-22 02:21:44+00 |
| 2026-09-22 | EUR | 1.0804 | 2026-09-22 | 2026-09-23 02:04:55+00 |
| 2026-09-22 | JPY | 0.006756 | 2026-09-22 | 2026-09-23 02:40:55+00 |
| 2026-09-23 | EUR | 1.0804 | 2026-09-23 | 2026-09-24 02:34:06+00 |
| 2026-09-23 | JPY | 0.006759 | 2026-09-23 | 2026-09-24 02:05:26+00 |
| 2026-09-24 | EUR | 1.0828 | 2026-09-24 | 2026-09-25 02:26:46+00 |
| 2026-09-24 | JPY | 0.006743 | 2026-09-24 | 2026-09-25 02:25:22+00 |
| 2026-09-25 | EUR | 1.0826 | 2026-09-25 | 2026-09-26 02:17:23+00 |
| 2026-09-25 | JPY | 0.006736 | 2026-09-25 | 2026-09-26 02:17:18+00 |

### `raw_merchants` — sample rows (24)
- The whole merchants table, copied every night.
- The landing holds the latest copy only.
- 18,487 rows in the full table.
  
| Field | Type | Description |
|---|---|---|
| merchant_id | TEXT | Merchant ID, prefixed with `M` followed by 6 digits. |
| name | TEXT | Merchant name. |
| country | TEXT | Country code following ISO 3166, consisting of 2 letters. |
| is_test | TEXT | Indicates whether the merchant is a test merchant: `t` (true) or `f` (false). |
| _batch_id | TEXT | The day the batch was copied. |
| _loaded_at | TEXT | Timestamp indicating when the batch was loaded. |

| merchant_id | name | country | is_test | _batch_id | _loaded_at |
| --- | --- | --- | --- | --- | --- |
| M034646 | Merchant 034646 | de | f | 2026-09-20 | 2026-09-21 02:07:24+00 |
| M050484 | Merchant 050484 | JP | f | 2026-09-20 | 2026-09-21 02:06:27+00 |
| M095042 | Merchant 095042 | US | f | 2026-09-20 | 2026-09-21 02:20:18+00 |
| M034646 | Merchant 034646 | de | f | 2026-09-21 | 2026-09-22 02:30:46+00 |
| M050484 | Merchant 050484 | JP | f | 2026-09-21 | 2026-09-22 02:37:21+00 |
| M095042 | Merchant 095042 | US | f | 2026-09-21 | 2026-09-22 02:07:33+00 |
| M034646 | Merchant 034646 | de | f | 2026-09-22 | 2026-09-23 02:04:41+00 |
| M050484 | Merchant 050484 | JP | f | 2026-09-22 | 2026-09-23 02:10:52+00 |
| M095042 | Merchant 095042 | US | f | 2026-09-22 | 2026-09-23 02:30:48+00 |
| M034646 | Merchant 034646 | de | f | 2026-09-23 | 2026-09-24 02:22:09+00 |
| M050484 | Merchant 050484 | JP | f | 2026-09-23 | 2026-09-24 02:17:31+00 |
| M095042 | Merchant 095042 | US | f | 2026-09-23 | 2026-09-24 02:32:56+00 |
| M034646 | Merchant 034646 | de | f | 2026-09-24 | 2026-09-25 02:07:35+00 |
| M050484 | Merchant 050484 | JP | f | 2026-09-24 | 2026-09-25 02:29:49+00 |
| M095042 | Merchant 095042 | US | f | 2026-09-24 | 2026-09-25 02:32:48+00 |
| M034646 | Merchant 034646 | de | f | 2026-09-25 | 2026-09-26 02:19:31+00 |
| M050484 | Merchant 050484 | JP | f | 2026-09-25 | 2026-09-26 02:20:06+00 |
| M095042 | Merchant 095042 | US | f | 2026-09-25 | 2026-09-26 02:24:36+00 |
| M034646 | Merchant 034646 | de | f | 2026-09-26 | 2026-09-27 04:26:36+00 |
| M050484 | Merchant 050484 | JP | f | 2026-09-26 | 2026-09-27 04:27:48+00 |
| M095042 | Merchant 095042 | US | f | 2026-09-26 | 2026-09-27 04:31:48+00 |
| M034646 | Merchant 034646 | de | f | 2026-09-27 | 2026-09-28 02:30:51+00 |
| M050484 | Merchant 050484 | JP | f | 2026-09-27 | 2026-09-28 02:24:29+00 |
| M095042 | Merchant 095042 | US | f | 2026-09-27 | 2026-09-28 02:10:11+00 |

## 2) Target table: `fct_payments`

One row per payment, with exactly:

| Field | Type | Description |
|---|---|---|
| payment_id | TEXT, KEY, NOT NULL | Unique row identity. Exactly 1 row per value, matched exactly. Must be TEXT; numeric values are invalid. Duplicate rows for the same value incur a 2-point penalty. |
| status | ENUM, NULLABLE | The payment's last known state in the source. Supported values: `authorized`, `captured`, `failed`, `voided`, `disputed`. Two processors use different terminology; normalize both to these values. Any unsupported or unusable value must be NULL. A correct NULL scores +1; an incorrect value scores -1. |
| amount_usd | NUMERIC, NULLABLE | Payment amount converted to USD using the exchange rate for the UTC creation date. Currency minor units follow ISO 4217 (e.g., JPY = 0 decimals, KWD = 3 decimals). Read to 2 decimal places as REAL or TEXT. An error of 0.01 is considered wrong. A correct NULL scores +1; an incorrect value scores -1. |
| settled_usd | NUMERIC, NOT NULL | Total amount paid out for the payment, converted to USD using the same exchange rate. Read to 2 decimal places as REAL or TEXT. An error of 0.01 is considered wrong. |
| settled_in_period_usd | NUMERIC, NOT NULL | Portion of the total settled amount attributable to the days being closed, converted to USD. Read to 2 decimal places as REAL or TEXT. An error of 0.01 is considered wrong. |
| captured_at | TIMESTAMP, NULLABLE | Timestamp indicating when the payment was captured. NULL if it was never captured. Timestamps without a timezone are interpreted as UTC. Must be TEXT in ISO 8601 UTC format, with seconds precision. A different instant is considered wrong. A correct NULL scores +1; an incorrect value scores -1. |
| order_ref | TEXT, NULLABLE | The last known `order_ref` from metadata, stored as TEXT. Numeric values are invalid. A correct NULL scores +1; an incorrect value scores -1. |
| merchant_country | TEXT, NULLABLE | Merchant's country on the payment creation date, stored in uppercase. Numeric values are invalid. A correct NULL scores +1; an incorrect value scores -1. |

Sample rows of the target table: 8 rows.

| payment_id | status | amount_usd | settled_usd | settled_in_period_usd | captured_at | order_ref | merchant_country |
| --- | --- | --- | --- | --- | --- | --- | --- |
| pay_ps8ppu1l | captured | 23.37 | 23.37 | 23.37 | 2026-09-20T19:33:07Z | ORD-9385051 | JP |
| pay_xb7l91vy | authorized | 175.07 | 0.00 | 0.00 | NULL | ORD-3237835 | US |
| pay_53oh8afo | captured | 136.25 | 136.25 | 136.25 | 2026-09-22T16:28:13Z | NULL | DE |
| pay_6rvwidtt | captured | 19.84 | 19.84 | 19.84 | 2026-09-23T09:40:21Z | ORD-6115410 | JP |
| pay_qm0o4man | captured | 340.46 | 340.46 | 340.46 | 2026-09-24T20:22:45Z | ORD-2834038 | DE |
| pay_0h2ld1wn | captured | 705.50 | 705.50 | 705.50 | 2026-09-26T16:39:21Z | ORD-6286975 | US |
| pay_1dacjdn3 | authorized | 22.65 | 0.00 | 0.00 | NULL | ORD-9874699 | US |
| pay_1b3qdzdw | captured | 45.54 | 45.54 | 45.54 | 2026-09-27T13:14:22Z | ORD-1526262 | US |

## 3) Notes from finance

- Test merchants are not business: their payments stay out.
- A day with no rate uses the latest earlier rate.
- A rate landed again replaces the one before it.
- The landing column for metadata is 40 characters wide.
- The raw landing copies are nightly and keep only the retention described in the raw-table section.
- Values are compared as stored: TEXT sorts as text until cast.
- Window functions, CTEs, JSON functions, and date functions are built in.
- No function is added and none can be: what is written runs as written.
- 512 MB of memory is available for the whole schedule; a run that needs more stops like an error.
- The whole schedule has a 10-minute runtime cap.
- A night that fails or a day with wrong figures may be sent again days later.
- A copy can still be running when a run starts or arrive empty.
- The sample is honest and small; the full tables contain years of production and nightly loads.

## 4) Expected sample output

The sample has **11 payment rows, 14 FX-rate rows, and 24 merchant rows**. The brief shows **8 expected target rows**.

## 5) The schedule

Run the DAG nightly at **03:00 UTC** for 30 nights, **2026-09-18 through 2026-10-17**. The data window closes through **2026-10-12**. The full schedule window ends at 2026-10-18 03:00 UTC. Each run sees only the retained raw-table snapshots; the task schedule may be customized within the window. The full DAG has a 512 MB memory budget and a 10-minute runtime cap.
