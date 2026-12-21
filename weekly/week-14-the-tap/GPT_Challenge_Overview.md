# Week 14 — The Tap: Challenge Overview

> A conceptual learning guide to the official Week 14 brief. Measured submission results and code-specific diagnosis belong in GPT_Analysis.md. The official challenge brief is the source of truth; README.md records the scored result and the condition inventory.

## 1. Problem statement and output grain

The company operates an app on iOS, Android and the web. Each app emits behavioral events, and a collector writes one JSON line per event. Analytics needs one clean output row for every valid event so it can count users and measure sign-ups, searches, purchases and other product activity.

The target grain is **one row per unique event_id**. The output schema has seven columns:

| Column | Type | Meaning |
|---|---|---|
| event_id | TEXT · key | Canonical event identifier; retries must not create duplicate rows |
| event_name | TEXT | Canonical event name, or null when the source does not identify a supported name |
| event_time | TIMESTAMP | Best reconstructed time at which the event happened |
| user_id | TEXT | Signed-in user, including identity resolved from a later sign-in on the same device |
| device_id | TEXT | Valid install/device identifier; unusable placeholders become null |
| platform | TEXT | Canonical platform: ios, android or web |
| app_version | TEXT | Human-facing release version, not a store build number |

The official brief says the collector receives **1,000,000 messages**. Every output cell is scored independently. A valid row with a null value can score better than a plausible but wrong value, so normalization must not invent identity, platform, version or event time.

## 2. Input stream and record shape

The source is a collector log, not a relational table with a documented table name. It contains one JSON line per event. The official brief describes three app surfaces:

- iOS app events, including older SDK releases.
- Android app events, including older SDK releases.
- Web app events, including a fallback one-pixel image request when scripts are blocked.

The complete ten-record sample input and expected output are transcribed in [Week_14_DOC.md](./Week_14_DOC.md). The first record is shown here as a worked example:

~~~json
{
  "event_id": "858FE7A4-8484-4539-BEA6-EE5291CA4B00",
  "event": "app_open",
  "user_id": "29590216",
  "device_id": "4B9F26C5-3B5A-4818-900D-646A495E81B6",
  "platform": "ios",
  "app_version": "3.5.0",
  "sdk": "ios/4.2.0",
  "debug": false,
  "client_ts": 1796648426,
  "sent_at": 1796648456,
  "received_at": "2026-12-07T13:00:56Z"
}
~~~

For this record, the device-side wait is 30 seconds (sent_at minus client_ts). Subtracting that wait from the collector timestamp gives the event time 2026-12-07T13:00:26Z. The event ID is canonicalized to lowercase; the remaining values already match the output contract.

The repository's `Week_14_DOC.md` now contains all ten sample input records and their ten expected target rows. Use that file as the local, line-by-line sample reference; this overview keeps one worked example to avoid duplicating the full sample tables.

## 3. Field normalization and event semantics

### Event identity

- Normalize UUID casing.
- Normalize UUIDs that have their hyphens removed.
- Use event_id as the unique event key.
- A retry is another delivery of the same event, not a new user action. Keep one output row.

### Event names

The canonical event vocabulary contains eight events:

| Canonical event | Examples of source spellings |
|---|---|
| app_open | App Open, AppOpen, Application Opened |
| screen_view | Screen View, screenView, SCREEN_VIEW |
| search | Search, Searched, Search Query |
| sign_up | Sign Up, SignUp, Registered, Account Created |
| sign_in | Sign In, SignIn, Logged In, Signed In |
| sign_out | Sign Out, SignOut, Logout, Signed Out |
| add_to_cart | Add To Cart, AddToCart, Product Added |
| purchase | Purchase, Purchased, Order Completed |

Unknown event names can still represent real events. Do not drop the event row merely because the event name is outside the eight canonical values; return a null event_name when no supported mapping exists.

### User identity

An event with no user belongs to whoever signs in next on its device. This allows events created before authentication to be associated with the account that later identifies the visit. It does not mean that the device's previous user should be carried forward after sign-out.

Treat null-like values, anonymous markers, install IDs and device-prefixed identifiers as non-user identities. Normalize numeric IDs consistently: 12345678, 12345678.0 and 1.2345678E7 can represent the same user ID. Locale-formatted thousands separators must not become part of the identifier.

### Device identity

A device ID must distinguish one install. All-zero advertising IDs, placeholders, withheld identifiers and words such as unknown are not valid device identities. iOS may supply an advertising ID; the web app may supply browser/platform information. Normalize UUID casing and formatting, but do not convert a shared placeholder into a real device.

### Platform and app version

The final platform vocabulary is ios, android and web. The OS name is not always the app platform: an older web SDK may report MacIntel, Win32, Linux armv8l or iPhone through navigator.platform. Use the SDK/source context to distinguish the web app from a native app.

App version is the release users recognize, such as 3.4.1. Some SDKs append a build number, use a v prefix, or send only the build number. Extract the release version when present; a build number alone does not identify a release and should remain null.

## 4. Event-time reconstruction

The device clock may be minutes, hours or years wrong. When both client_ts and sent_at are usable, their difference is the time the event spent queued on the device. The clock error cancels because both readings came from the same device clock:

~~~text
device_wait = sent_at - client_ts
event_time  = received_at - device_wait
~~~

The SDK may keep an event offline for up to seven days. Late uploads are therefore expected, and the stream can arrive out of event-time order. If no usable send-time pair exists, the collector timestamp is the safe fallback described by the brief.

The input can express time as epoch seconds, milliseconds, microseconds or nanoseconds, ISO text, locale-formatted text, 12-hour text, or calendar-specific years. Parse values into one UTC timeline before ordering or assigning user identity. The README's hidden-condition inventory separately describes `queue_ms` as a standalone wait field, but `Week_14_DOC.md` does not list it among the documented source fields. Treat this as a discrepancy between the condition narrative and the declared input schema, not as an established field in the formal source contract.

## 5. Exclusions and collector artifacts

- **Development builds:** their events are not user activity and must produce no output row. The debug flag can arrive as a boolean, number or text; environment, SDK and version tags may provide additional evidence.
- **Pixel GET requests:** with scripts blocked, the web app sends event fields in a one-pixel image URL. The collector records an HTTP request line rather than a JSON object. Query parameters must be decoded, and the HTTP log timestamp can supply the collector receive time.
- **Collector bookkeeping:** fields such as ip_country, collector identity and batch/upload metadata describe transport, not the event's analytics dimensions. Ignore them as output fields.
- **Retries:** a repeated delivery with the same event ID must not create a second output row.
- **Late uploads:** an event can arrive hours or days after it happened. The seven-day SDK buffer is the event-time correction horizon, not a reason to discard it.

## 6. Why the challenge is difficult

The problem combines parsing, normalization and stateful identity reconstruction:

1. The same logical field has different names, casing, types and nesting across SDK generations.
2. Event names need semantic aliases, not only lowercase conversion.
3. Device and user identifiers can be placeholders, locale-formatted values or aliases of one another.
4. Device timestamps cannot be trusted by themselves; the device-side queue wait is used to correct them against collector time.
5. A later sign-in can resolve earlier anonymous events, while a shared device must not leak one user's identity into another user's activity.
6. At-least-once delivery requires idempotency by event ID.
7. Pixel requests are a different transport format and require HTTP/query-string parsing.

## 7. Scoring and runtime facts

| Measure | Official README result |
|---|---:|
| Score | 0.8539 |
| Rank | #2 of 9 · top 22% |
| Points | +150 |
| Records recovered | 914,656 / 930,444 |
| Work per record | 4.5× median |
| Statements | 447 |
| Rows with no matching record | 610 |
| Penalty from those unmatched rows | 1,220 points |

Scoring is cell-based: +1 for a correct value (including a correct null), 0 for null where the source held a value, −1 for a wrong value, and −2 for an extra row or duplicate key. The last row for an event key is the one scored. Silent corruption is more expensive than a missing value.

## 8. Learning path

1. Normalize a canonical JSON event and verify all seven output columns.
2. Add upper-case and hyphenless UUIDs; verify one stable event key.
3. Normalize all eight event names from canonical, Title Case, camelCase, uppercase and tracking-plan aliases.
4. Parse epoch seconds, milliseconds, microseconds, nanoseconds, ISO text, 12-hour text and localized digits into UTC.
5. Reconstruct event time from collector receive time minus device queue wait; test negative, missing and over-seven-day waits.
6. Hold an anonymous event until a later sign-in resolves it; test a late-arriving earlier sign-in.
7. Simulate sign-out on a shared tablet and verify that the previous user is not carried forward.
8. Parse a pixel GET request and compare its decoded fields with the equivalent JSON event.
9. Replay the same event ID and confirm exactly one output row.
10. Run the stream at full scale and inspect state growth, not just per-record CPU time.

## 9. References and provenance

- [Week_14_DOC.md](./Week_14_DOC.md) — repository's complete transcription of the source contract, all ten sample inputs, all ten expected rows, execution model and scoring rules.
- [Official Week 14 challenge page](https://datadriven.io/community/week-14) — original challenge publication.
- [Week 14 README](./README.md) — score, column accuracy, condition inventory and explanations of the hidden data conditions.
- [handler.py](./handler.py) — the submitted implementation that was scored.
- [gold_submit.py](./gold_submit.py) — reference implementation for comparison.

`Week_14_DOC.md` is now present and supplies the full ten-record sample set. The overview uses it as the local contract/sample reference and keeps the README separate as the source for scored condition measurements.
