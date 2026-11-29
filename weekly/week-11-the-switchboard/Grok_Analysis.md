# Week 11 – The Switchboard: handler.py vs gold_submit.py

**Your score:** 0.8485 (#5 of 8, top 62%)  
**Your file:** `handler.py`  
**Top-1 file:** `gold_submit.py`

This note compares your submission to the top solution. Sections are ordered by **impact** (biggest score gaps first). Each section uses a vertical layout so you can read example → your behavior → gold behavior without scanning a wide table.

Column correctness is strongest on `call_id` (98 %) and `caller` (90 %); the largest gaps sit on `callee` (85 %), `outcome` (87 %), `connected_at` (88 %) and `talk_s` (88 %). The high-cost stream conditions that are still “no” in the README map cleanly onto the gaps below.

---

## Impact ranking (fix these first)

| Priority | Area | Why it moves the score |
|----------|------|------------------------|
| 1 | Strict `record_type == "MOC"` | Gold accepts a large alias set (`mocallrecord`, `mobileOriginatedCall`, direction=out, etc.). Your filter drops those rows → missed `call_id` / caller / callee. |
| 2 | Phone normalisation (10-digit, SIP/tel, F filler, (0), extension, rn=) | Dominant cost on `callee` and a large part of `caller`. Gold’s `_phone` handles all of them. |
| 3 | Local-offset / YYMMDDhhmmss timestamps | 17.9 % of stream is “local time with an offset”; your parser recovers only a subset → wrong or missing `connected_at` and `talk_s`. |
| 4 | Cause-as-text + named Q.850 | 18.4 % of stream. Gold maps `USER_BUSY` → 17, `NORMAL_CLEARING` → 16, etc.; your numeric-only path leaves outcome wrong. |
| 5 | Long-call multi-part aggregation | 18.3 % of stream. Gold keeps earliest connect + latest release per `call_id`; a single-part view under-counts talk or drops the row. |
| 6 | Only-billsec / zero connect time | 6 % + 10 %. Connect = release − billsec; a zero/epoch connect must not become a 56-year talk. |

---

## 1. Strict record_type filter

### Your current code (before)

```python
def _make_entry(src, full):
    rt = src.get("record_type")
    if not isinstance(rt, str) or rt.strip().upper() != "MOC":
        return None
    ...
```

### Proposed change (after)

```python
# Accept the full MOC alias set (and direction / wrapper implications)
_MOC = frozenset((
    "moc", "mo", "mocall", "mocallrecord", "mobileoriginated",
    "mobileoriginatedcall", "originating", "originated",
    "outbound", "outgoing", "outboundcall", "outgoingcall",
    "mocpartial", "moccontinuation", "mocfinal",
))

def _is_moc(kind, direction=None, implied=False):
    if isinstance(kind, str) and _key(kind) in _MOC:
        return True
    if isinstance(direction, str) and _key(direction) in ("out", "orig", "outbound"):
        return True
    return implied
```

### Explanation

- **Before**: only the exact string `"MOC"` (case-insensitive after upper) is kept. Older switches and unmapped exports use `moCallRecord`, `mobileOriginatedCall`, or a generic type with `direction=out`.
- **After**: the same alias table gold uses. Rows that were previously discarded now contribute a `call_id`.

**Example input**  
`{"recordType": "moCallRecord", "callId": "...", ...}`

**Your behavior**  
Dropped entirely.

**Gold behavior**  
Treated as MOC; fields extracted.

**Why it matters**  
Directly reduces the 15 k missed `call_id` rows and the downstream caller/callee misses.

**What to change**  
Replace the hard `== "MOC"` check with the alias set (and the wrapper / direction heuristics gold already has).

---

## 2. Phone normalisation gaps

### Your current code (before)

```python
def _normalize_phone(value):
    # strips non-digits, keeps optional leading +
    ...

def _apply_phone_business_rules(value):
    # 011 / 00 strip, 10-digit → +1, length ≤ 15
    # rejects service codes ≤ 6 digits
    # rejects leading 0 after +
```

Missing relative to gold:

- SIP / tel URIs (`sip:+14155550132@host;user=phone`, `tel:+1-415-555-0132`)
- Trailing hex `F` filler from BCD packing
- Parenthesised national trunk `(0)` (except Italy +39)
- Extensions (`x204`, `;ext=204`)
- Routing numbers (`;npdi;rn=...`)
- Display-name angle brackets and percent-encoding

### Proposed change (after)

Adopt (or closely follow) gold’s `_phone`:

```python
def _phone(value, dialed=False):
    # 1. unwrap dict / int / float
    # 2. strip <display> and sip:/tel: prefix
    # 3. percent-decode, drop ;params and ?query
    # 4. strip extension / pause / outside-line prefix
    # 5. drop (0) when international (except +39)
    # 6. separators → empty; apply 011/00/10-digit/+ rules
    # 7. return int(digits) or None  (compact storage)
```

### Explanation

The README conditions “10 digit national”, “SIP and tel”, “An F after the last digit”, “An extension after it”, “A routing number tacked on”, “A (0) in the number” together dominate the `callee` (and part of `caller`) error budget.

**Why it matters**  
`callee` is the lowest-correct column (85 %). Fixing the phone path is the single largest cell-level win.

**What to change**  
Replace the two phone helpers with a single tolerant normaliser that returns E.164 (or None for withheld / service codes).

---

## 3. Local-offset and compact timestamps

### Your current code (before)

```python
_LEGACY_TIMESTAMP_RE = re.compile(r"^\d{12}[+-]\d{2}:?\d{2}$")
# strptime %y%m%d%H%M%S%z  + fromisoformat fallback
```

Gold also accepts:

- 14-digit compact forms
- epoch in s / ms / µs
- ISO with fraction or no punctuation
- explicit UTC/GMT suffix
- a per-row default zone when the stamp itself has no offset

### Proposed change (after)

```python
# Prefer gold’s _timestamp / _COMPACT / _epoch_micros path
# When the record carries utc_offset / timezone_offset, use it as default_zone
# for stamps that are zone-less.
```

**Example input**  
`"260102143045+05:30"` or a zone-less `"2026-01-02 14:30:45"` with `"utc_offset": "+05:30"`.

**Your behavior**  
Missed or interpreted as UTC → wrong `connected_at` / `talk_s`.

**Gold behavior**  
Correct UTC instant.

**Why it matters**  
17.9 % of the stream is “Local time with an offset”; another 38 % is the compact YYMMDDhhmmss form.

---

## 4. Cause as text / named Q.850

### Your current code (before)

```python
def _normalize_cause(value):
    # strips Q.850 label, extracts first integer
    # no name → code map
```

### Proposed change (after)

```python
_NAMED_CAUSES = {
    "userbusy": 17, "busy": 17,
    "normalclearing": 16, "normalcallclearing": 16,
    "noresponse": 18, "nouserresponding": 18,
    "noanswer": 19, "nouseranswer": 19, "noanswerfromuser": 19,
}
# after numeric extraction fails, look up _key(text) in the map
```

Outcome mapping (both solutions agree once the code is known):

- connect present → `"completed"`
- cause 17 → `"busy"`
- cause 16 / 18 / 19 → `"missed"`
- else → `"failed"`

**Why it matters**  
18.4 % of the stream carries the cause as text. Wrong cause → wrong `outcome` (currently 87 % correct, 88 k wrong).

---

## 5. Long calls closed in parts

### Your current code (before)

```python
def _store(self, entry):
    # last-write-wins on (full-flag, release_epoch)
    # does not merge connect / release across parts
```

### Proposed change (after)

Gold’s pattern:

```python
# per call_id keep:
#   earliest non-null connect
#   latest non-null release
#   numbers: first non-null wins (or merge)
#   cause: only while still unanswered
previous = self.held.get(call_id)
if previous is not None:
    connected = _earlier(old_connected, connected)
    released  = _later(old_released, released)
    ...
self.held[call_id] = state
```

**Why it matters**  
18.3 % of the stream is multi-part. Treating each part as a complete call under-counts talk or produces an incomplete outcome.

---

## 6. Only-billsec and zero connect time

- When only `billsec` (and release) are present, `connect = release − billsec`.
- A connect of `0` / epoch / `"0000-00-00"` / `"never"` must be treated as “never answered”, not as a multi-decade talk.

Your path already sets `talk = 0` and chooses outcome from cause when connect is missing; the remaining work is to derive connect from billsec when the field exists, and to treat the zero/epoch family as missing (gold’s `_NO_PICKUP` set).

---

## Recommended pattern (complete skeleton)

```python
class Handler:
    def __init__(self):
        self.held = {}          # call_id → packed (numbers, times [, cause...])

    def process(self, raw: str) -> list[dict]:
        record = _decode(raw)
        if record is None:
            return []
        fields = _fields(record)          # aliases + MOC detection
        if fields is None:
            return []
        # phone, timestamp, cause normalisers
        # merge with any previous part for the same call_id
        self.held[call_id] = state
        return []                         # never emit here

    def finalize(self) -> list[dict]:
        rows = []
        while self.held:
            call_id, state = self.held.popitem()
            # unpack → connected_at, talk_s, outcome
            rows.append({...})
        rows.reverse()
        return rows
```

Keep last-write / earliest-connect / latest-release semantics, widen MOC and phone and timestamp parsers, and the same architecture that already scores 0.85 will close the remaining column gaps.
