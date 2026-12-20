
import json
import math
import re
import time
import unicodedata
from datetime import datetime, timezone

# =====================================================================
# Week-specific configuration (edit this block each week)
# =====================================================================

# canonical field -> every spelling seen in the wild (case, "_", "-" are ignored)
ALIASES = {
    "event_id": ["event_id", "eventid", "uuid", "eid", "id"],
    "event": ["event", "event_name", "eventname", "name", "event_type", "eventtype", "action", "e"],
    "user_id": ["user_id", "userid", "uid", "user", "account_id", "accountid", "u"],
    "device_id": ["device_id", "deviceid", "did", "device", "idfa", "adid",
                  "install_id", "installid", "anonymous_id", "d"],
    "platform": ["platform", "plat", "p"],
    "app_version": ["app_version", "appversion", "version", "app_ver", "appver", "v"],
    "sdk": ["sdk", "sdk_version", "sdkversion", "sdk_name", "sdkname"],
    "debug": ["debug", "is_debug", "isdebug", "debug_build", "debugbuild", "dev_build"],
    "client_ts": ["client_ts", "clientts", "client_time", "clienttime", "device_ts",
                  "device_time", "devicets"],
    "sent_at": ["sent_at", "sentat", "sent_ts", "sentts", "send_at"],
    "received_at": ["received_at", "receivedat", "received_ts", "receivedts"],
}

EVENT_NAMES = {"app_open", "screen_view", "search", "sign_up",
               "sign_in", "sign_out", "add_to_cart", "purchase"}
PLATFORMS = {"ios", "android", "web"}

MAX_WAIT = 7 * 24 * 3600   # the SDK drops events older than 7 days -> larger wait is not usable
EAGER_GAP = 600           # answer a null-user row at once only if the next sign-in is this close (s);
                          # farther rows wait for the end, when every late upload has arrived
PAD_SHORT_VERSION = True   # "3.4" -> "3.4.0" (set False to make it null)

# spellings of "nothing" (compared lower-case, after strip)
NULLS = {"", "null", "none", "nil", "n/a", "na", "nan", "-", "--", "undefined",
         "(null)", "<null>", "?"}
# user ids that mean "nobody is signed in"
NO_USER = {"0", "-1", "anonymous", "anon", "guest", "nobody", "unknown"}
# device ids that cannot single out one install
EMULATOR_IDS = {"9774d56d682e549c", "unknown", "000000000000000", "null", "none"}

# containers that hold bookkeeping or the "before" image of a CDC envelope
SKIP_CONTAINERS = {"before", "old", "previous", "prev", "oldimage", "source", "meta",
                   "metadata", "headers", "header", "trace", "collector", "batch"}

# =====================================================================
# Static helpers
# =====================================================================

_NK_RE = re.compile(r"[^a-z0-9]")
LOOKUP = {_NK_RE.sub("", a.lower()): c for c, al in ALIASES.items() for a in al}
EVENT_COMPACT = {n.replace("_", ""): n for n in EVENT_NAMES}
_DECODER = json.JSONDecoder(strict=False)   # strict=False allows raw tabs inside strings
_KV_RE = re.compile(
    r"""['"]?([A-Za-z_][\w.\-]*)['"]?\s*[:=]\s*("(?:[^"\\]|\\.)*"?|'[^']*'?|[^,}&\s'"]+)""")
_UUID_RE = re.compile(r"[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}")
_HEX32_RE = re.compile(r"[0-9a-f]{32}")
_CAMEL_RE = re.compile(r"(?<=[a-z0-9])(?=[A-Z])")
_SEP_RE = re.compile(r"[^a-z0-9]+")
_VER3_RE = re.compile(r"(\d+)\.(\d+)\.(\d+)")
_VER2_RE = re.compile(r"(?<![\d.])(\d+)\.(\d+)(?![\d.])")
_SDK_RE = re.compile(r"^\s*(ios|android|web|js|javascript|browser)")
_OS_RE = re.compile(r"^\s*(ios|android|web)\b")
_O_ZERO_RE = re.compile(r"[0-9Oo]+")
_INT_DOT0_RE = re.compile(r"\d+\.0+")
_WEB_HINTS = ("win", "mac", "linux", "iphone", "ipad", "mozilla", "chrome", "safari",
              "firefox", "x11", "cros", "browser", "web")
_ZERO_WIDTH = "\u200b\u200c\u200d\ufeff\u2060\u00a0"
_TIME_FORMATS = ("%a, %d %b %Y %H:%M:%S %z", "%a, %d %b %Y %H:%M:%S GMT",
                 "%Y-%m-%d %H:%M:%S UTC", "%Y/%m/%d %H:%M:%S", "%d %b %Y %H:%M:%S")


def _text(v):
    """Any scalar -> clean text, or None. Handles numbers, padding, quotes,
    full-width / localized digits and every spelling of null."""
    if v is None or isinstance(v, bool):
        return None
    if isinstance(v, float):
        if not math.isfinite(v):
            return None
        v = int(v) if v.is_integer() else repr(v)
    if isinstance(v, int):
        return str(v)
    if not isinstance(v, str):
        return None
    s = v
    if not s.isascii():
        s = unicodedata.normalize("NFKC", s)
        if not s.isascii():
            s = "".join(str(unicodedata.decimal(c)) if c.isdecimal() and not c.isascii() else c
                        for c in s)
    s = s.strip().strip(_ZERO_WIDTH).strip()
    if len(s) >= 2 and s[0] == s[-1] and s[0] in "\"'":
        s = s[1:-1].strip()
    if s.lower() in NULLS:
        return None
    return s


_H24_RE = re.compile(r"^(\d{4}-\d{2}-\d{2}[T ])24(:\d{2}(?::\d{2})?.*)$")


def _iso_epoch(s):
    extra = 0
    m = _H24_RE.match(s)
    if m:                                   # midnight written as hour 24
        s, extra = m.group(1) + "00" + m.group(2), 86400
    r = _iso_epoch_core(s)
    return None if r is None else r + extra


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
    if dt.year > 2200:                      # Buddhist calendar year (2569 -> 2026)
        try:
            dt = dt.replace(year=dt.year - 543)
        except ValueError:
            return None
    if dt.tzinfo is None:                   # no zone -> UTC
        dt = dt.replace(tzinfo=timezone.utc)
    try:
        return dt.timestamp()
    except (OverflowError, OSError, ValueError):
        return None


def _epoch(v):
    """Epoch seconds (float) from int / float / numeric string / ISO string.
    Seconds, millis, micros and nanos are told apart by magnitude."""
    if v is None or isinstance(v, bool):
        return None
    if isinstance(v, (int, float)):
        x = float(v)
    else:
        s = _text(v)
        if s is None:
            return None
        try:
            x = float(s)
        except ValueError:
            if _O_ZERO_RE.fullmatch(s) and any(c.isdigit() for c in s):
                return _epoch(s.replace("O", "0").replace("o", "0"))   # letter O typed for zero
            return _iso_epoch(s)
    if not math.isfinite(x):
        return None
    ax = abs(x)
    if ax >= 1e17:
        x /= 1e9
    elif ax >= 1e14:
        x /= 1e6
    elif ax >= 1e11:
        x /= 1e3
    return x


def _norm_event_id(v):
    s = _text(v)
    if s is None:
        return None
    s = s.lower()
    m = _UUID_RE.search(s)
    if m:
        return m.group(0)
    compact = s.replace("-", "").replace("{", "").replace("}", "").replace("urn:uuid:", "")
    if _HEX32_RE.fullmatch(compact):
        return "%s-%s-%s-%s-%s" % (compact[:8], compact[8:12], compact[12:16],
                                   compact[16:20], compact[20:])
    return None


def _norm_event(v):
    s = _text(v)
    if s is None:
        return None
    s = _SEP_RE.sub("_", _CAMEL_RE.sub("_", s).lower()).strip("_")
    if s in EVENT_NAMES:
        return s
    return EVENT_COMPACT.get(s.replace("_", ""))      # "signup" -> sign_up


def _norm_user(v):
    s = _text(v)
    if s is None or s.lower() in NO_USER:
        return None
    if _INT_DOT0_RE.fullmatch(s):                     # "123.0" came from a float
        s = s.split(".")[0]
    return s


def _norm_device(v):
    s = _text(v)
    if s is None:
        return None
    s = s.lower().replace("urn:uuid:", "").strip("{}() ")
    if len(s) < 8 or s in EMULATOR_IDS:
        return None
    bare = s.replace("-", "")
    if not bare.strip("0") or len(set(bare)) == 1:     # all zeros (limited ad tracking) etc.
        return None
    return s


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
    if any(h in p for h in _WEB_HINTS):                # old web SDK reports browser platform
        return "web"
    return None


def _norm_version(v):
    s = _text(v)
    if s is None:
        return None
    m = _VER3_RE.search(s)
    if m:
        return "%d.%d.%d" % (int(m.group(1)), int(m.group(2)), int(m.group(3)))
    if PAD_SHORT_VERSION:
        m = _VER2_RE.search(s)
        if m:
            return "%d.%d.0" % (int(m.group(1)), int(m.group(2)))
    return None                                        # a build number alone is not a release


def _is_debug(v):
    if isinstance(v, bool):
        return v
    if isinstance(v, (int, float)):
        return v != 0
    s = _text(v)
    return s is not None and s.lower() in {"true", "1", "yes", "y", "t", "on"}


def _memo(cache, fn, v):
    try:
        return cache[v]
    except KeyError:
        pass
    except TypeError:                                  # unhashable (dict / list)
        return fn(v)
    if len(cache) > 20000:
        cache.clear()
    r = cache[v] = fn(v)
    return r


# =====================================================================
# Handler
# =====================================================================

class Handler:
    def __init__(self):
        self.done = set()        # hash(event_id) of every event emitted or held (retry filter)
        self.pend_dev = {}       # device -> [(epoch, event_id, name, platform, version)] held: user is
                                 # null, so the row belongs to the next sign-in on that device
        self.partial = {}        # hash -> (epoch, row) from truncated lines; a full copy may come later
        self.hist = {}           # device -> sorted runs [start, end, user] of signed-in activity
        self.carry = None        # first half of a record whose line break fell in the middle
        self._nk = {}            # raw key -> normalized key
        self._c_event, self._c_plat, self._c_ver = {}, {}, {}

    # ------------------------------------------------------------------
    def process(self, raw):
        try:
            carry = self.carry
            if carry is not None:
                self.carry = None
                if isinstance(raw, str) and raw.strip() and raw.lstrip()[:1] != "{":
                    for joiner in ("", " "):                   # a line break inside the record
                        joined = carry + joiner + raw
                        fields, partial = self.normalize_line(joined)
                        if fields and not partial:
                            return self._process_line(joined)
            return self._process_line(raw)
        except Exception:                                      # one bad line must never stop the run
            return []

    def _process_line(self, raw):
        try:
            fields, partial = self.normalize_line(raw)
            if partial and isinstance(raw, str):
                self.carry = raw                               # maybe the next line continues it
            if not fields:
                return []
            eid = _norm_event_id(fields.get("event_id"))
            if eid is None:
                return []
            if _is_debug(fields.get("debug")):                 # development build: no row
                return []
            h = hash(eid)
            user = _norm_user(fields.get("user_id"))

            if h in self.done:
                # retry of a known event: only useful when it carries the user we lacked
                if user is None or partial:
                    return []
                dev = _norm_device(fields.get("device_id"))
                held = self.pend_dev.get(dev) if dev is not None else None
                if not held:
                    return []
                for i, item in enumerate(held):
                    if item[1] == eid:
                        del held[i]
                        out = [self._row(item, user, dev)]
                        epoch = self._epoch_of(fields)
                        if epoch is not None:
                            self._hist_add(dev, epoch, user)
                            out += self._flush(dev, epoch)
                        return out
                return []
            if partial and h in self.partial:
                return []

            epoch = self._epoch_of(fields)
            if epoch is None:
                return []
            dev = _norm_device(fields.get("device_id"))
            name = _memo(self._c_event, _norm_event, fields.get("event"))
            plat = _memo(self._c_plat, _norm_platform, (fields.get("sdk"), fields.get("platform")))
            ver = _memo(self._c_ver, _norm_version, fields.get("app_version"))
            if user is None and dev is not None and not partial:
                self.done.add(h)
                self.partial.pop(h, None)
                run = self._next_run(dev, epoch)               # sign-in already seen and close -> answer now
                if run is not None and run[0] - epoch <= EAGER_GAP:
                    return [self._row((epoch, eid, name, plat, ver), run[2], dev)]
                # no sign-in yet: keep a compact tuple until one arrives (or the stream ends)
                self.pend_dev.setdefault(dev, []).append((epoch, eid, name, plat, ver))
                return []
            row = self._row((epoch, eid, name, plat, ver), user, dev)
            if partial:                                        # wait for a complete copy
                self.partial[h] = (epoch, row)
                return []
            self.partial.pop(h, None)
            self.done.add(h)
            out = [row]                                        # user known, or device unknown
            if user is not None and dev is not None:
                self._hist_add(dev, epoch, user)
                if dev in self.pend_dev:                       # a sign-in frees the rows waiting for it
                    out += self._flush(dev, epoch)
            return out
        except Exception:                                      # one bad line must never stop the run
            return []

    # ------------------------------------------------------------------
    def finalize(self):
        out = []
        # truncated records that never got a complete copy: keep what survived
        for h, (epoch, row) in self.partial.items():
            if h in self.done:
                continue
            self.done.add(h)
            dev = row["device_id"]
            if row["user_id"] is not None:
                if dev is not None:
                    self._hist_add(dev, epoch, row["user_id"])
                out.append(row)
            elif dev is None:
                out.append(row)
            else:
                self.pend_dev.setdefault(dev, []).append(
                    (epoch, row["event_id"], row["event_name"], row["platform"], row["app_version"]))
        self.partial = {}
        self.done = set()                                      # retry filter no longer needed
        # now every sign-in is known: give each held row to the next user on its device
        while self.pend_dev:
            dev, items = self.pend_dev.popitem()               # popitem frees memory as we go
            for item in items:
                out.append(self._row(item, self._next_user(dev, item[0]), dev))
            self.hist.pop(dev, None)                           # free the history of this device
        self.hist = {}
        return out

    @staticmethod
    def _row(item, user, dev):
        epoch, eid, name, plat, ver = item
        return {
            "event_id": eid,
            "event_name": name,
            "event_time": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime(epoch)),
            "user_id": user,
            "device_id": dev,
            "platform": plat,
            "app_version": ver,
        }

    # ------------------------------------------------------------------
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

    def _hist_add(self, dev, t, u):
        """Keep, per device, runs of consecutive events of the same signed-in user."""
        runs = self.hist.setdefault(dev, [])
        i = len(runs)
        while i > 0 and runs[i - 1][0] > t:
            i -= 1
        if i > 0:
            prev = runs[i - 1]
            if t <= prev[1]:                                   # inside an existing run
                if prev[2] == u or t == prev[0]:
                    return
                old_user, old_end = prev[2], prev[1]
                prev[1] = t - 1
                runs.insert(i, [t, t, u])
                if old_end > t:
                    runs.insert(i + 1, [t + 1, old_end, old_user])
                return
            if prev[2] == u:                                   # extend the run to the right
                prev[1] = t
                if i < len(runs) and runs[i][2] == u:
                    prev[1] = runs[i][1]
                    del runs[i]
                return
        if i < len(runs) and runs[i][2] == u:                  # extend the next run to the left
            runs[i][0] = t
            return
        runs.insert(i, [t, t, u])

    def _flush(self, dev, t):
        """Release held rows of this device that happened at or before time t."""
        items = self.pend_dev.get(dev)
        if not items:
            return []
        out, keep = [], []
        for item in items:
            run = self._next_run(dev, item[0]) if item[0] <= t else None
            if run is not None and run[0] - item[0] <= EAGER_GAP:
                out.append(self._row(item, run[2], dev))
            else:
                keep.append(item)
        if keep:
            self.pend_dev[dev] = keep
        else:
            del self.pend_dev[dev]
        return out

    def _next_run(self, dev, t):
        """First run of signed-in activity on this device that ends at or after time t."""
        for run in self.hist.get(dev, ()):
            if run[1] >= t:
                return run
        return None

    def _next_user(self, dev, t):
        """User of the first signed-in event on this device at or after time t."""
        run = self._next_run(dev, t)
        return run[2] if run is not None else None

    # ------------------------------------------------------------------
    def normalize_line(self, raw):
        """Shared layer 1: raw text -> (flat dict keyed by canonical names, partial flag).
        Fixes: BOM / log prefix / trailing junk, JSON serialized twice, JSON inside a string,
        truncated lines, key order, key case, nesting and CDC envelopes, query strings.
        Values are returned untouched; layer 2 (process) cleans them."""
        if isinstance(raw, (bytes, bytearray)):
            raw = raw.decode("utf-8", "replace")
        if not isinstance(raw, str):
            return None, False
        text = raw.strip().lstrip("\ufeff").strip()
        if not text:
            return None, False

        obj = None
        partial = False
        # 1) strict parse, unwrapping JSON that was serialized twice
        for _ in range(3):
            try:
                obj = _DECODER.decode(text)
            except ValueError:
                obj = None
                break
            if isinstance(obj, str):
                text = obj.strip()
                obj = None
                continue
            break
        if isinstance(obj, list):
            obj = next((x for x in obj if isinstance(x, dict)), None)

        # 2) log prefix / stray trailing characters
        if not isinstance(obj, dict):
            obj = None
            start, end = text.find("{"), text.rfind("}")
            if start != -1 and end > start:
                try:
                    cand = _DECODER.decode(text[start:end + 1])
                    if isinstance(cand, dict):
                        obj = cand
                except ValueError:
                    pass
            elif start != -1:
                # 3) truncated line: cut back to the last complete value and close the braces
                s = text[start:]
                cut = len(s)
                for _ in range(40):
                    cut = s.rfind(",", 0, cut)
                    if cut <= 0:
                        break
                    for tail in ("}", "}}"):
                        try:
                            cand = _DECODER.decode(s[:cut] + tail)
                        except ValueError:
                            continue
                        if isinstance(cand, dict):
                            obj = cand
                            break
                    if obj is not None:
                        break
                partial = True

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

        # 5) flatten nesting level by level (shallow keys win), skip bookkeeping / before-images
        flat = {}
        nkc = self._nk
        queue = [("", obj)]
        depth = 0
        while queue and depth < 5:
            nxt = []
            for prefix, d in queue:
                for k, v in d.items():
                    nk = nkc.get(k)
                    if nk is None:
                        nk = nkc[k] = _NK_RE.sub("", str(k).lower())
                    if isinstance(v, dict):
                        if nk not in SKIP_CONTAINERS:
                            nxt.append((nk, v))
                        continue
                    if isinstance(v, str) and len(v) > 2 and v.lstrip()[:1] == "{":
                        try:
                            sub = _DECODER.decode(v)
                        except ValueError:
                            sub = None
                        if isinstance(sub, dict):
                            nxt.append((nk, sub))
                            continue
                    c = (LOOKUP.get(prefix + nk) if prefix else None) or LOOKUP.get(nk)
                    if c is not None and flat.get(c) is None:
                        flat[c] = v
            queue = nxt
            depth += 1
        return flat, partial
