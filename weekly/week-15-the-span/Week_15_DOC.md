# The Span

### The challenge

You're a data engineer at an online store that runs on dozens of small services. Each service times every piece of work it does for a request and reports it as a span, 1 JSON line in a shared log. After last Tuesday's outage, the reliability team needs 1 clean row per span to measure how slow each service was and how often it failed. Write the code that turns the log into that table.

### The mess

Tracing was added to the services 3 times over the years, and every library still runs somewhere. Each team wrote its own adapter from its library to the log. A long request is reported when it starts and again when it ends. A batch that times out on its way is sent again. The cluster checks every service a few times a minute. Logs and metrics travel through the same pipeline.

## 1) Raw input

#### A. SOURCE INVENTORY — TABLE RETENTION AND SAMPLE COUNTS

| Table             | Contents and retention                                                                                             | Full-table rows | Sample rows |
| ----------------- | ------------------------------------------------------------------------------------------------------------------ | --------------- | ----------- |
| shared log stream | A shared log of span JSON lines reported by services; independently landed stream records, 1 JSON object per line. | 1,000,000       | 10          |

### Streamed record examples

Each key carries the type the platform team documented for it.

| trace\_id                        | span\_id         | parent\_span\_id | service     | name                   | kind | start\_time         | end\_time           | status\_code | attributes                                                                                       | library                   | sampled       | batch         | collector     | received\_at         |
| -------------------------------- | ---------------- | ---------------- | ----------- | ---------------------- | ---- | ------------------- | ------------------- | ------------ | ------------------------------------------------------------------------------------------------ | ------------------------- | ------------- | ------------- | ------------- | -------------------- |
| 8b65bfd697117c4229a3be94a11e7089 | 7d2812a71c27d51c | c7db384e2068ec9e | storefront  | GET                    | 3    | 1797343200314728000 | 1797343200326328000 | 0            | {"http.request.method":"GET","server.address":"promotions","http.response.status\_code":200}     | opentelemetry-js 1.21.0   | *not present* | *not present* | *not present* | *not present*        |
| a06647506c86912edb926e4ab4f8de3d | 462c22fcac76af39 | 09bd2f89ade1b70f | catalog     | GET                    | 3    | 1797343200254118000 | 1797343200254805000 | 2            | {"db.system":"redis","db.operation":"GET","error.type":"Connection refused"}                     | opentelemetry-go 1.24.0   | *not present* | *not present* | *not present* | *not present*        |
| c261af8106c2a225b997061a1abccd46 | 57ce7fd39a07495b | NULL             | api-gateway | GET /v1/shipping/quote | 2    | 1797343200311791000 | 1797343200345427000 | 2            | {"http.request.method":"GET","http.route":"/v1/shipping/quote","http.response.status\_code":503} | opentelemetry-go 1.24.0   | *not present* | *not present* | *not present* | *not present*        |
| cd47b712248a46b3609fae3f10cf966c | 3b461b6b8eaf0aab | 9d0ea1b20f648e96 | accounts    | POST /login            | 2    | 1797343200467725000 | 1797343200493961000 | 0            | {"http.request.method":"POST","http.route":"/login","http.response.status\_code":429}            | opentelemetry-go 1.24.0   | *not present* | *not present* | *not present* | *not present*        |
| a06647506c86912edb926e4ab4f8de3d | 90df48a3b0b7c6bb | f2a7ceea316d4aa6 | orders      | POST /orders           | 2    | 1797343200226430000 | 1797343200246933000 | 0            | {"http.request.method":"POST","http.route":"/orders","http.response.status\_code":204}           | opentelemetry-java 1.32.0 | *not present* | *not present* | *not present* | *not present*        |
| 5a5a9dc9910f17c3d1f5b836d8165cfc | 702d31f05760d911 | NULL             | storefront  | GET /products/{id}     | 2    | 1797343200690749000 | 1797343200761554000 | 0            | {"http.request.method":"GET","http.route":"/products/{id}","http.response.status\_code":200}     | opentelemetry-js 1.21.0   | true          | 1800541       | *not present* | *not present*        |
| ce91088f656f6a0096d016411a66881f | 7a47b1d90f0e496f | 633251399299dd06 | catalog     | GET                    | 3    | 1797343201027148000 | 1797343201038706000 | 2            | {"http.request.method":"GET","server.address":"media","http.response.status\_code":403}          | opentelemetry-go 1.24.0   | *not present* | *not present* | *not present* | *not present*        |
| b566ceca41fba61afe0ba05029ffde51 | ca6ddb48a2333338 | d8b20d7ca7df5290 | orders      | rank                   | 1    | 1797343200959862000 | 1797343200965253000 | 1            | {"code.function":"rank"}                                                                         | opentelemetry-java 1.32.0 | *not present* | *not present* | *not present* | *not present*        |
| cd47b712248a46b3609fae3f10cf966c | 525b7c0b0b237714 | fed727f8901a1281 | api-gateway | GET                    | 3    | 1797343200494050000 | 1797343200509463000 | 0            | {"http.request.method":"GET","server.address":"shipping","http.response.status\_code":200}       | opentelemetry-go 1.24.0   | *not present* | *not present* | otelcol-4     | 2026-12-15T14:00:01Z |
| a06647506c86912edb926e4ab4f8de3d | cd4e3c16af4cbee5 | 90df48a3b0b7c6bb | orders      | shipments publish      | 4    | 1797343200233109000 | 1797343200239356000 | 0            | {"messaging.system":"kafka","messaging.destination.name":"shipments"}                            | opentelemetry-java 1.32.0 | true          | *not present* | *not present* | *not present*        |

The documented stream fields and types are:

* `trace_id`: string, 32 hex characters
* `span_id`: string, 16 hex characters
* `parent_span_id`: string or null
* `service`: string
* `name`: string
* `kind`: integer; OTLP span kind 1 INTERNAL, 2 SERVER, 3 CLIENT, 4 PRODUCER, 5 CONSUMER
* `start_time`: string containing Unix time in nanoseconds
* `end_time`: string containing Unix time in nanoseconds
* `status_code`: integer; OTLP status 0 unset, 1 ok, 2 error
* `attributes`: object
* `library`: string

## 2) Target table

The brief does not provide a separate target table name.

Every row is a dict with exactly these columns:

| Column       | Type      | Key/nullability | Rule                                                                                                                      |
| ------------ | --------- | --------------- | ------------------------------------------------------------------------------------------------------------------------- |
| span\_id     | text      | KEY, not null   | 16 lowercase hex characters; one row per exactly matched span\_id value                                                   |
| trace\_id    | text      | nullable        | 32 lowercase hex characters; 64-bit trace IDs are padded on the left with zeros; null when the source has no usable value |
| service      | text      | nullable        | The service that did the work; null when the source has no usable value                                                   |
| kind         | enum      | nullable        | SERVER, CLIENT, INTERNAL, PRODUCER, or CONSUMER; a span whose library states no kind is INTERNAL; anything else is null   |
| started\_at  | timestamp | nullable        | UTC start time, cut to the whole second and never rounded; ISO 8601 UTC with seconds precision                            |
| duration\_ms | numeric   | nullable        | Milliseconds from start to end, as a string with exactly 3 decimals                                                       |
| error        | bool      | not null        | HTTP status takes precedence: 5xx and 4xx on a CLIENT fail; without HTTP status, the library status mark decides          |

The brief requires exactly one output row per record's span ID. It explicitly states that the last row for a key is the one scored.

| span\_id         | trace\_id                        | service     | kind     | started\_at          | duration\_ms | error |
| ---------------- | -------------------------------- | ----------- | -------- | -------------------- | ------------ | ----- |
| 7d2812a71c27d51c | 8b65bfd697117c4229a3be94a11e7089 | storefront  | CLIENT   | 2026-12-15T14:00:00Z | 11.600       | false |
| 462c22fcac76af39 | a06647506c86912edb926e4ab4f8de3d | catalog     | CLIENT   | 2026-12-15T14:00:00Z | 0.687        | true  |
| 57ce7fd39a07495b | c261af8106c2a225b997061a1abccd46 | api-gateway | SERVER   | 2026-12-15T14:00:00Z | 33.636       | true  |
| 3b461b6b8eaf0aab | cd47b712248a46b3609fae3f10cf966c | accounts    | SERVER   | 2026-12-15T14:00:00Z | 26.236       | false |
| 90df48a3b0b7c6bb | a06647506c86912edb926e4ab4f8de3d | orders      | SERVER   | 2026-12-15T14:00:00Z | 20.503       | false |
| 702d31f05760d911 | 5a5a9dc9910f17c3d1f5b836d8165cfc | storefront  | SERVER   | 2026-12-15T14:00:00Z | 70.805       | false |
| 7a47b1d90f0e496f | ce91088f656f6a0096d016411a66881f | catalog     | CLIENT   | 2026-12-15T14:00:01Z | 11.558       | true  |
| ca6ddb48a2333338 | b566ceca41fba61afe0ba05029ffde51 | orders      | INTERNAL | 2026-12-15T14:00:00Z | 5.391        | false |
| 525b7c0b0b237714 | cd47b712248a46b3609fae3f10cf966c | api-gateway | CLIENT   | 2026-12-15T14:00:00Z | 15.413       | false |
| cd4e3c16af4cbee5 | a06647506c86912edb926e4ab4f8de3d | orders      | PRODUCER | 2026-12-15T14:00:00Z | 6.247        | false |

The expected sample target row count is 10.

## 3) Notes

* One row is expected per span ID, regardless of which tracing library wrote the span.
* A span reported again after it ends replaces its earlier report.
* If both sides of a call log the same span ID, keep the SERVER side.
* Health checks are not traffic and produce no row.
* Some libraries time a span with a stopwatch and never log its end.
* For `span_id`, a string of exactly 16 lowercase hexadecimal characters is valid. A number or object is wrong.
* For `trace_id`, a string of exactly 32 lowercase hexadecimal characters is valid. A 64-bit trace ID is padded on the left with zeros. A number or object is wrong.
* `started_at` uses UTC, cuts to whole seconds, and never rounds.
* `duration_ms` must be the elapsed milliseconds represented as a string with exactly 3 decimal places.
* HTTP status decides `error` when present: any 5xx fails, and a 4xx fails on a CLIENT. With no HTTP status, use the library's own failure mark.
* `kind` values map from OTLP integers: 1 is INTERNAL, 2 is SERVER, 3 is CLIENT, 4 is PRODUCER, and 5 is CONSUMER. A library that states no kind means INTERNAL. Anything else is null.
* Duplicate keys, missing keys, extra rows, and second rows for the same key are penalized. The last row for a key is the one scored.

## 4) Expected sample output

* Shared log stream: 10 sample input rows.
* Normalized span target: 10 expected sample output rows.

The detailed expected rows are listed only in Section 2.

## 5) Execution schedule

* Challenge drop: Monday 21 Dec 16:00 UTC.
* Code freeze: Sunday 27 Dec 16:00 UTC.
* Results post: at the freeze.
* Next drop: Monday 28 Dec 16:00 UTC.
* The stream contains 1,000,000 lines in order.
* Invocation: call `process(raw)` once for each line, then call `finalize()` after the last line.
* Runtime: Python 3.12, standard library only, with no network and no files.
* Memory budget: 512 MB.
* Runtime cap: 10 minutes for the full stream.
* Any exception ends the run, though rows already emitted still count.

Allowed imports are: `collections`, `csv`, `dataclasses`, `datetime`, `decimal`, `enum`, `functools`, `hashlib`, `html`, `itertools`, `json`, `math`, `re`, `string`, `time`, `typing`, `unicodedata`, and `zoneinfo`.
