# Week 11: The Switchboard: handler.py vs gold_submit.py

Score 0.8485, rank #5/8, +20 points, recovered 796,578/811,936, work per record 0.85x, 301 statements `[measured]`.

Tag legend: `[measured]` from the README, `[inferred]` from reading the code, `[estimate]` from a local test on synthetic data, `[not available]` code not in the repo, `[untested]` not run.

## Why the score is not higher

Your run has no duplicate-row penalty (the README lists none), so the Week 1 and Week 10 bug is not here: you buffer everything and emit in `finalize()`, like the gold `[measured]`. The loss is in **values**, not in when you emit `[measured]`:

| Column | Wrong | Missed |
|---|---:|---:|
| `outcome` | 88,852 | 15,358 |
| `talk_s` | 83,933 | 15,581 |
| `connected_at` | 28,225 | 71,289 |
| `callee` | 14,647 | 109,842 |
| `caller` | 0 | 79,351 |
| `call_id` | 0 | 15,358 |

15,358 calls were never emitted at all (811,936 - 796,578), and the same number is missed in `call_id` and `outcome` `[measured]`. Every other "missed" above that number is a value you returned as `None` when the answer was a number or a time.

## Impact ranking

| # | Area | Cost | Gold |
|---|---|---|---|
| 1 | Long call closed in parts: only the last part survives | `talk_s` wrong 83,933 and `connected_at` wrong 28,225, cause `[inferred]`; condition is 18.3% of stream, recovered 82% `[measured]` | Keeps the earliest connect and the latest release across parts (`process` 377-398) |
| 2 | A "never connected" time read as a real time | `outcome` wrong 88,852 (shared with #3), cause `[inferred]`; condition 10.2%, 86% `[measured]` | `_timestamp` returns `None` for 0, `0000-00-00` and 1970/0001 (257-302) |
| 3 | Cause given as text | 18.4% of stream, recovered 79% `[measured]` | `_NAMED_CAUSES` (38-40, `_cause` 305-319) |
| 4 | SIP / tel address, extension, routing number, `(0)` | `callee` missed 109,842, `caller` missed 79,351, `[measured]`; conditions 6.4%, 2.3%, 2.4%, 1.7% | `_phone` handles all of them (154-218) |
| 5 | MOC under another name | 15,358 rows never emitted, cause `[inferred]`; condition 3.9%, recovered 45% `[measured]` | `_MOC` set (10-13) |
| 6 | Local time with a separate offset field | `connected_at` wrong 28,225 (shared with #1) `[inferred]`; 17.9%, 76% `[measured]` | `_row_timezone` and `_timestamp(value, zone)` (234-302) |

## 1. A long call closed in parts: only the last part survives

**Your lines:** 340-352 (`_store`) and 316-319 (`_make_entry`). **Gold lines:** 377-398 (`process`) and 401-431 (`finalize`).

**Example:** one call, 3 lines, same `call_id`: connect 00:00:00 / release 00:15:00, then 00:15:00 / 00:30:00, then 00:30:00 / 00:35:00. The right row is connected 00:00:00, `talk_s` 2100.

- **You:** `_store` keeps whichever line has the latest release, and `outcome`, `connected_at` and `talk_s` were already computed from that single line. Result: connected 00:30:00, `talk_s` 300 `[estimate]`.
- **Gold:** keeps the earliest connect and the latest release across all parts and computes `talk_s` at the end. Result: 00:00:00 and 2100 `[estimate]`. A part sent twice gives 900 in both handlers `[estimate]`, so you already handle the duplicate half of the condition.

**Before** (`handler.py` 316-319, 340-352):

```python
    if connect is not None:
        outcome = "completed"
        connected_at = connect.strftime("%Y-%m-%dT%H:%M:%SZ")
        talk = None if release is None else max(0, int((release - connect).total_seconds()))
...
    def _store(self, entry):
        if entry is None:
            return
        cid, new = entry
        old = self.records.get(cid)
        if old is not None:
            # a salvaged (truncated) line never overwrites a fully parsed one
            if old[0] and not new[0]:
                return
            # re-sent older segment / older run must not beat a later release
            if old[0] == new[0] and new[1] < old[1]:
                return
        self.records[cid] = new
```

**After** (`_make_entry` stores raw epochs, `_store` merges parts, `finalize` computes the row):

```python
def _make_entry(src, full):
    """Returns (call_id, entry). entry = [full, connect_epoch, release_epoch,
    caller, callee, cause]. FIX 1: outcome and talk_s are computed in finalize(),
    after every part of a call has been merged."""
    rt = src.get("record_type")
    if not isinstance(rt, str) or _KEY_NORM_RE.sub("", rt.lower()) not in _MOC_NAMES:
        return None
    cid = src.get("call_id")
    if isinstance(cid, int) and not isinstance(cid, bool):
        cid = str(cid)
    if not isinstance(cid, str):
        return None
    cid = cid.strip()
    if not cid:
        return None
    zone = _row_zone(src.get("utc_offset"))
    connect = _parse_timestamp(src.get("connect_time"), zone)
    release = _parse_timestamp(src.get("release_time"), zone)
    return cid, [full,
                 None if connect is None else int(connect.timestamp()),
                 None if release is None else int(release.timestamp()),
                 _apply_phone_business_rules(_normalize_phone(src.get("caller"))),
                 _apply_phone_business_rules(_normalize_phone(src.get("callee"))),
                 _normalize_cause(src.get("cause"))]
```

```python
def _store(self, entry):
    if entry is None:
        return
    cid, new = entry
    old = self.records.get(cid)
    if old is None or (new[0] and not old[0]):
        self.records[cid] = new
        return
    if old[0] and not new[0]:          # a salvaged (truncated) line never beats a full one
        return
    # same quality: merge the parts of one call
    if new[1] is not None and (old[1] is None or new[1] < old[1]):
        old[1] = new[1]                # earliest pickup
    if new[2] is not None and (old[2] is None or new[2] > old[2]):
        old[2] = new[2]                # latest release
        if new[5] is not None:
            old[5] = new[5]            # cause of the last part
    old[3] = old[3] or new[3]
    old[4] = old[4] or new[4]
    old[5] = old[5] if old[5] is not None else new[5]
```

```python
def finalize(self) -> list[dict]:
    rows = []
    for cid, (_, conn, rel, caller, callee, cause) in self.records.items():
        if conn is not None:
            outcome = "completed"
            connected_at = datetime.fromtimestamp(conn, tz=_UTC).strftime("%Y-%m-%dT%H:%M:%SZ")
            talk = None if rel is None else max(0, rel - conn)
        else:
            connected_at, talk = None, 0
            outcome = ("busy" if cause == "17" else
                       "missed" if cause in ("16", "18", "19") else "failed")
        rows.append({"call_id": cid, "caller": caller, "callee": callee,
                     "connected_at": connected_at, "talk_s": talk, "outcome": outcome})
    return rows
```

**How it works:** think of the call as a bill that arrives in installments. Your code throws away the earlier installments the moment a later one arrives. The fix keeps 4 small facts for each call (earliest pickup, latest release, the numbers, the last cause) and only writes the row after all installments are in. `outcome` and `talk_s` move from `_make_entry` to `finalize()` because they depend on the merged call, not on one line. The truncated-line rules (a salvaged line never beats a full one) are unchanged.

**Proof** `[estimate]`: synthetic stream, 3 seeds x 20,000 calls, 18% of them long calls in 15-minute parts. `talk_s` correct 66.3% → 100.0% (gold 85.9%). See "Test summary" for the caveat.

## 2. A "never connected" time read as a real time

**Your lines:** 92-99 and 106-117. **Gold lines:** 270-271 and 276-277, 300-302.

**Example:** `connect_time` = `1970-01-01T00:00:00Z` or `0001-01-01T00:00:00Z`, `cause` 19. The call was never picked up.

- **You:** the string parses as a valid time, so `connect` is not `None`: outcome `completed`, `connected_at` `1970-01-01T00:00:00Z`, `talk_s` 1,793,577,670 (56 years). For year 1 you even print `1-01-01T00:00:00Z` `[estimate]`.
- **Gold:** treats 0, `0000-00-00`, a row of zeros, 1970 and year 1 as "no pickup": `missed`, no `connected_at` `[estimate]`.

**Before** (`handler.py` 115-117):

```python
    if ts.tzinfo is None:
        return ts.replace(tzinfo=_UTC)
    return ts.astimezone(_UTC)
```

**After:**

```python
    if ts.tzinfo is None:
        ts = ts.replace(tzinfo=zone or _UTC)      # naive time = switch's own zone (see 6)
    ts = ts.astimezone(_UTC)
    # 1 Jan 1970 / year 0001 are formatter stand-ins for "never connected"
    return ts if ts.year > 1970 else None
```

The epoch branch (line 97) gets the same guard: `ts = datetime.fromtimestamp(...)`, then `return ts if ts.year > 1970 else None`.

**How it works:** the README says each formatter turns "nothing" into its own first moment. A real call in 2026 can never connect in 1970 or year 1, so a year of 1970 or less means "no pickup". It is a range check, not a list of spellings, so a new formatter with the same habit is covered too. **Difference from gold:** for year 1, the gold gives `talk_s` `None` and your fixed version gives 0. The README does not say which is right for a call that never connected, so I kept your existing rule (0) `[inferred]`.

**Proof** `[estimate]`: part of the `outcome` 75.3% → 100.0% result below.

## 3. Cause given as text

**Your lines:** 121-138. **Gold lines:** 38-40 and 305-319.

**Example:** `connect_time` 0, `cause` `USER_BUSY`. The right outcome is `busy` (cause 17).

- **You:** no digits in the text, so `_normalize_cause` returns `None`, the outcome falls to `failed` `[estimate]`.
- **Gold:** `_NAMED_CAUSES` maps `userbusy` to 17 → `busy` `[estimate]`. The gold map has no `NO_USER_RESPONSE`, which the README names, so the gold gives `failed` there `[estimate]`. Your fixed version gives `missed`, following the README (Q.850 18 is "no user responding").

**Before** (`handler.py` 128-138):

```python
    text = str(value).strip()
    if not text:
        return None
    # FIX: "Q.850:17" used to return "850"; drop the Q.850 label first and
    # int() so "017" == "17".
    text = _Q850_RE.sub(" ", text)
    m = _CAUSE_RE.search(text)
    if m:
        return str(int(m.group(1)))
    m = _DIGITS_RE.search(text)
    return str(int(m.group())) if m else None
```

**After:** add the table at the top of the file and 3 lines before the regexes:

```python
_NAMED_CAUSES = {"userbusy": 17, "busy": 17, "normalclearing": 16,
                 "nouserresponse": 18, "nouserresponding": 18,
                 "noanswer": 19, "noanswerfromuser": 19, "nouseranswer": 19}
...
    named = _NAMED_CAUSES.get(_KEY_NORM_RE.sub("", text.lower()))
    if named is not None:
        return str(named)
```

**How it works:** the text is squashed to lower-case letters only (`USER_BUSY` → `userbusy`) and looked up once. Digits are still handled by your existing code afterwards, so `Q.850;cause=17` keeps working.

## 4. SIP and tel addresses, extensions, routing numbers, (0)

**Your lines:** 41-52 and 6. **Gold lines:** 154-218.

**Example inputs and right answers:**

| Input | Right number |
|---|---|
| `sip:+14155550132@host;user=phone` | `+14155550132` |
| `"Ann" <tel:+1-415-555-0132>` | `+14155550132` |
| `+14155550199x204` or `;ext=204` | `+14155550199` |
| `+14155550199;npdi;rn=4155550000` | `+14155550199` |
| `+44 (0)20 7946 0018` | `+442079460018` |
| `+39 06 1234 5678` (Italy keeps its 0) | `+390612345678` |

- **You:** `_PHONE_CHARS_RE` (line 6) allows only digits and punctuation, so every one of the first 4 rows has a letter or symbol and returns `None`. The `(0)` row passes but keeps the zero: `+4402079460018` `[estimate]`.
- **Gold:** cuts the address, the extension and everything after the first `;`, drops `(0)` unless the prefix is Italy `[estimate]`. Neither handler strips the hex `F` filler (both give `None` for `+1415555019F`) `[estimate]`, which is the "F after the last digit" condition (5.8%, recovered 78% for you).

**Before** (`handler.py` 41-52):

```python
def _normalize_phone(value):
    if isinstance(value, bool) or not isinstance(value, (str, int)):
        return None
    text = str(value).strip()
    if text[:4].lower() == "tel:":
        text = text[4:].strip()
    if not text or not _PHONE_CHARS_RE.fullmatch(text):
        return None
    digits = re.sub(r"[^0-9]", "", text)
    if not digits:
        return None
    return ("+" if text.startswith("+") else "") + digits
```

**After:** one function that reduces the text to the bare number, called first:

```python
def _unwrap_phone(text):
    """FIX 5: reduce 'Bob <sip:+1415...@host;user=phone>' / 'tel:+1-415-..' /
    '+1415...x204' / '+1415...;npdi;rn=...' / '+44 (0)20 ...' / '+1415...F' to the bare number."""
    text = text.strip()
    if "<" in text and ">" in text:
        text = text.partition("<")[2].partition(">")[0].strip()
    m = re.match(r"(?:sips?|tel):", text, re.I)
    if m:
        text = text[m.end():].split("?", 1)[0].split("@", 1)[0]
    text = text.split(";", 1)[0].strip()          # ;ext= ;npdi ;rn= ;user=phone
    text = _EXT_RE.sub("", text)                  # x204
    if "(0)" in text:
        prefix = re.sub(r"[^0-9+]", "", text.partition("(0)")[0])
        if prefix.startswith("+") and prefix != "+39":   # Italy keeps its 0
            text = text.replace("(0)", "", 1)
    if re.fullmatch(r"\+?[0-9\s()./-]*[0-9][Ff]", text):   # hex F filler
        text = text[:-1]
    return text
```

and in `_normalize_phone`, replace the 3 `tel:` lines with `text = _unwrap_phone(str(value))`.

**How it works:** the README says "the number is the user part" and "only the part before the first semicolon is the number called". The function does exactly those cuts in order: remove the display name, remove the scheme and host, cut at `;`, remove `x204`, remove `(0)` (not for `+39`), remove a trailing `F`. After that, your existing check and your existing business rules (10 digits → `+1`, `011`, `00`, service codes) run unchanged. The `F` rule is beyond the gold.

**Proof** `[estimate]`: `callee` 81.8% → 100.0% and `caller` 90.5% → 100.0% (gold 100.0% on both) in the synthetic stream.

## 5. MOC under another name

**Your lines:** 300-302. **Gold lines:** 10-13, 105-106.

**Example:** `record_type` = `moCallRecord` or `mobileOriginatedCall`. These are calls. `moSMSRecord` is not.

- **You:** `rt.strip().upper() != "MOC"` skips both, so the call is never emitted. This fits the 15,358 rows never emitted `[inferred]`.
- **Gold:** the `_MOC` set accepts the aliases and rejects `moSMSRecord` `[estimate]`.

**Before** (`handler.py` 300-302):

```python
    rt = src.get("record_type")
    if not isinstance(rt, str) or rt.strip().upper() != "MOC":
        return None
```

**After:**

```python
_MOC_NAMES = {"moc", "mocall", "mocallrecord", "mobileoriginatedcall"}
...
    if not isinstance(rt, str) or _KEY_NORM_RE.sub("", rt.lower()) not in _MOC_NAMES:
        return None
```

**How it works:** squash the name to lower-case letters and test membership in a set of exact names. A set is deliberate: a prefix test like `startswith("mo")` would accept `moSMSRecord`, which the README says is not a call.

**Proof** `[estimate]`: rows never emitted 2,365 → 0 out of 60,000 calls.

## 6. Local time with a separate offset field

**Your lines:** 36-37 and 115-117. **Gold lines:** 234-241, 257-302.

**Example:** `connect_time` `2026-11-02 05:30:10` with `utc_offset` `+05:30`. The instant is 00:00:10 UTC.

- **You:** `utc_offset` is not in `_CALL_FIELDS`, so it is dropped, and a time with no zone is assumed to be UTC: `05:30:10Z`, wrong by the offset `[estimate]`.
- **Gold:** reads the offset field and applies it to naive times: `00:00:10Z` `[estimate]`. A time that already carries its own offset, like `2026-11-02T05:30:10+05:30`, is right in both `[estimate]`.

**Before** (`handler.py` 36-37):

```python
_CALL_FIELDS = {"record_type", "call_id", "switch", "caller", "callee",
                "setup_time", "connect_time", "release_time", "cause"}
```

**After:** add the field, then read it:

```python
def _row_zone(value):
    if isinstance(value, bool):
        return None
    if isinstance(value, int) and -1440 < value < 1440:
        return timezone(timedelta(minutes=value))
    if isinstance(value, str):
        m = _OFFSET_RE.fullmatch(value.strip())
        if m:
            minutes = int(m.group(2)) * 60 + int(m.group(3) or 0)
            return timezone(timedelta(minutes=-minutes if m.group(1) == "-" else minutes))
    return None
```

```python
_CALL_FIELDS = {..., "cause", "utc_offset"}
_FIELD_ALIASES.update({"utcoffset": "utc_offset", "tzoffset": "utc_offset",
                       "timezoneoffset": "utc_offset", "utcoffsetminutes": "utc_offset"})
...
    zone = _row_zone(src.get("utc_offset"))
    connect = _parse_timestamp(src.get("connect_time"), zone)
    release = _parse_timestamp(src.get("release_time"), zone)
```

**How it works:** a time with no zone only means something with the switch's offset next to it. The row's own offset field is the missing half. Times that already carry a zone ignore it. **Guess:** the field names (`utc_offset`, `tz_offset`...) come from the gold's list (lines 69, 128-129), not from the README `[inferred]`.

## Test summary

Synthetic stream built from the conditions in the README: 3 seeds x 20,000 calls = 60,000 calls, 195,659 lines per 150,000 calls; long calls in 15-minute parts, resent lines, shuffled key order, all the phone and time spellings in sections 1-6. Scored against the truth my generator wrote `[estimate]`:

| | calls never emitted | duplicate rows | caller | callee | connected_at | talk_s | outcome |
|---|---:|---:|---:|---:|---:|---:|---:|
| Yours (original) | 2,365 | 0 | 90.5% | 81.8% | 63.5% | 66.3% | 75.3% |
| Gold | 0 | 0 | 100.0% | 100.0% | 91.4% | 85.9% | 89.8% |
| Yours + fixes | 0 | 0 | 100.0% | 100.0% | 100.0% | 100.0% | 100.0% |

Do not read this as a predicted score. The generator and the fixes come from the same reading of the README, so the fixed version beats the gold here. The gold loses on this stream because I generated the README's `NO_USER_RESPONSE` and the `Date:` header form, which the gold does not parse `[estimate]`. The real stream has more variety. The trustworthy parts are the direction and the size of each gap, and that the order of your columns matches the measured one (`talk_s` and `outcome` worst).

**Cost check** `[estimate]`, 150,000 calls: extra peak memory 92.6 MB (yours) → 113.4 MB (fixed), gold 70.7 MB; time 3.3 s → 4.5 s, gold 2.6 s. The fix stores 6 fields per call instead of 7 tuple items but in a list, so memory is about 20% higher. Your original run scored work per record 0.85x, so there is room, but the real memory limit is `[not available]`. If a run fails, pack the two epochs and the two numbers into one integer, as the gold does (`_PHONE_BITS`, `_TIME_BITS`, lines 44-47).

## Where your handler is stronger than the gold

Your `_FIELD_ALIASES` (lines 25-35) accept `callerPhone`, `calleePhone`, `setupTime`, `connectedTime` and `disconnectCause` and any nesting depth through `_flatten` (146-157). The gold only reads those inside its listed sections (`parties`, `timing`...) `[inferred]`. In my quick test the gold returned `caller` and `callee` as `None` for a record with `parties: {callerPhone, calleePhone}`, and yours got them right `[estimate]`. Your truncated-line salvage (`_salvage_fields`, 282-290) has no counterpart in the gold `[inferred]`.

## Not compared or not verified

- **Only billsec, no start of talk (6.0%, recovered 46%):** neither handler reads `billsec` in the code `[inferred]`. I do not know the key names the stream uses, so I did not write a fix `[untested]`. The README says pickup = end - billsec.
- **7 digit dialing next door (1.7%, recovered 63%):** needs the caller's area code. Both give `None`. `[untested]` whether `None` is right.
- **Date header** (`Mon, 02 Nov 2026 00:00:24 GMT`): the gold cannot parse it. Your fixed file parses it with `email.utils.parsedate_to_datetime` (a few extra lines, not shown above); tested on one case only `[estimate]`.
- **Real stream:** every number marked `[estimate]` comes from synthetic data.

## A pattern for later weeks

```python
class Handler:
    def __init__(self):
        self.calls = {}      # key -> merged raw facts (earliest, latest, last non-null)
    def process(self, raw):
        ...                  # parse, then merge into self.calls[key]
        return []
    def finalize(self):
        return [derive(k, v) for k, v in self.calls.items()]   # derive outcome and talk_s here
```

Rule: **merge the facts, then derive the columns**. If a column depends on the whole call (duration, outcome), computing it per line and keeping the winner loses the other lines.

Checklist for the next week:
- [ ] Does one key arrive as several lines (parts, corrections)? Then store facts, not finished rows.
- [ ] Is there a value that means "nothing" as a date (0, 1970, 0001)? Reject by range.
- [ ] Does a text value have a number form and a name form? Map both.
- [ ] Does a field depend on a zone or unit in another field? Read that field too.
