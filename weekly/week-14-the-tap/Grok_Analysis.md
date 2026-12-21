# Week 14 – The Tap: handler.py vs gold_submit.py

Score: 0.8539 (rank #2 of 9, top 22%)  
Records recovered: 914,656 / 930,444  

610 unmatched rows cost 1,220 points. Biggest column gaps: `user_id` (79 %), `event_time` (80 %), `event_name` (83 % — 157 k missed).

## Impact ranking

| Rank | Issue | Approx. cost | Fixed by |
|---|---|---|---|
| 1 | Incomplete event-name synonym map (tracking-plan titles, page_view, login, order_completed, Turkish i) | High (event_name misses + wrong) | Expand `_EVENT_NORM` style table |
| 2 | Weak platform resolution (OS self-names, navigator.platform, pixel) | High | Prefer SDK + broader OS/web hints |
| 3 | Timestamp units / text / 12-hour / calendar / missing-send / queue_ms | High (event_time) | Richer `_parse_ts` + wait sources |
| 4 | User/device ID hygiene (float/scientific, thousands marks, anon-as-user, zero IDs) | Medium-High (user_id / device_id) | Stronger cleaners + rejection lists |
| 5 | Pixel GET lines never parsed | Medium | URL-decode query string path |
| 6 | Version with glued build or bare build number | Medium | Strip parenthetical/plus build |
| 7 | Debug-flag text “false”/“0” treated as true | Low-Medium | Explicit false set |

## 1. Event-name synonym coverage

**Your current code (before)** — `handler.py` `_norm_event`

```python
def _norm_event(v):
    s = _text(v)
    if s is None:
        return None
    s = _SEP_RE.sub("_", _CAMEL_RE.sub("_", s).lower()).strip("_")
    if s in EVENT_NAMES:
        return s
    return EVENT_COMPACT.get(s.replace("_", ""))  # only exact 8 names or compact
```

**Proposed change (after)** — adopt a large synonym table (excerpt from gold style)

```python
_EVENT_NORM = {
    "app_open": "app_open", "app_opened": "app_open", "application_opened": "app_open",
    "screen_view": "screen_view", "page_view": "screen_view", "pageview": "screen_view",
    "sign_in": "sign_in", "login": "sign_in", "logged_in": "sign_in",
    "purchase": "purchase", "order_completed": "purchase", "ordercompleted": "purchase",
    # … plus Title Case, camelCase, SCREAMING, Turkish-folded variants
}
def _norm_event(v):
    s = _fold_lower(_text(v) or "")
    s = _RE_NON_ALNUM.sub("_", s).strip("_")
    return _EVENT_NORM.get(s) or _EVENT_NORM.get(s.replace("_", ""))
```

**Explanation**  
“Application Opened”, “Products Searched”, “Order Completed”, “page_view”, “login” and Turkish `SCREEN_VİEW` all fall outside the eight-name set, so `event_name` becomes null and the row is incomplete or dropped. Gold’s exhaustive map recovers them.

**Example input**  
`{"event": "Application Opened", "event_id": "…", …}`

**Your behavior**  
`event_name` → null  

**Gold behavior**  
`event_name` → `"app_open"`

**Why it matters**  
14.6 % of the stream uses tracking-plan names; another 13 % use other casings. Together they dominate the 157 k missed event_names.

## 2. Platform resolution

**Your current code (before)** — limited SDK + OS regex + web-hint list

```python
def _norm_platform(pair):
    sdk, plat = pair
    s = _text(sdk)
    if s:
        m = _SDK_RE.match(s.lower())
        if m:
            return "web" if m.group(1) in ("js", "javascript", "browser") else m.group(1)
    p = _text(plat)
    # … only exact ios/android/web or short OS regex + a few web hints
```

**Proposed change (after)**  
Prefer SDK; fall back to a broad OS/web synonym table (iPhone OS, iPadOS, Android, MacIntel, Win32, Linux armv8l, pixel, mweb, …) and force web when the line is a pixel/beacon.

**Explanation**  
Older mobile releases put the OS name in the platform field; older web releases put navigator.platform. Without the extra synonyms those rows receive a null or wrong platform.

**Example**  
platform = `"iPhone OS"` or `"MacIntel"` → should become `"ios"` / `"web"`.

## 3. Timestamp & wait correction

**Your current code (before)** — only received_at − (sent_at − client_ts), basic magnitude scaling and a few ISO formats

```python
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
```

**Proposed change (after)**  
- Accept queue_ms as an alternate wait source.  
- Parse 12-hour clocks, extra calendars (Buddhist 2569, Japanese era, Jalali, Hijri), HTTP CLF and pixel timestamps.  
- Scale seconds/millis/micros/nanos; reject impossible waits after clock reset.

**Explanation**  
29.9 % of events arrive in other units or as text; 15 % carry the wait in queue_ms; 2.5 % use a 12-hour clock. All produce wrong or null `event_time` under the current logic.

## 4. User / device ID cleaning

**Your current code (before)** — modest null set, float-dot0 strip, basic zero-ID rejection

```python
def _norm_user(v):
    s = _text(v)
    if s is None or s.lower() in NO_USER:
        return None
    if _INT_DOT0_RE.fullmatch(s):
        s = s.split(".")[0]
    return s
```

**Proposed change (after)**  
- Strip thousands separators (`,`, `.`, narrow space, Arabic).  
- Expand scientific-notation and float handling (`1.2345678E7` → `12345678`).  
- Reject a larger bad-device set (all-zero UUID, “limit_ad_tracking”, emulator constants, “undefined”).  
- Treat `$device:…` or pure device-id values in the user field as anonymous.

**Explanation**  
8.5 % user ids arrive as floats/scientific; 5.5 % have thousands marks; 8.1 % are non-unique advertising ids. These drive the 180 k wrong/missing user_ids.

## 5. Pixel GET lines

**Your current code** — only JSON / truncated-JSON path; raw GET lines are ignored.

**Proposed change**  
Detect lines matching `GET /pixel?…` or containing a percent-encoded query string, URL-decode, parse key=value pairs into a pseudo-record, then run the normalizers.

**Explanation**  
1.5 % of the stream (and 0 % recovered) arrives as pixel GETs when scripts are blocked. Gold recovers them.

## 6. Version & debug flag

Build numbers glued on (`3.4.1 (2041)`, `3.4.1+30401`) and bare build numbers must be stripped or rejected. Debug flags written as the strings `"false"` / `"0"` must not be treated as true (otherwise real events are dropped).

## Recommended pattern

Keep the existing streaming skeleton (pending device lists + sign-in history, emit on finalize or eager gap). Strengthen only the pure functions:

- `_norm_event` / `_norm_platform` / `_norm_version` / `_norm_user` / `_norm_device`
- `_epoch` / wait extraction (add queue_ms)
- a pixel decoder that feeds the same field map

Process still returns `[]` for held rows; finalize emits everything. Prefer compact tuples for pending items. This preserves the good identity logic while closing the parsing gaps that currently leave ~16 k events unrecovered.
