# Week 14 — The Tap: Submission Analysis

**Challenge type:** Python streaming / event normalization  
**Scored submission:** handler.py  
**Reference:** gold_submit.py  
**Contract and measured results:** Week_14_DOC.md, README.md and the official Week 14 brief  
**Evaluation:** 0.8539 · rank #2 of 9 · +150 points · 914,656 / 930,444 records recovered  
**Work per record:** 4.5× median · **Statements:** 447

> This is a static comparison of the committed submission and reference implementation against the documented challenge contract and score report. I did not execute either implementation against the hidden dataset. A condition's recovery percentage is measured evaluator evidence; a code difference is a diagnosis or hypothesis unless the behavior follows directly from the code.

## 1. Executive summary

The submission is strong overall: it handles a broad range of JSON shapes, canonicalizes UUIDs, normalizes common event names and platforms, corrects device-clock drift using the client/send timestamp pair, deduplicates retries, and delays many anonymous events until a later sign-in can identify them.

The largest confirmed gap is **Pixel GET lines: 0% recovered**. The submitted parser is JSON-first and has no dedicated HTTP request/query-string parser or collector-log timestamp extraction. The reference includes a separate pixel parser that decodes query parameters and reads the HTTP access-log timestamp.

The most important correctness gaps visible in the submitted code are:

1. **Tracking-plan event aliases are missing.** The normalizer handles case and separators but only maps the eight canonical spellings/compact forms. It does not map semantic aliases such as Application Opened, Products Searched, Product Added, Order Completed or Signed In.
2. **Platform normalization is too narrow.** Native OS names such as iPhone OS/iPadOS are not explicitly mapped; the generic browser hint can classify strings containing “iphone” as web when SDK context is absent.
3. **User IDs are not fully canonicalized.** String scientific notation and locale-grouped numbers are retained as literal text, while the reference parses them into the same numeric ID.
4. **Timestamp parsing lacks 12-hour and some calendar handling.** The submitted parser has no AM/PM format in its format list and treats Japanese calendar year 0008 as year 0008 rather than Reiwa year 8. It does correctly handle epoch magnitudes and common ISO strings.
5. **Device placeholder rejection is incomplete.** Only a few invalid IDs are blocked; the reference rejects a much broader set of shared, withheld and synthetic identifiers.
6. **Anonymous user aliases are incomplete.** The challenge explicitly says some SDKs put the device ID or a $device-prefixed value in the user field before sign-in. The submitted _norm_user does not recognize those patterns.
7. **The 10-minute eager attribution can finalize identity too early.** An anonymous event is emitted as soon as a next sign-in within 600 seconds is already visible. A later-arriving earlier sign-in can still be valid within the seven-day delivery window. The reference uses a watermark with a safety horizon before flushing held events.
8. **The README describes a queue_ms condition, but the declared Week_14_DOC.md source schema does not include that field.** Neither checked implementation handles it. This is a discrepancy between the condition narrative and the formal source-field list, not a confirmed field-level contract requirement; investigate against the actual condition evidence before adding parser behavior.

The 4.5× median work-per-record figure is also worth addressing. The submitted history uses sorted per-device run lists and linear scans for next-user lookup; the reference uses binary search and a watermark-based flush. That is a plausible performance contributor, but the README does not identify a specific timeout or performance penalty, so it remains a complexity concern rather than a proven cause of score loss.

## 2. Measured result

### Overall

| Metric | Result |
|---|---:|
| Score | 0.8539 |
| Rank | #2 of 9 (top 22%) |
| Points | +150 |
| Records recovered | 914,656 / 930,444 |
| Work per record | 4.5× median |
| Statements | 447 |
| Rows matched to no output record | 610 |
| Penalty from unmatched rows | 1,220 points |

### Column accuracy

| Output column | Correct | Wrong | Missed |
|---|---:|---:|---:|
| user_id | 79% | 180,437 | 16,609 |
| event_time | 80% | 165,919 | 15,788 |
| event_name | 83% | 0 | 157,372 |
| device_id | 98% | 2,415 | 15,788 |
| event_id | 98% | 0 | 15,788 |
| platform | 98% | 0 | 15,788 |
| app_version | 98% | 0 | 15,788 |

Two patterns stand out:

- user_id and event_time are the main wrong-value columns. They need canonicalization and temporal attribution work, not merely more rows.
- event_name has 157,372 missed values but zero wrong values. This suggests many emitted rows have a null event_name where the source contained a recognized event alias. It is consistent with the narrow event-name map.

The same 15,788 missed values across most other columns indicate a set of expected rows was not emitted at all. The 610 rows explicitly reported as unmatched are a separate evaluator count; do not assume those counts are interchangeable.

### Condition-level measurements

| Condition | Share of stream | Recovered | README status |
|---|---:|---:|---|
| The OS under its own name | 30.5% | 78% | Needs work |
| Times in other units | 29.9% | 82% | Needs work |
| Build number glued on | 21.2% | 81% | Needs work |
| The wait in a key of its own | 15.0% | 75% | Needs work |
| Upper case ids | 39.1% | 90% | Handled |
| Names from a tracking plan | 14.6% | 75% | Needs work |
| The flag as text | 14.3% | 77% | Needs work |
| Names in Title Case | 19.4% | 88% | Handled |
| Names in other casings | 13.3% | 84% | Needs work |
| Key order changes | 30.0% | 92% | Handled |
| An id that is no id | 8.1% | 78% | Needs work |
| Times written as text | 10.3% | 84% | Needs work |
| An anonymous id as the user | 7.1% | 76% | Needs work |
| Pixel GET lines | 1.5% | 0% | Needs work |
| The user id as a float | 8.5% | 81% | Needs work |
| Only a build number | 7.9% | 79% | Needs work |
| The phone clock is off | 20.7% | 96% | Handled |
| Thousands marks in an id | 5.5% | 86% | Needs work |
| A 12 hour clock | 2.5% | 69% | Needs work |
| Collector bookkeeping fields | 10.0% | 92% | Handled |
| Named by a later sign in | 7.4% | 90% | Handled |
| navigator.platform on the web | 9.8% | 94% | Handled |
| No send time at all | 3.9% | 86% | Needs work |
| Sent hours or days late | 5.2% | 92% | Handled |
| Sent again by a retry | 3.0% | 91% | Handled |
| Names off the list | 4.3% | 93% | Handled |
| Numerals of another alphabet | 1.3% | 80% | Needs work |
| After someone signs out | 1.9% | 89% | Handled |
| Turkish i and I | 0.6% | 79% | Needs work |
| Clock reset in between | 3.6% | 96% | Handled |
| Year 2569 or year 0008 | 0.6% | 82% | Needs work |
| A UUID run together | 1.4% | 97% | Handled |
| A word where the user goes | 0.6% | 95% | Handled |
| Keys in camelCase | 2.5% | 100% | Handled |
| User id as a number | 15.7% | 100% | Handled |

The statuses above are transcribed from the README. They are not my estimate of code quality.

## 3. Impact-ranked findings

| Priority | Finding | Evidence / code location | Likely impact | Recommended change |
|---|---|---|---|---|
| P0 | Pixel GET transport is not parsed | handler.py: normalize_line; README reports 0% | Entire 1.5% condition lost; some rows may be missing | Add HTTP request-line, query-string and access-log timestamp parsing |
| P0 | Tracking-plan event aliases are not mapped | handler.py: _norm_event; gold: _EVENT_NORM | event_name misses; 75% recovery for tracking-plan names | Add semantic aliases before canonical event lookup |
| P1 | Platform aliases are incomplete | handler.py: _norm_platform; gold: _PLAT_NORM | Wrong platform for native OS labels / ambiguity with browser strings | Use explicit SDK-first platform map, then OS/browser fallback |
| P1 | Scientific and grouped user IDs remain text | handler.py: _norm_user; gold: _clean_user_id | High user_id wrong count; 81% float and 86% grouping conditions | Normalize exponent-form integers and locale-grouped digits |
| P1 | 12-hour and Japanese-era timestamps are not parsed | handler.py: _iso_epoch_core, _TIME_FORMATS; gold: _RE_ISO/_RE_DMY | event_time wrong for the 12-hour and year-0008 conditions | Add explicit AM/PM conversion and era-year normalization |
| P1 | Device invalid-ID list is too small | handler.py: EMULATOR_IDS, _norm_device | Invalid shared IDs become join keys | Expand placeholder/withheld ID rejection and test reserved values |
| P1 | Device ID can be mistaken for user ID | handler.py: _norm_user | Anonymous installs become fake users and cannot be reassigned | Detect device-prefixed and same-device user aliases before attribution |
| P1 | Anonymous event can be emitted before the late-data horizon closes | handler.py: EAGER_GAP, _process_line; gold: _FLUSH_SAFETY, _flush_settled | A later-arriving earlier sign-in cannot revise an emitted row | Defer final attribution until watermark exceeds the 7-day horizon |
| P1 | queue_ms is absent from both implementations | README condition; no queue_ms in handler.py or gold_submit.py | 75% recovery condition; shared reference gap | Add queue_ms / 1000 as an explicit wait fallback when documented fields are absent |
| P2 | Event parser has no dedicated nested-context or pixel fallback | handler.py: normalize_line; gold: _expand_dict, _extract_fields | Some older SDK envelope variants may be missed | Add explicit context/device/app/time extraction and batch expansion where supported |
| P2 | Per-device sign-in lookup is linear | handler.py: _next_run, _hist_add; gold: _bisect_left_ts | Potential CPU cost; 4.5× median work/record | Maintain sorted anchors and use binary search |
| P2 | Retry set stores only hash(event_id) | handler.py: done, partial; gold: _emitted | Theoretical hash collision can suppress a distinct event | Store the canonical UUID or its full 128-bit integer |
| P2 | Debug filtering uses only the explicit debug field | handler.py: _is_debug, ALIASES; gold: _is_debug | Development SDKs marked by env/version/SDK can leak into output | Read env/build metadata and detect dev/debug tags consistently |

## 4. Detailed findings

### 4.1 Pixel GET lines: confirmed zero-recovery gap

**Measured evidence:** the README reports Pixel GET lines as 1.5% of the stream and 0% recovered.

The submitted parser begins in normalize_line:

~~~python
# handler.py, lines 492–594 (excerpt)
for _ in range(3):
    try:
        obj = _DECODER.decode(text)
    except ValueError:
        obj = None
        break

if not isinstance(obj, dict):
    start, end = text.find("{"), text.rfind("}")
    if start != -1 and end > start:
        # try to decode an object embedded in the line
        ...
    if obj is None:
        # regex fallback for key/value text
        ...
~~~

The parser attempts JSON, an object embedded in a log line, and a key/value regex. It does not recognize an HTTP request target, decode URL query parameters, or extract the timestamp from a Common Log Format access-log prefix. A pixel request is not JSON; its event fields live in the URL.

The reference has a dedicated path:

- _try_pixel parses an HTTP request target or pixel URL.
- _parse_qs percent-decodes the query keys and values.
- _RE_HTTP_CLF_TS extracts the collector timestamp from the access-log line.
- _expand_dict marks the result as pixel transport so platform can resolve to web.

**Minimal example**

~~~text
203.0.113.8 - - [07/Dec/2026:13:00:56 +0000] "GET /pixel.gif?event_id=858fe7a484844539bea6ee5291ca4b00&event=app_open&user_id=29590216&device_id=4b9f26c53b5a4818900d646a495e81b6&client_ts=1796648426&sent_at=1796648456 HTTP/1.1" 200
~~~

The submitted parser has no explicit way to turn the bracketed access-log time into received_at. Even if its regex happens to find some query key/value pairs, the timestamp needed by _epoch_of is absent, so the row is dropped.

**Proposed change**

Add a transport-normalization step before JSON parsing:

~~~python
def parse_pixel_line(raw):
    request = HTTP_REQUEST_RE.search(raw)
    if not request:
        return None

    query = request.group(1).split("?", 1)[1].split("#", 1)[0]
    fields = parse_qs(query, keep_blank_values=True)

    received = HTTP_CLF_TIMESTAMP_RE.search(raw)
    if received and "received_at" not in fields:
        fields["received_at"] = parse_clf_timestamp(received.group(1))

    fields["__is_pixel__"] = True
    return {key: values[-1] for key, values in fields.items()}
~~~

This is a design sketch, not a drop-in replacement: use urllib.parse.parse_qs, decode only once, preserve blank values, and apply the same alias and validation rules as JSON records. A pixel transport should imply platform=web only when the record is actually identified as a pixel request.

**Expected behavior:** the URL fields become one event record, received_at comes from the HTTP log timestamp, event_time uses the same wait correction, and the output platform is web.

### 4.2 Tracking-plan event names: normalization is not semantic mapping

**Current implementation — handler.py:187–195**

~~~python
def _norm_event(v):
    s = _text(v)
    if s is None:
        return None
    s = _SEP_RE.sub("_", _CAMEL_RE.sub("_", s).lower()).strip("_")
    if s in EVENT_NAMES:
        return s
    return EVENT_COMPACT.get(s.replace("_", ""))
~~~

This handles case, separators and compact forms such as signup. It does not translate the old iOS tracking-plan vocabulary into the canonical event set.

Examples from the README:

| Source name | Current normalizer | Expected |
|---|---|---|
| Application Opened | application_opened → null | app_open |
| Products Searched | products_searched → null | search |
| Product Added | product_added → null | add_to_cart |
| Order Completed | order_completed → null | purchase |
| Signed In | signed_in → null | sign_in |

The reference uses _EVENT_NORM to map these aliases and additional forms. The README reports 75% recovery for this condition, and event_name has 157,372 missed cells with zero wrong cells. Those two measurements are consistent with rows being emitted while their event_name remains null.

**Proposed change**

~~~python
EVENT_ALIASES = {
    "application_opened": "app_open",
    "products_searched": "search",
    "product_added": "add_to_cart",
    "order_completed": "purchase",
    "signed_in": "sign_in",
    "signed_up": "sign_up",
    "signed_out": "sign_out",
}

def _norm_event(v):
    s = _text(v)
    if s is None:
        return None
    s = _fold_lower(s)
    s = _SEP_RE.sub("_", _CAMEL_RE.sub("_", s)).strip("_")
    if s in EVENT_ALIASES:
        return EVENT_ALIASES[s]
    if s in EVENT_NAMES:
        return s
    return EVENT_COMPACT.get(s.replace("_", ""))
~~~

Keep unknown event names as null event_name, but do not discard their event rows. Add aliases only when the brief or source evidence supports them.

### 4.3 Platform labels: distinguish native OS from web browser identity

**Current implementation — handler.py:219–237**

~~~python
def _norm_platform(pair):
    sdk, plat = pair
    s = _text(sdk)
    if s:
        m = _SDK_RE.match(s.lower())
        if m:
            return "web" if m.group(1) in ("js", "javascript", "browser") else m.group(1)
    p = _text(plat)
    if p is None:
        return None
    p = p.lower()
    if p in PLATFORMS:
        return p
    m = _OS_RE.match(p)
    if m:
        return m.group(1)
    if any(h in p for h in _WEB_HINTS):
        return "web"
    return None
~~~

The explicit platform set is only ios/android/web. The browser-hint fallback includes iphone, mac, linux and win. That is useful for navigator.platform on the web, but it is ambiguous when the SDK is missing or not recognized: iPhone OS can be treated as web because it contains iphone.

The reference uses an explicit map for iPhone, iPad, iPadOS, iPhone OS, Android OS and browser/platform labels. It also gives a recognized SDK prefix priority.

**Proposed change**

~~~python
PLATFORM_ALIASES = {
    "ios": "ios", "iphone": "ios", "iphone os": "ios",
    "iphoneos": "ios", "ipad": "ios", "ipados": "ios",
    "android": "android", "android os": "android",
    "aos": "android", "droid": "android",
    "web": "web", "browser": "web", "javascript": "web",
    "macintel": "web", "win32": "web", "win64": "web",
    "linux": "web", "linux armv8l": "web",
}

def _norm_platform(pair):
    sdk, plat = pair
    sdk_name = _normalize_sdk_prefix(sdk)
    if sdk_name in {"ios", "android", "web"}:
        return sdk_name
    return PLATFORM_ALIASES.get(_fold_lower(_text(plat) or ""))
~~~

The SDK is authoritative when it clearly identifies the emitting app. Browser machine strings should be interpreted as web only when the event is from the web SDK or the brief's navigator.platform path.

### 4.4 User IDs: scientific notation and locale grouping

**Current implementation — handler.py:197–203**

~~~python
def _norm_user(v):
    s = _text(v)
    if s is None or s.lower() in NO_USER:
        return None
    if _INT_DOT0_RE.fullmatch(s):
        s = s.split(".")[0]
    return s
~~~

_numeric_ values are mostly handled because _text converts integral Python floats to integer strings. The failure is string-formatted numeric data:

- "1.2345678E7" remains text instead of "12345678".
- "12,345,678" remains text instead of "12345678".
- German, French and Indian grouping marks can create the same mismatch.
- Arabic-Indic digits are partly handled by _text, but Arabic grouping/decimal marks are not normalized with the same explicit rules as the reference.

The reference _clean_user_id handles integral scientific notation, grouped integer strings and localized digits. This matches the README conditions: user ID as a float recovered 81%; thousands marks recovered 86%; user_id is only 79% correct overall.

**Proposed change**

~~~python
def _norm_user(v):
    s = _text(v)
    if s is None:
        return None
    s = _ascii_digits(s).strip()
    if s.lower() in NO_USER:
        return None

    if _RE_GROUPED_INT.fullmatch(s):
        s = re.sub(r"[,\.\s\u00a0\u202f']", "", s)
    elif _RE_SIMPLE_NUM.fullmatch(s) and "e" in s.lower():
        number = float(s)
        if not math.isfinite(number) or number <= 0 or number != int(number):
            return None
        s = str(int(number))
    elif _INT_DOT0_RE.fullmatch(s):
        s = s.split(".")[0]

    return None if s in {"0", "-1"} else s
~~~

Use a digits-only guard and preserve legitimate alphanumeric IDs. Do not blindly strip punctuation from all user identifiers.

### 4.5 Timestamp parsing: AM/PM and calendar-year normalization

**Current implementation — handler.py:108–140**

~~~python
def _iso_epoch_core(s):
    dt = None
    try:
        dt = datetime.fromisoformat(s)
    except ValueError:
        for fmt in _TIME_FORMATS:
            try:
                dt = datetime.strptime(s, fmt)
                break
            except ValueError:
                continue
    if dt is None:
        return None
    if dt.year > 2200:
        try:
            dt = dt.replace(year=dt.year - 543)
        except ValueError:
            return None
    if dt.tzinfo is None:
        dt = dt.replace(tzinfo=timezone.utc)
    return dt.timestamp()
~~~

The custom format list does not include an AM/PM format. A value such as 1:43:45 PM is therefore not safely parsed. The year adjustment handles Buddhist year 2569 by subtracting 543, but it does not interpret Japanese year 0008 as Reiwa 8 (2026). The reference parser explicitly handles AM/PM markers and era/calendar prefixes.

The README reports 69% recovery for the 12-hour condition and 82% for year 2569 or year 0008. This is consistent with the missing format/calendar branches.

**Proposed change**

~~~python
def normalize_calendar_year(year, era=None):
    if era in {"R", "令和"}:
        return year + 2018
    if era in {"BE", "พ.ศ."}:
        return year - 543
    if year >= 2500:
        return year - 543
    if year <= 15 and len(str(year)) == 4:
        return year + 2018
    return year

def normalize_hour(hour, meridiem):
    if meridiem == "AM" and hour == 12:
        return 0
    if meridiem == "PM" and hour < 12:
        return hour + 12
    return hour
~~~

This illustrates the two missing rules. A production parser must first identify the exact date/time format, preserve timezone offsets, validate calendar dates, and only apply an era conversion when the input contract identifies that calendar. Do not treat every four-digit year 0001–0015 as Reiwa unless the source format or locale establishes that calendar.

### 4.6 The standalone queue_ms wait is a shared gap in the checked implementations

The README says some older mobile releases did not stamp sent_at. Instead they supplied queue_ms, the time an event spent in the offline queue. The event happened queue_ms before the collector received it.

The submitted _epoch_of only reads client_ts and sent_at:

~~~python
def _epoch_of(self, fields):
    recv = _epoch(fields.get("received_at"))
    if recv is None:
        return None
    recv = math.floor(recv)
    c = _epoch(fields.get("client_ts"))
    s = _epoch(fields.get("sent_at"))
    if c is not None and s is not None:
        wait = s - c
        if 0 <= wait <= MAX_WAIT:
            return math.floor(recv - wait)
    return recv
~~~

The reference _compute_time also accepts received, client and sent timestamps, but neither file contains queue_ms. This is not a submission-vs-reference difference. The README's condition narrative says older mobile releases supplied queue_ms, while the declared source fields in Week_14_DOC.md omit it. The 75% recovery for this condition makes the discrepancy important to investigate, but it should not be described as part of the formal input schema until reconciled.

**Proposed contract fallback**

~~~python
queue_ms = _number(fields.get("queue_ms"))
if queue_ms is not None and 0 <= queue_ms <= MAX_WAIT * 1000:
    return math.floor(received_at - queue_ms / 1000)
~~~

Apply this only if the queue_ms field is confirmed in the condition's actual input records or an authoritative source specification, and the client_ts/sent_at pair is unavailable or invalid. Confirm the unit and reject negative or over-seven-day waits. Add a fixture where received_at is known and queue_ms is 30,000; expected event_time is 30 seconds earlier.

### 4.7 Device placeholders: the rejection list is too short

**Current implementation — handler.py:206–216**

~~~python
EMULATOR_IDS = {"9774d56d682e549c", "unknown", "000000000000000"}

def _norm_device(v):
    s = _text(v)
    if s is None:
        return None
    s = s.lower().replace("urn:uuid:", "").strip("{}() ")
    if len(s) < 8 or s in EMULATOR_IDS:
        return None
    bare = s.replace("-", "")
    if not bare.strip("0") or len(set(bare)) == 1:
        return None
    return s
~~~

The code rejects all-zero IDs and a few placeholders. The reference also rejects common withheld/limited-tracking markers, all-zero UUIDs, known test UUIDs, anonymous/guest/default/simulator/emulator values and other words that cannot identify one install.

A string such as "anonymous" or "simulator" is long enough to pass the current length check and is not in EMULATOR_IDS. It can then become a shared device key and incorrectly connect unrelated anonymous events.

**Proposed change:** use a curated invalid-device set derived from the contract and observed source values, normalize prefixes and separators first, then reject all-zero/uniform IDs and known shared placeholders. Keep the raw value for diagnosis if the interface allows it; the output device_id should be null for an unusable ID.

### 4.8 A device ID in user_id is not a user identity

The README explicitly describes SDKs that place the install/device ID, or a "$device:"-prefixed value, in the user field before authentication. The current _norm_user only checks NO_USER and the simple numeric .0 form. It does not detect either form.

That means an anonymous event can be emitted with the install ID as user_id instead of being held for the next sign-in. This defeats the purpose of the per-device pending-event logic.

The reference _clean_user_id also does not visibly contain a "$device:" or device-equality check, so treat this as a contract-level issue that must be tested independently rather than claiming the reference solves it.

**Proposed normalization rule**

~~~python
def normalize_anonymous_user(raw_user, raw_device):
    user = _norm_user(raw_user)
    device = _norm_device(raw_device)
    if user is None:
        return None
    low = user.lower()
    if low.startswith("$device:"):
        return None
    if device is not None and _norm_device(user) == device:
        return None
    return user
~~~

Do not null a legitimate user ID merely because it resembles a device ID. Apply the equality check only after both identifiers are normalized and the contract confirms this alias pattern.

### 4.9 Eager attribution can be premature when sign-ins arrive out of order

The submission sets EAGER_GAP to 600 seconds. In _process_line, an anonymous event is immediately emitted when a known next sign-in is within ten minutes:

~~~python
run = self._next_run(dev, epoch)
if run is not None and run[0] - epoch <= EAGER_GAP:
    return [self._row((epoch, eid, name, plat, ver), run[2], dev)]
~~~

The challenge allows an event to remain offline for up to seven days. A sign-in event with an earlier event_time can therefore arrive after the anonymous event and after the ten-minute sign-in already observed. Once the row is in done and emitted, the new earlier sign-in cannot correct its user_id.

**Example**

| Arrival order | Event time | Event |
|---:|---|---|
| 1 | 10:00 | Anonymous screen_view on device D |
| 2 | 10:05 | sign_in as user A |
| 3 | 09:58 | Late-arriving sign_in as user B |

At arrival 2, the current code sees a sign-in five minutes after the anonymous event and emits user A. After arrival 3, the correct next sign-in by event time is user B. The row has already been finalized.

The reference instead defines _FLUSH_SAFETY as the seven-day maximum wait plus one hour, tracks a receive-time watermark, and only releases held rows when the next sign-in is older than the safe cutoff.

**Proposed change:** remove eager finalization based only on a ten-minute gap. Keep anonymous rows pending until the event-time attribution is stable relative to the seven-day late-arrival horizon. Use a monotonic receive-time watermark with a safety margin; if the stream contract does not provide a reliable watermark, defer unresolved rows to finalize. A short time gap is not proof that no earlier sign-in can still arrive.

### 4.10 Parser coverage: nested context, batches and metadata

The submitted normalize_line handles JSON, double-encoded JSON, a dict embedded in log text, regex key/value fallback, and nested dictionaries up to five levels. It also skips containers including meta and batch.

The reference has explicit handling for:
- arrays and batches under events, batch, records or messages;
- query-string/pixel transport;
- context.device.id and context.os;
- context.app.version and context.library;
- timing/timestamps objects;
- metadata/header fields such as event ID, SDK and timestamps.

The official brief says the collector writes one JSON line per event, so batch expansion is not proven to be a required scored case. However, the submitted parser's generic flattening can miss fields that live under context or metadata, especially because meta is in SKIP_CONTAINERS. Add explicit extraction only for envelope shapes supported by the brief or observed in the source. Do not flatten collector bookkeeping into event fields indiscriminately.

### 4.11 Event-ID deduplication: retain the full canonical key

The submitted Handler stores hash(eid) in done and uses the hash as the key in partial. This is compact, but Python hashes are not unique identifiers. Two distinct UUID strings can theoretically collide and one event could be treated as a retry of the other.

The reference converts the UUID to its full 128-bit integer and stores that integer in _emitted. Use the normalized UUID string or its 128-bit integer as the set key. The memory difference is unlikely to dominate this task, while the identity guarantee is stronger.

### 4.12 Streaming-state performance

The README reports 4.5× median work per record. It does not report a timeout, OOM or exact runtime failure, so this section is a performance hypothesis, not a proven evaluator cause.

The submitted _hist_add inserts into a per-device sorted list, and _next_run scans that list from the beginning. For a shared tablet with many sign-in runs, repeated pending-event lookups can approach O(A × R), where A is held anonymous events and R is sign-in runs for that device. Inserting out-of-order sign-ins can also shift a list.

The reference appends sign-in anchors, marks a device dirty when out-of-order timestamps appear, sorts only when needed, and uses bisect_left for O(log R) lookup. It also periodically flushes settled held events after a watermark passes the safe late-arrival horizon.

**Recommended optimization**
- Keep the per-device sign-in anchors sorted or lazily sort them after out-of-order insertion.
- Use binary search for the first sign-in at or after an event timestamp.
- Use a safe watermark to release rows only when late data can no longer change their identity.
- Keep event IDs as full stable keys.
- Measure peak pending rows and sign-in anchors on the full stream; do not discard state merely to reduce memory if a later sign-in can still change the correct user.

## 5. What is already working well

These behaviors should be preserved:

- **Common epoch units:** _epoch distinguishes seconds, milliseconds, microseconds and nanoseconds by magnitude.
- **Device clock correction:** _epoch_of uses sent_at - client_ts and subtracts that wait from received_at. The README reports 96% recovery for a phone clock being off.
- **Fallback when send time is absent or unusable:** the submission falls back to received_at. This is directionally correct for no-send-time and clock-reset conditions.
- **UUID canonicalization:** _norm_event_id lowercases UUIDs and accepts a compact 32-hex form. The README reports 97% for a UUID run together and 90% for uppercase IDs.
- **Common event casing:** _norm_event handles canonical values, Title Case and compact spellings; the README reports 88% for Title Case and 100% for camelCase keys.
- **Common platform detection:** SDK prefixes and browser hints achieve 94% for navigator.platform on the web.
- **Retry idempotency:** done prevents a repeated event ID from being emitted twice in the normal case; retry recovery is 91%.
- **Later sign-in attribution:** pend_dev and hist defer many anonymous events until a later sign-in; recovery is 90%.
- **Shared-device behavior:** the history uses the next sign-in rather than blindly reusing the last user; after-sign-out recovery is 89%.
- **Partial-line recovery:** the parser attempts to retain truncated records and merge a later continuation or full copy. This is a useful defensive behavior.
- **Output schema:** _row emits exactly the seven target fields and formats event_time as UTC.

## 6. Validation scenarios

These are proposed tests derived from the brief and README. They were not run against the hidden evaluator.

| Validation Scenario | Test Input | Expected Result |
|---|---|---|
| Pixel request | GET /pixel.gif with percent-encoded event_id, event, user_id, device_id and a CLF receive timestamp | One web event row; decoded fields; event_time reconstructed from receive time and wait |
| Pixel missing optional field | Same request without app_version | Row remains; app_version is null |
| Tracking-plan event | Application Opened | event_name = app_open |
| Tracking-plan purchase | Order Completed | event_name = purchase |
| Title Case | Screen View | event_name = screen_view |
| Turkish casing | SCREEN_VİEW | event_name = screen_view |
| iPhone OS native | SDK iOS; platform iPhone OS | platform = ios |
| navigator.platform | SDK web; platform MacIntel | platform = web |
| Grouped user ID | user_id = 12,345,678 | user_id = 12345678 |
| Scientific user ID | user_id = "1.2345678E7" | user_id = 12345678 |
| Numeric user ID | user_id = 12345678.0 | user_id = 12345678 |
| Anonymous device alias | user_id = "$device:4b9f..."; device_id = 4b9f... | user_id held as anonymous until next sign-in |
| Placeholder device | device_id = simulator or all-zero UUID | device_id = null |
| 12-hour timestamp | 1:43:45 PM | 13:43:45 UTC after date/timezone normalization |
| Japanese calendar year | 0008-12-07 in an explicitly Reiwa-formatted field | Gregorian year 2026 |
| Queue wait | received_at 13:00:56Z; queue_ms 30000 | event_time = 13:00:26Z |
| Late earlier sign-in | Anonymous event 10:00; sign_in A at 10:05; late sign_in B at 09:58 | Anonymous event resolves to B, not A |
| Retry | Same canonical event ID delivered twice with reordered JSON keys | One output row |
| Different event IDs | Two distinct UUIDs with same other values | Two output rows |
| Sign-out on shared device | User A signs out; anonymous event; user B signs in | No event after sign-out is assigned to A |
| Clock reset | client_ts/sent_at difference negative or over seven days | Fall back to collector receive time |
| No send time | received_at exists; sent_at missing and queue_ms absent | event_time uses received_at |
| Build number only | app_version = 2041 | app_version = null |
| Build appended to release | app_version = 3.4.1 (2041) | app_version = 3.4.1 |
| Off-list event | event = tutorial_step_completed | Row retained; event_name = null |
| Key order | Same JSON fields in two different orders | Same normalized output |
| CamelCase keys | eventId, userId, clientTs, received_at | Same canonical output as snake_case keys |

## 7. Recommended repair order

1. Add the pixel GET parser and CLF receive-time extraction. It is the clearest measured zero-recovery condition.
2. Add semantic event aliases from the tracking plan.
3. Normalize user IDs from scientific notation and locale-grouped values.
4. Make platform mapping explicit and SDK-first.
5. Add 12-hour and era-aware timestamp parsing.
6. Expand invalid device-ID rejection and detect device-prefixed anonymous user IDs.
7. Replace the 600-second eager assignment with a watermark-safe attribution rule.
8. Resolve the queue_ms contract gap with a dedicated fallback and test.
9. Optimize per-device sign-in lookup with binary search; measure state and CPU.
10. Use full canonical event IDs as deduplication keys and extend parser coverage for documented nested envelopes.

## 8. Reusable lessons

- A JSON parser is not a transport parser. Pixel requests, access logs and JSON records need explicit ingestion paths that converge on one canonical event representation.
- Lowercasing is not semantic normalization. Event names require an alias dictionary, and locale-sensitive characters require deliberate Unicode folding.
- A device ID and a user ID are different identity domains. A device-shaped value in user_id must not be treated as a signed-in account.
- Event time and arrival time are different clocks. Use the device-side wait to correct drift, but wait for the late-arrival horizon before finalizing state that a later record can change.
- Null is safer than a fabricated value. A build number is not an app release; a placeholder is not a device; an unknown event name should not be silently mapped to a different action.
- A reference solution is evidence, not an infallible specification. The README describes queue_ms, but the declared Week_14_DOC.md source schema omits it and both checked implementations ignore it; reconcile the condition narrative with the actual source shape before treating it as a formal contract field.

---

**Review limitation:** the score and condition measurements above come from the committed Week 14 README. Code comparisons come from the repository's handler.py and gold_submit.py. No hidden records, evaluator internals, runtime logs or hidden-grader executions were available.
