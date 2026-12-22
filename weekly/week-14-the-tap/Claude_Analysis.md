# Week 14: The Tap: handler.py vs gold_submit.py

Score 0.8539 · Rank #2 of 9 (top 22%) · +150 points · Records recovered 914,656 of 930,444 · Work per record 4.5x median · Statements 447 · Scored 2026-12-20 `[measured]`

610 rows matched no record and cost 1,220 points `[measured]`.

A strong submission. Almost all remaining loss is in three columns: `user_id`, `event_time` and `event_name`.

Evidence tags: `[measured]` from the README, `[inferred]` from reading the code, `[estimate]` from a local test on synthetic data, `[not available]` not in the repo, `[untested]` proposed code that was not run.

## How this was tested

A synthetic collector log built from the README's conditions (3 seeds, about 40,500 lines each), with ground truth produced by the generator. "Cells" is the share of expected rows x 7 columns that are exactly right. Device waits are whole seconds, because the README does not say how fractions are rounded. The pixel line format and the value spellings are my assumptions.

| `[estimate]` | cells | event_name | event_time | user_id |
|---|---:|---:|---:|---:|
| your `handler.py` | 92.49% | 84.6% | 81.9% | 86.6% |
| gold | 95.98% | 93.3% | 85.2% | 93.4% |
| patched (1-5) | 99.96% | 100% | 100% | 99.7% |
| README, yours `[measured]` | | 83% | 80% | 79% |

`event_name` and `event_time` track the README closely. `user_id` does not (87% vs 79%), so part of that loss is not reproduced. The 99.96% is on data I wrote to match these conditions; do not expect it on the platform.

## Impact ranking

| # | Area | README evidence `[measured]` | Cells lost without the fix `[estimate]` | Gap vs gold |
|---|---|---|---:|---|
| 1 | Anonymous id, thousands marks, scientific notation in `user_id` | `user_id` wrong 180,437; 7.1% + 5.5% + 8.5% | 1.59 | gold lacks `$device:` |
| 2 | `queue_ms` ignored | `event_time` wrong 165,919; 15.0% of stream | 2.25 | gold misses it too |
| 3 | Tracking-plan event names | `event_name` missed 157,372; 14.6% of stream | 2.00 | gold handles some of the names |
| 4 | Pixel GET lines | 1.5% of stream, 0% recovered; 15,788 rows missed | 1.37 | gold ahead |
| 5 | 12-hour clock | 2.5% of stream, 69% recovered | 0.29 | gold ahead |

The sections below are in the same order. Gold scores higher on the platform (rank #1), but its exact figures are `[not available]`.

## 1. `user_id` that needs cleaning

**Your code** (L197-203 and L320): see Before.

**Gold code** (lines 600-607)
```python
    mf = _RE_FLOAT_INT.match(s)
    if mf:
        d = mf.group(1)
        return None if set(d) == {"0"} else d
    if _RE_GROUPED_INT.match(s):
        d = re.sub(r"[,\.\s\u00a0\u202f']", "", s)
        return None if set(d) == {"0"} else d
    if s.startswith("-") and _RE_SIMPLE_NUM.match(s):
```


**Example input**
```python
"user_id": "$device:6f1c..."   "user_id": "1,23,45,678"   "user_id": "1.2345678E7"
```


**Your behavior:** All three are kept as written. An install id counts as a signed-in user, so the row never gets the later sign-in, and it enters the device history.

**Gold behavior:** Cleans grouped and scientific numbers. Keeps `$device:...` as a user `[measured by calling it]`.

**Why it matters:** Wrong values spread to neighbouring rows through your sign-in matching.

**Before**
```python
def _norm_user(v):
    s = _text(v)
    if s is None or s.lower() in NO_USER:
        return None
    if _INT_DOT0_RE.fullmatch(s):                     # "123.0" came from a float
        s = s.split(".")[0]
    return s
```
```python
            user = _norm_user(fields.get("user_id"))
```

**After**
```python
    if s.lower().startswith("$device:"):               # anonymous id in the user field
        return None
    if _INT_DOT0_RE.fullmatch(s):                     # "123.0" came from a float
        s = s.split(".")[0]
    elif _SCI_RE.fullmatch(s):                         # "1.2345678E7" (Java float)
        s = str(int(round(float(s))))
    elif _GROUPED_RE.fullmatch(s):                     # "12,345,678" / "1,23,45,678"
        s = _NONDIGIT_RE.sub("", s)
    return s
```
```python
_SCI_RE = re.compile(r"\d(?:\.\d+)?[eE]\+?\d{1,2}")
_GROUPED_RE = re.compile(r"\d{1,3}(?:([,. '\u066c])\d{2,3})(?:\1\d{2,3})*")
_NONDIGIT_RE = re.compile(r"\D")


def _norm_user(v):
```
```python
            user = _norm_user(fields.get("user_id"))
            if user is not None and user.lower() == _norm_device(fields.get("device_id")):
                user = None                                    # install id used as identity
```

**How it works:** An id equal to the device id, or starting with `$device:`, means nobody is signed in. Formatted numbers are turned back into plain digits. Other text ids are left alone.

**Proof:** `user_id` 88.6% without, 99.7% with `[estimate]`.

## 2. The wait in `queue_ms`

**Your code** (L417-431): see Before.

**Gold code** (lines 1119-1122); it reads only `client_ts` and `sent_at`.
```python
    if cts_ep is not None and sat_ep is not None and not (cts_ep == 0.0 and sat_ep == 0.0):
        wait = sat_ep - cts_ep
        if not (0.0 <= wait <= _MAX_WAIT):
            ac, a_s = _parse_dmy_alt(cts_raw), _parse_dmy_alt(sat_raw)
```


**Example input**
```python
{"queue_ms": 5400000, "client_ts": 1796000000000, "received_at": "2026-12-01T10:00:00Z"}
```


**Your behavior:** No `sent_at`, so `event_time` is the collector time, 90 minutes late.

**Gold behavior:** Same as yours.

**Why it matters:** The wait is given directly. The wrong time also misorders the sign-in matching.

**Before**
```python
    def _epoch_of(self, fields):
        """Event time = collector time - wait on the device (sent_at - client_ts).
        Device clocks are arbitrary, but both stamps come from the same clock, so the
        difference is safe. No usable wait -> collector time."""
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
```

**After**
```python
    "queue_ms": ["queue_ms", "queuems"],
    "received_at": ["received_at",
```
```python
        q = _text(fields.get("queue_ms"))          # older SDKs send the wait itself (ms)
        if q is not None:
            try:
                wait = float(q) / 1000.0
            except ValueError:
                return recv
            if 0 <= wait <= MAX_WAIT:
                return math.floor(recv - wait)
        return recv

    def _hist_add
```

**How it works:** `queue_ms` is how long the event sat on the phone. Subtract it from the arrival time, as you already do with `sent_at - client_ts`. The new alias lets `normalize_line` keep the key.

**Proof:** `event_time` 85.2% without, 100% with `[estimate]`. 85% is also where the gold stops.

## 3. Tracking-plan event names

**Your code** (L187-194): see Before.

**Gold code** (lines 548-551)
```python
    norm = _RE_NON_ALNUM.sub("_", low).strip("_")
    code = _EVENT_NORM.get(norm)
    if code is not None:
        return code
```


**Example input**
```python
{"event": "Application Opened", ...}
```


**Your behavior:** `event_name` is null.

**Gold behavior:** Maps `Order Completed`, `Signed In` and `Screen Viewed`. It returns null for `Application Opened`, `Products Searched` and `Product Added` `[measured by calling it]`.

**Why it matters:** These are the same 8 events under other names.

**Before**
```python
def _norm_event(v):
    s = _text(v)
    if s is None:
        return None
    s = _SEP_RE.sub("_", _CAMEL_RE.sub("_", s).lower()).strip("_")
    if s in EVENT_NAMES:
        return s
    return EVENT_COMPACT.get(s.replace("_", ""))      # "signup" -> sign_up
```

**After**
```python
    s = s.replace("_", "")
    return EVENT_COMPACT.get(s) or PLAN_NAMES.get(s)   # "signup" / "Order Completed"
```
```python
PLATFORMS = {"ios", "android", "web"}
# tracking-plan names (older iOS releases), keyed without separators
PLAN_NAMES = {
    "applicationopened": "app_open", "appopened": "app_open",
    "screenviewed": "screen_view", "productssearched": "search",
    "productadded": "add_to_cart", "ordercompleted": "purchase",
    "signedup": "sign_up", "signedin": "sign_in", "signedout": "sign_out",
}
```

**How it works:** A second lookup table is tried after the normal match. Think of it as a phrase book: the old iOS app says "Order Completed", the table says that means `purchase`. Names outside the list still give null.

**Proof:** `event_name` 86.0% without, 100% with `[estimate]`. Turkish `SCREEN_VİEW` already works in your code.

## 4. Pixel GET lines

**Your code** (L501-594): see Before.

**Gold code** (lines 921-930)
```python
    ts_hint = m_ts.group(1) if m_ts else (m_iso.group(1) if (m_iso := _RE_LEAD_ISO.match(s)) else None)
    qs: str | None = None
    m_req = _RE_HTTP_REQ.search(s)
    if m_req and "?" in m_req.group(1):
        qs = m_req.group(1).split("?", 1)[1].split("#", 1)[0]
    elif m_url := _RE_PIXEL_URL.search(s):
        qs = m_url.group(1).split("#", 1)[0]
    elif "=" in s and "&" in s and not s.startswith("{") and " " not in s[:40]:
        qs = s.split("#", 1)[0]
    if not qs:
```


**Example input**
```python
2026-12-01T10:00:00Z GET /px.gif?event_id=...&event=search&device_id=... HTTP/1.1
```


**Your behavior:** The regex finds some pairs, but values stay percent-encoded and there is no `received_at`, so the line is dropped.

**Gold behavior:** Parses the query string and takes the log's timestamp as `received_at`.

**Why it matters:** The README shows 0% recovered.

**Before**
```python
        text = raw.strip().lstrip("\ufeff").strip()
        if not text:
            return None, False

        obj = None
        partial = False
```
```python
            # 4) last resort: pull key/value pairs out with a regex (also reads query strings)
            if obj is None:
                flat = {}
                for k, v in _KV_RE.findall(text):
                    c = LOOKUP.get(_NK_RE.sub("", k.lower()))
                    if c and c not in flat:
                        if v[:1] in "\"'":
                            q = v[0]
                            v = v[1:-1] if len(v) > 1 and v.endswith(q) else v[1:]
                        flat[c] = v
                return (flat or None), partial
```

**After**
```python
        # 0) pixel GET line: no JSON, percent-encoded query string
        if "{" not in text and "GET " in text and "?" in text:
            query = text.split("?", 1)[1].split(" ", 1)[0]
            flat = {}
            for k, v in parse_qsl(query):
                c = LOOKUP.get(_NK_RE.sub("", k.lower()))
                if c and c not in flat:
                    flat[c] = v
            stamp = _STAMP_RE.search(text.split("GET ", 1)[0])
            if stamp and "received_at" not in flat:
                flat["received_at"] = stamp.group(0)
            flat.setdefault("sdk", "web")
            return flat, False

        obj = None
        partial = False
        # 1)
```
```python
from datetime import datetime, timezone
from urllib.parse import parse_qsl
```
```python
_STAMP_RE = re.compile(r"\d{4}-\d{2}-\d{2}[T ]\d{2}:\d{2}:\d{2}(?:\.\d+)?(?:Z|[+-]\d{2}:?\d{2})?")
_WEB_HINTS = (
```

**How it works:** A line with `GET` and `?` but no `{` is read as a web address. `parse_qsl` decodes `%20` and `+`. The time in front of the line stands in for `received_at`, and the platform is web.

**Proof:** Without it every column sits at 98.6%; with it, all are 100% except `user_id` at 99.7% `[estimate]`. The real line format is not in the README, so check it against a sample.

## 5. 12-hour clock

**Your code** (L105-114): see Before.

**Gold code** (lines 324-333)
```python
def _apply_ampm(hh: int, ampm: str | None) -> int:
    if not ampm:
        return hh
    ap = ampm.lower().replace(".", "").replace(" ", "")
    if ap in ("pm", "午後", "下午", "오후", "nachm", "م") and hh < 12:
        return hh + 12
    if ap in ("am", "午前", "上午", "오전", "vorm", "ص") and hh == 12:
        return 0
    return hh
```


**Example input**
```python
"client_ts": "2026-12-01T1:43:45 PMZ"
```


**Your behavior:** The text does not parse, so the wait is lost and the collector time is used.

**Gold behavior:** Applies AM/PM.

**Why it matters:** 2.5% of the stream, 69% recovered.

**Before**
```python
_H24_RE = re.compile(r"^(\d{4}-\d{2}-\d{2}[T ])24(:\d{2}(?::\d{2})?.*)$")


def _iso_epoch(s):
    extra = 0
    m = _H24_RE.match(s)
    if m:                                   # midnight written as hour 24
        s, extra = m.group(1) + "00" + m.group(2), 86400
    r = _iso_epoch_core(s)
    return None if r is None else r + extra
```

**After**
```python
_H12_RE = re.compile(r"^(\d{4}-\d{2}-\d{2})[T ](\d{1,2})(:\d{2}:\d{2}(?:\.\d+)?)\s*([AaPp])\.?[Mm]\.?\s*(Z|[+-]\d{2}:?\d{2})?$")


def _iso_epoch(s):
    m = _H12_RE.match(s)
    if m:                                   # 12 hour clock: "1:43:45 PMZ"
        hour = int(m.group(2)) % 12 + (12 if m.group(4) in "Pp" else 0)
        zone = m.group(5) or "Z"
        s = "%sT%02d%s%s" % (m.group(1), hour, m.group(3), "+00:00" if zone == "Z" else zone)
    extra = 0
```

**How it works:** The hour is converted to 24-hour form before your normal parser runs: 1 PM becomes 13, 12 AM becomes 0.

**Proof:** `event_time` 98.1% without, 100% with `[estimate]`.

## Not compared

- **`device_id` wrong 2,415** `[measured]`: the gold's `_BAD_DEVICES` list has many more placeholder words than your `EMULATOR_IDS`. Copying it is `[untested]`.
- **Sign-in anchors:** the gold uses only `sign_in` and `sign_up` rows to name earlier events; you use every signed-in row. My synthetic data does not separate the two.
- **610 extra rows:** the cause was not reproduced.

## Recommended pattern

```python
def process(self, raw):
    fields = parse(raw)          # JSON, damaged JSON, or pixel query string
    user = clean_user(fields)    # None for anonymous, device id, placeholder
    wait = wait_of(fields)       # sent_at - client_ts, else queue_ms
    # emit now if complete; hold rows that wait for a sign-in

def finalize(self):
    # emit held rows once; never a key that process() already emitted
```

Habit for next week: for every row of the README's condition list, write one input line and check the output before submitting. 1, 2, 3 and 5 would each have shown up that way.
