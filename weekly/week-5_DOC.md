# The Close

You're a data engineer at a card payments company. Every night, a job copies the day's changes from its database into 3 raw tables, which keep only recent copies. Finance is closing its books through 2026-10-12 and needs 1 clean row per payment. Write the DAG that builds that table from 2026-09-18 to 2026-10-17: it runs on the schedule you set, and each run sees only what the raw tables hold then.

3 services write to the database, each in its own format and on its own clock, and each records only what it knows. Columns changed meaning, and old rows were never updated. Support fixes stuck payments in the database. A night that fails, or a day with wrong figures, is sent again days later. A copy can still be running when a run starts, or arrive empty. Each export tool writes NULL its own way.

## 1) Raw tables

**raw_payments**

- Copied nightly: every payment that changed that day.
- The landing keeps the last 7 nights.
- 281,166 rows in the full table.
- `payment_id` TEXT — `pay_` and 8 characters.
- `merchant_id` TEXT — M and 6 digits.
- `amount` TEXT — minor units of the currency.
- `currency` TEXT — ISO 4217.
- `status` TEXT — authorized, captured, failed, voided, disputed.
- `settled` TEXT — minor units paid out that night.
- `created_at` TEXT — UTC.
- `captured_at` TEXT — UTC, NULL until captured.
- `updated_at` TEXT — UTC, set by the app on every change.
- `metadata` TEXT — JSON.
- `_batch_id` TEXT — the day the batch copied.
- `_correction_for` TEXT — the day this row restates.
- `_loaded_at` TEXT — when the batch was loaded.

| payment_id | merchant_id | amount | currency | status | settled | created_at | captured_at | updated_at | metadata | _batch_id | _correction_for | _loaded_at |
|---|---|---:|---|---|---:|---|---|---|---|---|---|---|
| pay_ps8ppu1l | M050484 | 3463 | JPY | captured | 1522 | 2026-09-20 17:29:33+00 | 2026-09-20 19:33:07+00 | 2026-09-20 19:33:07+00 | `{"channel": "web", "attempt": 1, "order_ref": "ORD-9385051"}` | 2026-09-20 | NULL | 2026-09-21 02:13:50+00 |
| pay_xb7l91vy | M095042 | 17507 | USD | authorized | 0 | 2026-09-20 12:13:27+00 | NULL | 2026-09-20 12:13:27+00 | `{"channel": "web", "attempt": 1, "order_ref": "ORD-3237835"}` | 2026-09-20 | NULL | 2026-09-21 02:15:24+00 |
| pay_53oh8afo | M034646 | 12611 | EUR | Captured | 5355 | 2026-09-22 11:37:07+00 | 2026-09-22 16:28:13+00 | 2026-09-22 16:28:13+00 | `{"channel": "web", "attempt": 1}` | 2026-09-22 | NULL | 2026-09-23 02:10:12+00 |
| pay_ps8ppu1l | M050484 | 3463 | JPY | captured | 1941 | 2026-09-20 17:29:33+00 | 2026-09-20 19:33:07+00 | 2026-09-20 19:33:07+00 | `{"channel": "web", "attempt": 1, "order_ref": "ORD-9385051"}` | 2026-09-22 | NULL | 2026-09-23 02:13:38+00 |
| pay_6rvwidtt | M050484 | 2936 | JPY | captured | 1228 | 2026-09-23 05:58:43+00 | 2026-09-23 09:40:21+00 | 2026-09-23 09:40:21+00 | `{"channel": "web", "attempt": 2, "order_ref": "ORD-6115410"}` | 2026-09-23 | NULL | 2026-09-24 02:13:42+00 |
| pay_qm0o4man | M034646 | 31443 | EUR | captured | 31443 | 2026-09-24 18:44:19+00 | 2026-09-24 20:22:45+00 | 2026-09-24 20:22:45+00 | `{"channel": "pos", "attempt": 1, "order_ref": "ORD-2834038"}` | 2026-09-24 | NULL | 2026-09-25 02:13:59+00 |
| pay_53oh8afo | M034646 | 12611 | EUR | Captured | 7256 | 2026-09-22 11:37:07+00 | 2026-09-22 16:28:13+00 | 2026-09-22 16:28:13+00 | `{"channel": "web", "attempt": 1}` | 2026-09-24 | NULL | 2026-09-25 02:32:13+00 |
| pay_6rvwidtt | M050484 | 2936 | JPY | captured | 1708 | 2026-09-23 05:58:43+00 | 2026-09-23 09:40:21+00 | 2026-09-23 09:40:21+00 | `{"channel": "web", "attempt": 2, "order_ref": "ORD-6115410"}` | 2026-09-24 | NULL | 2026-09-25 02:33:57+00 |
| pay_0h2ld1wn | M095042 | 70550 | USD | captured | 70550 | 2026-09-26 12:59:06+00 | 2026-09-26 16:39:21+00 | 2026-09-26 16:39:21+00 | `{"channel": "pos", "attempt": 1, "order_ref": "ORD-6286975"}` | 2026-09-26 | NULL | 2026-09-27 06:07:17+00 |
| pay_1dacjdn3 | M095042 | 2265 | USD | authorized | 0 | 2026-09-27 00:02:59+00 | \N | 2026-09-27 00:02:59+00 | `{"channel": "web", "attempt": 2, "order_ref": "ORD-9874699"}` | 2026-09-27 | NULL | 2026-09-28 02:13:51+00 |
| pay_1b3qdzdw | M095042 | 4554 | USD | captured | 4554 | 2026-09-27 09:36:29+00 | 2026-09-27 13:14:22+00 | 2026-09-27 13:14:22+00 | `{"channel": "app", "attempt": 3, "order_ref": "ORD-1526262"}` | 2026-09-27 | NULL | 2026-09-28 02:27:53+00 |

**raw_fx_rates**

- 1 row per currency per business day, published that night.
- The landing keeps the last 2 nights.
- 350 rows in the full table.
- `rate_date` TEXT — the day the rate is for.
- `currency` TEXT — ISO 4217.
- `usd_rate` TEXT — USD for 1 unit of the currency.
- `_batch_id` TEXT.
- `_loaded_at` TEXT.

| rate_date | currency | usd_rate | _batch_id | _loaded_at |
|---|---|---:|---|---|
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
| 2026-09-24 | JPY | 0.006743 | 2026-09-24 | 2026-09-25 02:25:21+00 |
| 2026-09-25 | EUR | 1.0826 | 2026-09-25 | 2026-09-26 02:17:23+00 |
| 2026-09-25 | JPY | 0.006736 | 2026-09-25 | 2026-09-26 02:17:18+00 |

**raw_merchants**

- The whole merchants table, copied every night.
- The landing holds the latest copy only.
- 18,487 rows in the full table.
- `merchant_id` TEXT — M and 6 digits.
- `name` TEXT.
- `country` TEXT — ISO 3166, 2 letters.
- `is_test` TEXT — t or f.
- `_batch_id` TEXT.
- `_loaded_at` TEXT.

| merchant_id | name | country | is_test | _batch_id | _loaded_at |
|---|---|---|---|---|---|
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

## 2) Target table

**fct_payments**

The target table has exactly these columns:

- `payment_id` TEXT, KEY, not null — the row's identity: 1 row per value, matched exactly. TEXT; a number in this column is wrong. A second row for the same value costs 2.
- `status` enum, nullable — the payment's last state in the source. 2 processors write this column, each in its own words. One of: authorized, captured, failed, voided, disputed. Anything else is NULL. NULL when the source has no usable value. A right NULL scores +1; a wrong value scores -1.
- `amount_usd` numeric, nullable — USD at the rate of the day it was created, in UTC. Minor units follow ISO 4217: JPY has 0, KWD has 3. Read at 2 decimals, as REAL or TEXT. 1 unit off in the last place is wrong. NULL when the source has no usable value. A right NULL scores +1; a wrong value scores -1.
- `settled_usd` numeric, not null — everything paid out for it, USD at the same rate. Read at 2 decimals, as REAL or TEXT. 1 unit off in the last place is wrong.
- `settled_in_period_usd` numeric, not null — of that, what belongs to the days being closed. Read at 2 decimals, as REAL or TEXT. 1 unit off in the last place is wrong.
- `captured_at` timestamp, nullable — when it was captured; NULL if it never was. A time with no zone is UTC. TEXT, ISO 8601 in UTC, seconds precision. A different instant is wrong, not close. NULL when the source has no usable value. A right NULL scores +1; a wrong value scores -1.
- `order_ref` TEXT, nullable — the `order_ref` of metadata, as last known, as text. A number in this column is wrong. NULL when the source has no usable value. A right NULL scores +1; a wrong value scores -1.
- `merchant_country` TEXT, nullable — the merchant's country on the day it was created, upper case. A number in this column is wrong. NULL when the source has no usable value. A right NULL scores +1; a wrong value scores -1.

The table finance receives: 1 row per key, these columns, nothing else. Every cell is scored against the truth after the last run. The target rows below are what the sample rows must produce.

The sample contains 8 expected target rows.

| payment_id | status | amount_usd | settled_usd | settled_in_period_usd | captured_at | order_ref | merchant_country |
|---|---|---:|---:|---:|---|---|---|
| pay_ps8ppu1l | captured | 23.37 | 23.37 | 23.37 | 2026-09-20T19:33:07Z | ORD-9385051 | JP |
| pay_xb7l91vy | authorized | 175.07 | 0.00 | 0.00 | NULL | ORD-3237835 | US |
| pay_53oh8afo | captured | 136.25 | 136.25 | 136.25 | 2026-09-22T16:28:13Z | NULL | DE |
| pay_6rvwidtt | captured | 19.84 | 19.84 | 19.84 | 2026-09-23T09:40:21Z | ORD-6115410 | JP |
| pay_qm0o4man | captured | 340.46 | 340.46 | 340.46 | 2026-09-24T20:22:45Z | ORD-2834038 | DE |
| pay_0h2ld1wn | captured | 705.50 | 705.50 | 705.50 | 2026-09-26T16:39:21Z | ORD-6286975 | US |
| pay_1dacjdn3 | authorized | 22.65 | 0.00 | 0.00 | NULL | ORD-9874699 | US |
| pay_1b3qdzdw | captured | 45.54 | 45.54 | 45.54 | 2026-09-27T13:14:22Z | ORD-1526262 | US |

## 3) Notes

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

- Raw input: `raw_payments` has 11 sample rows, `raw_fx_rates` has 14 sample rows, and `raw_merchants` has 24 sample rows.
- Target output: 8 sample rows.

The detailed expected rows are shown only in Section 2.

## 5) The schedule

30 nights, 2026-09-18 to 2026-10-17. The schedule window is 2026-09-18 03:00:00 to 2026-10-18 03:00:00 UTC. `schedule: nightly` runs the DAG 30 times, once a night at 03:00 UTC, oldest first; the cron is `0 3 * * *`. Any cron inside the window is yours to set, on the DAG or on 1 task. Each run names its logical date as `{{ ds }}`: the day its data interval starts, the batch's day for a nightly run.

**Scheduler mechanics**

```text
for run in schedule(dag.yml):          # every instant the cron names, oldest first (nightly: 03:00 UTC)
    bind each raw table as the landing held it at run.ts
    for task in run_order(tasks):      # after what it depends on
        if not due(task, run) or not trigger_rule(task, states): skip
        build <task> as dag.yml says   # table | incremental | snapshot | view | test | sensor
        run its tests

rows = SELECT * FROM fct_payments       # after the last run, every cell scored
```

- About 300,000 raw rows across 3 raw tables, landed night by night.
- 30 nights of landings; schedule nightly runs the DAG 30 times, once a night at 03:00 UTC, oldest first.
- A run sees each raw table as the landing held it at run time: `raw_payments` keeps the last 7 nights, `raw_fx_rates` keeps the last 2 nights, and `raw_merchants` holds the latest night's copy only.

**DAG settings**

- `dag: <name>`: A name for the DAG, shown above its picture.
- `schedule: nightly (nightly | hourly | weekly | "0 */6 * * *")`: When the DAG runs, as Airflow reads it. Every instant the schedule names inside the landing's calendar is a run, oldest first. `nightly` uses the week's own clock: 1 run a night at the run time, every night of the calendar (the default). `hourly` runs every hour on the hour: 24 runs a night. `weekly` runs once a week on the weekday of the first run. A quoted 5-field cron such as `"0 */6 * * *"` is supported.
- `start_date: <YYYY-MM-DD>`: Optional. Runs whose logical date falls before this day are left out.
- `end_date: <YYYY-MM-DD>`: Optional. Runs whose logical date falls after this day are left out.
- `catchup: true (true | false)`: Whether the schedule is run over the whole calendar. `true` runs every instant, oldest first (the default). `false` runs the schedule's last instant only, as Airflow starts a DAG with no backfill.
- `default_args: {<setting>: <value>} (materialized | incremental_strategy | trigger_rule | depends_on_past | timeout | retries | retry_delay | soft_fail)`: A task setting every task takes unless its own entry overrides it.
- `tasks`: 1 entry per file, by the file's name. A file with no entry takes every default.
- `materialized: table (table | incremental | snapshot | view | test | sensor)`: How the table is built and kept across runs.
  - `table`: Rebuilt from its SELECT on every run, beside the old table, then swapped; a failed SELECT leaves the old table (the default).
  - `incremental`: Built on the first run; later runs fold in rows according to `incremental_strategy`. `{% if is_incremental() %} ... {% endif %}` is kept from the second run on, and `{{ this }}` is the table itself.
  - `snapshot`: Every version of each `unique_key` is kept across runs with `dbt_valid_from` and `dbt_valid_to` (`NULL` while current); strategy says what opens a new version.
  - `view`: Not stored: tasks that read it run its SELECT.
  - `test`: Builds no table; fails the run when its SELECT returns a row.
  - `sensor`: Waits for data: its SELECT must return a row, and until it does the sensor pokes forward through the landing's later arrivals, up to its timeout. What follows it in that run reads the raw tables as of the instant it succeeded, so a late batch is waited for.
- `depends_on: [<raw table>, <task>]`: DAG edges: the raw tables and tasks this one runs after. A file may read only what it depends on. A dependency it does not read (a test or sensor) is still an edge.
- `incremental_strategy: merge (append | merge | delete+insert | insert_overwrite)`: Incremental only.
  - `append`: Adds rows (the default without a `unique_key`).
  - `merge`: Removes rows whose `unique_key` the new rows carry (the default with a key).
  - `delete+insert`: The same as merge.
  - `insert_overwrite`: Removes every row whose `partition_by` value the new rows carry.
- `unique_key: [<column>]`: The column or columns an incremental task replaces old rows by and a snapshot tracks versions by.
- `partition_by: [<column>]`: `insert_overwrite` only: the column or columns whose whole partitions a run replaces.
- `strategy: check (timestamp | check)`: Snapshot only.
  - `timestamp`: A row whose `updated_at` moved past the current version's opens a new version.
  - `check`: A row whose `check_cols` differ opens a new version.
- `updated_at: <column>`: Snapshot with timestamp strategy: the column that moves on a change.
- `check_cols: [<column>] ([<column>, ...] | all)`: Snapshot with check strategy: these columns, or every column for `all`.
- `invalidate_hard_deletes: true`: Snapshot only: closes a row's current version when the SELECT stops returning it.
- `trigger_rule: all_success (all_success | all_failed | all_done | one_success | one_failed | none_failed | none_failed_min_one_success | none_skipped | always)`: Airflow rule for when the task runs, read from the states of tasks it follows.
  - `all_success`: Every task it follows succeeded; a failure makes it `upstream_failed`, a skip makes it `skipped` (the default).
  - `all_failed`: Every task it follows failed.
  - `all_done`: Every task it follows finished, whatever happened.
  - `one_success`: At least 1 task succeeded.
  - `one_failed`: At least 1 task failed.
  - `none_failed`: No task failed; skipped ones are fine.
  - `none_failed_min_one_success`: No task failed and at least 1 succeeded.
  - `none_skipped`: No task was skipped.
  - `always`: Runs on every run.
  - Whatever the rule, a task that does not run leaves its table standing.

**Starter**

```sql
/* dag.yml
dag: the_close
schedule: nightly
tasks:
  payments_history:
    materialized: incremental
    depends_on: [raw_payments]
  fx_rates_history:
    materialized: incremental
    depends_on: [raw_fx_rates]
  merchants_history:
    materialized: incremental
    depends_on: [raw_merchants]
  fct_payments:
    materialized: table
    depends_on: [payments_history, fx_rates_history, merchants_history]
*/

-- each file is 1 SELECT, built into a table of the file's name; dag.yml says what it runs after

-- task: payments_history
SELECT * FROM raw_payments;

-- task: fx_rates_history
SELECT * FROM raw_fx_rates;

-- task: merchants_history
SELECT * FROM raw_merchants;

-- task: fct_payments
SELECT payment_id,
       status,
       amount AS amount_usd,
       settled AS settled_usd,
       settled AS settled_in_period_usd,
       captured_at,
       json_extract(metadata, '$.order_ref') AS order_ref,
       NULL AS merchant_country
FROM payments_history;
```

**A shape to grow it into**

```sql
/* dag.yml
tasks:
  orders_history:
    materialized: incremental
    depends_on: [raw_orders]
  orders_latest:
    depends_on: [orders_history]
    tests:
      - unique: order_id
  orders:
    depends_on: [orders_latest]
*/

-- task: orders_history
SELECT * FROM raw_orders
{% if is_incremental() %}
WHERE _loaded_at > (SELECT max(_loaded_at) FROM {{ this }})
{% endif %}
;

-- task: orders_latest
SELECT *
FROM (
  SELECT *, row_number() OVER (PARTITION BY order_id ORDER BY ...) AS rn
  FROM orders_history
)
WHERE rn = 1;

-- task: orders
SELECT o.order_id, ...
FROM orders_latest AS o
LEFT JOIN ... ON ...;
```

**How a run works**

- Run on the sample schedules the DAG over the sample rows, every night of the calendar, and checks every target cell after the last run against the rows that should hold.
- Submit stores the DAG for the freeze and schedules a short sanity check on a larger practice set.
- At the freeze, submissions close. The final submission is scheduled over the full raw tables in a sandbox, every run in order, under 1 runtime cap and 1 memory budget.
- A target no run built has nothing to score.

**Calendar and submission**

- Full data: 30 nightly landings from 2026-09-18 through 2026-10-17.
- Runs: at 03:00 UTC nightly over the window 2026-09-18 03:00:00 to 2026-10-18 03:00:00 UTC.
- The sample run is available as often as needed.
- Submit as often as needed; the last submission before the freeze counts.
- Drop and freeze: drops Monday 12 October 16:00 UTC; freezes Sunday 18 October 16:00 UTC; results post at the freeze; next drop Monday 19 October 16:00 UTC.
