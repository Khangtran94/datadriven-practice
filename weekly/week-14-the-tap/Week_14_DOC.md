# The Tap

An app logs every tap on the phone it happened on. Analytics needs 1 row per event: what happened, when, and who did it.

### The challenge

You're a data engineer at a company whose app runs on iPhones, on Android phones and on the web. Each app logs what people do in it (a screen opened, a search, a purchase) and sends every event to a collector, which writes 1 JSON line per event. The analytics team counts users and measures sign-ups and sales from those events, and needs 1 clean row for each. Write the code that turns the collector's log into that table.

### The mess

The 3 apps have each shipped several SDK releases, and old ones stay in use for years. A phone's owner picks its language, its calendar and its clock. The older iOS release takes the phone's advertising id as its device id. The web app's older release asks the browser what it runs on. People sign in part way through a visit, and families share a tablet. An upload that gets no reply is sent again.

## 1) Raw input

#### A. SOURCE INVENTORY — TABLE RETENTION AND SAMPLE COUNTS

| Table         | Contents and retention                                                                                           | Full-table rows | Sample rows |
| ------------- | ---------------------------------------------------------------------------------------------------------------- | --------------- | ----------- |
| Collector log | 1 JSON line per event sent to the collector; independently landed stream input. Retention: Not specified in DOC. | 1,000,000       | 10          |

The source is a streamed record. `process(raw)` receives one JSON line at a time, in order. The source record fields and types are:

* `event_id`: string
* `event`: string
* `user_id`: string or null
* `device_id`: string
* `platform`: string
* `app_version`: string
* `sdk`: string
* `debug`: boolean
* `client_ts`: integer
* `sent_at`: integer
* `received_at`: string

Each key carries the type the app teams documented for it.

The sample stream contains 10 JSON objects, selected from a stream of 1,000,000 lines:

| event\_id                            | event         | user\_id | device\_id                           | platform | app\_version | sdk           | debug | client\_ts | sent\_at   | received\_at         | \_batch       | ip\_country   | collector     |
| ------------------------------------ | ------------- | -------- | ------------------------------------ | -------- | ------------ | ------------- | ----- | ---------- | ---------- | -------------------- | ------------- | ------------- | ------------- |
| 858FE7A4-8484-4539-BEA6-EE5291CA4B00 | app\_open     | 29590216 | 4B9F26C5-3B5A-4818-900D-646A495E81B6 | ios      | 3.5.0        | ios/4.2.0     | false | 1796648426 | 1796648456 | 2026-12-07T13:00:56Z | *not present* | *not present* | *not present* |
| 5406fbc2-a3b7-4000-b21d-a44514a2e371 | Search        | 89837813 | 3489c625-bee6-4151-87da-e1d17b25aa4e | web      | 5.12.0       | web/3.0.2     | false | 1796648451 | 1796648464 | 2026-12-07T13:01:04Z | *not present* | *not present* | *not present* |
| 5C0CA285-B465-418E-835D-F2EDC66AE6C3 | app\_open     | 39010823 | 79C9E804-3443-45A5-B2BD-F4AA962B7A41 | ios      | 3.4.1        | ios/3.4.2     | false | 1796648439 | 1796648469 | 2026-12-07T13:01:09Z | b-59e1f4      | *not present* | *not present* |
| e9eb10e5-8704-41e2-83b1-475e7c75abf0 | Screen View   | 68762226 | cd4e3c16-af4c-4bee-a56b-11e6ea14a7d2 | web      | 5.12.0       | web/3.1.0     | false | 1796648454 | 1796648484 | 2026-12-07T13:01:24Z | *not present* | *not present* | *not present* |
| e1e56a22-7656-4054-b270-f8b5caada89d | purchase      | 69507017 | e9d6a07e-baa4-4fd9-a53f-e7031797591d | android  | 3.3.2        | android/4.1.3 | false | 1796648465 | 1796648495 | 2026-12-07T13:01:35Z | *not present* | *not present* | *not present* |
| 48556c89-1fd5-4274-94f9-5f6933ed2ab2 | screen\_view  | NULL     | f2a7ceea-316d-44aa-b6b3-29f1a18c2694 | android  | 3.3.2        | android/3.3.1 | false | 1796648479 | 1796648499 | 2026-12-07T13:01:39Z | b-3d9dc1      | DE            | *not present* |
| a00372e6-e8dd-43ad-a1a7-5fff9bbe3dbd | screen\_view  | 19424818 | 264593f1-b939-4f5b-8fc5-4c5f91e702f4 | web      | 5.12.0       | web/2.9.1     | false | 1796648475 | 1796648505 | 2026-12-07T13:01:45Z | *not present* | *not present* | *not present* |
| 5cd82a2e-1a7f-44d1-83d9-70eb60032267 | add\_to\_cart | NULL     | 9ff99c108955b4fc                     | android  | 3.4.1        | android/3.2.4 | false | 1796648490 | 1796648506 | 2026-12-07T13:01:46Z | *not present* | *not present* | col-4         |
| 746B54A2-71BE-4A89-A947-7A21C94459EF | screen\_view  | NULL     | A7F4A943-2D2C-4332-942D-C495273C7CBD | ios      | 3.5.0        | ios/4.1.2     | false | 1796648504 | 1796648514 | 2026-12-07T13:01:54Z | *not present* | *not present* | *not present* |
| 3354E50F-4A60-4125-98F1-96072E3DAF42 | screen\_view  | 49176221 | 9F237AD7-B663-4E61-83BA-81A69D47AF46 | ios      | 3.4.1        | ios/3.1.1     | false | 1796648512 | 1796648516 | 2026-12-07T13:01:56Z | *not present* | *not present* | *not present* |

## 2) Target table

The target has exactly these columns:

| Column       | Type           | Key / nullability | Contract                                                                                                                                                                                                         |
| ------------ | -------------- | ----------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| event\_id    | text           | KEY, not null     | The SDK's UUID for the event; lower case, with hyphens. A string. A number or object is wrong. The row identity is exactly 1 row per value, matched exactly.                                                     |
| event\_name  | enum, nullable | Nullable          | The event name in snake case. Allowed values: `app_open`, `screen_view`, `search`, `sign_up`, `sign_in`, `sign_out`, `add_to_cart`, `purchase`. Anything else is null. Null when the source has no usable value. |
| event\_time  | timestamp      | Not null          | The collector time less the wait on the device. If the record has no usable wait, use the collector time. Device clocks keep whatever time the owner last set. UTC ISO 8601, seconds precision.                  |
| user\_id     | text, nullable | Nullable          | The signed-in user's id as text. No user for the event is null. A string. A number or object is wrong. Null when the source has no usable value.                                                                 |
| device\_id   | text, nullable | Nullable          | The SDK's id for the install, in lower case. An id that cannot single out 1 install is null. A string. A number or object is wrong. Null when the source has no usable value.                                    |
| platform     | enum           | Not null          | One of `ios`, `android`, or `web`. Anything else is null.                                                                                                                                                        |
| app\_version | text, nullable | Nullable          | The app release as major.minor.patch, such as `3.4.1`. A build number alone does not identify the release. A string. A number or object is wrong. Null when the source has no usable value.                      |

One row is expected for each record in the stream. The sample expected target row count is 10.

| event\_id                            | event\_name   | event\_time          | user\_id | device\_id                           | platform | app\_version |
| ------------------------------------ | ------------- | -------------------- | -------- | ------------------------------------ | -------- | ------------ |
| 858fe7a4-8484-4539-bea6-ee5291ca4b00 | app\_open     | 2026-12-07T13:00:26Z | 29590216 | 4b9f26c5-3b5a-4818-900d-646a495e81b6 | ios      | 3.5.0        |
| 5406fbc2-a3b7-4000-b21d-a44514a2e371 | search        | 2026-12-07T13:00:51Z | 89837813 | 3489c625-bee6-4151-87da-e1d17b25aa4e | web      | 5.12.0       |
| 5c0ca285-b465-418e-835d-f2edc66ae6c3 | app\_open     | 2026-12-07T13:00:39Z | 39010823 | 79c9e804-3443-45a5-b2bd-f4aa962b7a41 | ios      | 3.4.1        |
| e9eb10e5-8704-41e2-83b1-475e7c75abf0 | screen\_view  | 2026-12-07T13:00:54Z | 68762226 | cd4e3c16-af4c-4bee-a56b-11e6ea14a7d2 | web      | 5.12.0       |
| e1e56a22-7656-4054-b270-f8b5caada89d | purchase      | 2026-12-07T13:01:05Z | 69507017 | e9d6a07e-baa4-4fd9-a53f-e7031797591d | android  | 3.3.2        |
| 48556c89-1fd5-4274-94f9-5f6933ed2ab2 | screen\_view  | 2026-12-07T13:01:19Z | NULL     | f2a7ceea-316d-44aa-b6b3-29f1a18c2694 | android  | 3.3.2        |
| a00372e6-e8dd-43ad-a1a7-5fff9bbe3dbd | screen\_view  | 2026-12-07T13:01:15Z | 19424818 | 264593f1-b939-4f5b-8fc5-4c5f91e702f4 | web      | 5.12.0       |
| 5cd82a2e-1a7f-44d1-83d9-70eb60032267 | add\_to\_cart | 2026-12-07T13:01:30Z | NULL     | 9ff99c108955b4fc                     | android  | 3.4.1        |
| 746b54a2-71be-4a89-a947-7a21c94459ef | screen\_view  | 2026-12-07T13:01:44Z | NULL     | a7f4a943-2d2c-4332-942d-c495273c7cbd | ios      | 3.5.0        |
| 3354e50f-4a60-4125-98f1-96072e3daf42 | screen\_view  | 2026-12-07T13:01:52Z | 49176221 | 9f237ad7-b663-4e61-83ba-81a69d47af46 | ios      | 3.4.1        |

## 3) Notes

* An event with no user belongs to whoever signs in next on its device.
* The SDK keeps an event it cannot send for up to 7 days, then drops it.
* A development build's events are not user activity: no row.
* With scripts blocked, the web app reports through a 1 pixel image.
* `ip_country`, `collector`, and other similar fields are collector bookkeeping.
* Each key in a source record carries the type documented for it.
* Lower-case event IDs and device IDs are required in the target.
* Event names are normalized to one of the exact snake-case enum values; anything else is null.
* The event time is not the device's `client_ts` directly: it is the collector time less the wait on the device. If no usable wait is present, use the collector time.
* Duplicate SDK event IDs are retries of the same event.
* Types are strict: a string where an integer belongs is wrong.

Scoring:

* `+1` for the right value; a right null counts.
* `0` for null where the source held a value.
* `-1` for a wrong value.
* `-2` for a row that should not exist, including no matching key or a second row for the same key.
* The last row for a key is the one scored.
* Accuracy is the priority. If two runs have the same score, the run that does less work per record ranks higher.

## 4) Expected sample output

The sample input contains 10 records from the collector stream. The expected sample output is 10 target rows, with one target row per record in the sample. Detailed expected rows are listed under Section 2.

## 5) Execution schedule

* Submission drop: Mon 14 Dec 16:00 UTC.
* Submission freeze: Sun 20 Dec 16:00 UTC.
* Results: posted at the freeze.
* Next drop: Mon 21 Dec 16:00 UTC.
* Stream size: 1,000,000 lines, with one `process(raw)` call per line in order.
* Execution model: `Handler.process(raw)` returns yielded rows; `Handler.finalize()` runs after the last record and returns rows held back.
* Runtime: Python 3.12.
* Dependencies: standard library only.
* Allowed imports: `collections`, `csv`, `dataclasses`, `datetime`, `decimal`, `enum`, `functools`, `hashlib`, `html`, `itertools`, `json`, `math`, `re`, `string`, `time`, `typing`, `unicodedata`, `zoneinfo`.
* Memory budget: 512 MB.
* Runtime cap: 10 minutes for the full stream. This is a gate rather than a score.
* Data window: Not specified in DOC.
* Network access: not allowed.
* File access: not allowed.
