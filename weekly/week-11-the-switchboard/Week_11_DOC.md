# The Switchboard

THE CHALLENGE

You're a data engineer at a phone company. Every call a customer places leaves a record on the switch that carried it: who called whom, when, and how the call ended. A collection job logs each record as 1 JSON line, and billing needs 1 clean row per call from that log. Write the code that turns the log into that table.

THE MESS

The network grew by buying smaller carriers, and each one kept its switches. 2 software releases are live on the newer switches. Phones and office phone systems fill in the number fields themselves. A switch writes a record for everything it handles, into the same feed. A switch that restarts sends its last files again.

## 1) Raw input

The stream is a collection log of JSON lines for calls handled by the phone network. It contains 1,000,000 lines in order, with 10 honest sample lines shown below. A switch that restarts sends its last files again, so duplicate or repeated call records are possible.

The network team documents these fields:

| Field           | Type    | Description                                             |
| --------------- | ------- | ------------------------------------------------------- |
| `record_type `  | string  | MOC: a call a customer placed                           |
| `call_id `      | string  | The switch's ID for the call                            |
| `switch `       | string  | The switch that wrote the record                        |
| `caller `       | string  | E.164, for example `+14155550132 `                      |
| `callee `       | string  | E.164                                                   |
| `setup_time `   | string  | ISO 8601, UTC: the call was placed                      |
| `connect_time ` | string  | ISO 8601, UTC: the callee picked up; null if nobody did |
| `release_time ` | string  | ISO 8601, UTC: the call ended                           |
| `cause `        | integer | The Q.850 cause for the call release                    |

The stream sample has 10 input records. Fields absent from a record are shown as `*not present*`; JSON null is shown as `NULL`. `collected_at` is a collection bookkeeping field rather than a call-field contract.

| record\_type | call\_id           | switch    | caller          | callee          | setup\_time          | connect\_time        | release\_time        | cause | collected\_at        |
| ------------ | ------------------ | --------- | --------------- | --------------- | -------------------- | -------------------- | -------------------- | ----- | -------------------- |
| MOC          | STL0000231257      | msc-stl-1 | 18329300003     | 61488420069     | 261101180028-0600    | NULL                 | 261101180036-0600    | 17    | *not present*        |
| MOC          | 00ec011e-3719-69fe | sbc-bos-2 | +16365486587    | +33 1165 902 96 | 2026-11-02T00:00:22Z | NULL                 | 2026-11-02T00:00:50Z | 18    | *not present*        |
| MOC          | 0f303352-3cc5-8956 | sbc-chi-2 | +14805384911    | +16296405352    | 2026-11-02T00:00:08Z | 2026-11-02T00:00:33Z | 2026-11-02T00:00:57Z | 16    | *not present*        |
| MOC          | b638db77-32d8-527c | sbc-atl-3 | +1 727 894 8591 | +17206574602    | 2026-11-02T00:00:32Z | 2026-11-02T00:00:43Z | 2026-11-02T00:00:59Z | 16    | *not present*        |
| MOC          | fb78fd55-a835-97b7 | sbc-chi-2 | +19718145162    | +12122386358    | 2026-11-02T00:01:00Z | NULL                 | 2026-11-02T00:01:13Z | 28    | *not present*        |
| MOC          | DEN0000302528      | msc-den-1 | 14695761002     | 34674576221     | 261101170046-0700    | 261101170105-0700    | 261101170129-0700    | 16    | *not present*        |
| MOC          | PHX0000326285      | msc-phx-1 | 14256310851     | 17734414685     | 261101170050-0700    | 261101170107-0700    | 261101170135-0700    | 16    | *not present*        |
| MOC          | 9f237ad7-b663-e613 | sbc-nyc-1 | +16462804805    | +523328987974   | 2026-11-02T00:00:22Z | 2026-11-02T00:00:24Z | 2026-11-02T00:01:43Z | 79    | *not present*        |
| MOC          | a281a57a-9e48-60dd | sbc-chi-2 | +1 314 510 1031 | +18785586244    | 2026-11-02T00:01:30Z | 2026-11-02T00:01:36Z | 2026-11-02T00:01:57Z | 16    | 2026-11-02T00:12:57Z |
| MOC          | STL0000500503      | msc-stl-1 | 16299138475     | 16024587840     | 261101180137-0600    | NULL                 | 261101180203-0600    | 16    | *not present*        |

## 2) Target table

Billing receives exactly the following target schema. `call_id` is the key and is not nullable. `caller`, `callee`, `connected_at`, and `talk_s` are nullable. `outcome` is not nullable. Every output row has exactly these keys:

| Column          | Documented type | Nullability / constraints                                                                  |
| --------------- | --------------- | ------------------------------------------------------------------------------------------ |
| `call_id `      | text            | KEY, not null; the exact switch call ID, with no type conversion                           |
| `caller `       | text            | nullable; usable E.164 number beginning with `+` and containing digits only after the plus |
| `callee `       | text            | nullable; usable E.164 number beginning with `+` and containing digits only after the plus |
| `connected_at ` | timestamp       | nullable; UTC, ISO 8601, seconds precision                                                 |
| `talk_s `       | int             | nullable; whole seconds from pickup to release                                             |
| `outcome `      | enum            | not null; one of `completed`, `busy`, `missed`, `failed `                                  |

The expected target rows, in target-column order, are:

| call\_id           | caller       | callee        | connected\_at        | talk\_s | outcome   |
| ------------------ | ------------ | ------------- | -------------------- | ------- | --------- |
| STL0000231257      | +18329300003 | +61488420069  | NULL                 | 0       | busy      |
| 00ec011e-3719-69fe | +16365486587 | +33116590296  | NULL                 | 0       | missed    |
| 0f303352-3cc5-8956 | +14805384911 | +16296405352  | 2026-11-02T00:00:33Z | 24      | completed |
| b638db77-32d8-527c | +17278948591 | +17206574602  | 2026-11-02T00:00:43Z | 16      | completed |
| fb78fd55-a835-97b7 | +19718145162 | +12122386358  | NULL                 | 0       | failed    |
| DEN0000302528      | +14695761002 | +34674576221  | 2026-11-02T00:01:05Z | 24      | completed |
| PHX0000326285      | +14256310851 | +17734414685  | 2026-11-02T00:01:07Z | 28      | completed |
| 9f237ad7-b663-e613 | +16462804805 | +523328987974 | 2026-11-02T00:00:24Z | 79      | completed |
| a281a57a-9e48-60dd | +13145101031 | +18785586244  | 2026-11-02T00:01:36Z | 21      | completed |
| STL0000500503      | +16299138475 | +16024587840  | NULL                 | 0       | missed    |

The target sample contains 10 output rows.

## 3) Notes

* Emit 1 row per customer-placed call (`record_type: MOC`) regardless of the switch that carried it.
* `call_id` is the exact switch identifier. The identity is matched exactly, and 1 row per value is required.
* Normalize caller and callee phone fields to usable E.164 strings: plus sign followed only by digits. The older switches may include dialed formatting or no country code. A number with no country code is a US number. A source with no usable value becomes `NULL`.
* A service code such as `911` is not a phone number and becomes `NULL`.
* Normalize call timestamps to UTC. A timestamp with an offset is local time rather than UTC. Output timestamps use ISO 8601 UTC with seconds precision.
* `connected_at` is `NULL` when the callee never picked up.
* `talk_s` is whole elapsed seconds from `connect_time` to `release_time`. If nobody connected, it is `0`.
* Outcome precedence:
  * If connected, outcome is `completed`, regardless of `cause`.
  * If never connected and cause is `17`, outcome is `busy`.
  * If never connected and cause is `16`, `18`, or `19`, outcome is `missed`.
  * Other never-connected calls are `failed`.
* `outcome` must be one of `completed`, `busy`, `missed`, or `failed`.
* `collected_at`, `file`, and other collection extras are bookkeeping and are not output columns.
* Older switches close a long call's record every 15 minutes.
* A switch restart can send previous files again. The last row for a key is the row scored.

## 4) Expected sample output

* Stream input: 10 sample JSON lines.
* Full stream: 1,000,000 lines, processed in source order.
* Target output: 10 sample rows.

The detailed expected sample rows are shown only in Section 2.

## 5) Execution schedule

* Challenge week: Week 11, “The Switchboard”.
* Drops: Monday 23 November 2026 at 16:00 UTC.
* Freezes: Sunday 29 November 2026 at 16:00 UTC.
* Results post at freeze.
* Next drop: Monday 30 November 2026 at 16:00 UTC.

Implement:

```
class Handler:
    def process(self, raw: str) -&gt; list[dict]: ...
    def finalize(self) -&gt; list[dict]: ...

```

Invoke `Handler.process(raw)` once for each of the 1,000,000 stream lines, in order. Append returned rows after each call, then call `Handler.finalize()` once after the last line and append its rows.

Execution requirements:

* Runtime: Python 3.12.
* Standard library only.
* No network and no files.
* Allowed imports: `collections`, `csv`, `dataclasses`, `datetime`, `decimal`, `enum`, `functools`, `hashlib`, `html`, `itertools`, `json`, `math`, `re`, `string`, `time`, `typing`, `unicodedata`, `zoneinfo`.
* Memory budget: 512 MB.
* Runtime cap: 10 minutes for the full stream.
* An exception ends the run, although rows already emitted still count.

Scoring:

* +1 for every right value, including a right null.
* 0 for `NULL` where the source held a value.
* \-1 for a wrong value.
* \-2 for a row that should not exist, no matching key, or a second row for the same key.
* The last row for a key is the one scored.
* Score is points over points possible, with 4-decimal output.
* Types are strict: for example, a string is wrong where an integer is required.
* Accuracy determines score first. If scores tie, less work per record ranks higher.
