"""
GAUNTLET HANDLER TEMPLATE  (DataDriven weekly Python challenges, standard library only)

How to use each week
  1. Edit ONLY the two marked blocks:  [A] CONFIG  and  [B] FIELD CLEANERS + ROW BUILDING.
  2. Everything else (structure repair, value helpers, dedupe, memory pattern) is shared.
  3. Run assets/test_harness.py against it, add one case per sentence of the README.

The toy domain below (orders: order_id, customer, amount, ordered_at, status) only exists so the
template runs end to end. Replace it.
"""
import json
import math
import re
import time
import unicodedata
from datetime import datetime, timezone
from decimal import Decimal, InvalidOperation, ROUND_HALF_UP

# =====================================================================
# [A] CONFIG  (week specific)
# =====================================================================

# canonical field -> every spelling seen in the wild. Case, "_", "-" and spaces are ignored.
ALIASES = {
    "order_id": ["order_id", "orderid", "id", "oid"],
    "customer": ["customer", "customer_name", "cust", "client"],
    "amount": ["amount", "total", "price", "amt"],
    "ordered_at": ["ordered_at", "orderedat", "created_at", "timestamp", "ts"],
    "status": ["status", "state"],
}
STATUSES = {"paid", "refunded", "pending"}
DEDUPE = "first"          # "first": emit the first copy at once (cheap, low memory)
                          # "newest": a later copy with a newer version replaces it (holds rows to the end)
VERSION_FIELD = "ordered_at"   # only used when DEDUPE == "newest"

# spellings of "nothing" (compared lower-case after strip)
NULLS = {"", "null", "none", "nil", "n/a", "na", "nan", "-", "--", "undefined", "(null)", "<null>", "?"}

# containers that hold bookkeeping or the "before" image of a CDC envelope
SKIP_CONTAINERS = {"before", "old", "previous", "prev", "oldimage", "source", "meta",
                   "metadata", "headers", "header", "trace", "collector", "batch"}

# =====================================================================
# Shared helpers (do not edit per week; extend if a new mess appears)
# =====================================================================

_NK_RE = re.compile(r"[^a-z0-9]")
LOOKUP = {_NK_RE.sub("", a.lower()): c for c, al in ALIASES.items() for a in al}
_DECODER = json.JSONDecoder(strict=False)   # strict=False allows raw tabs inside strings
_KV_RE = re.compile(
    r"""['"]?([A-Za-z_][\w.\-]*)['"]?\s*[:=]\s*("(?:[^"\\]|\\.)*"?|'[^']*'?|[^,}&\s'"]+)""")
_O_ZERO_RE = re.compile(r"[0-9Oo]+")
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


def parse_number(v, places=None):
    """Numbers made for humans: '1,234.50', '1.234,50', '$12', '12 USD', '(5)', '1e3', '12k'.
    Returns Decimal or None. Decide the unit/scale rule per week."""
    if v is None or isinstance(v, bool):
        return None
    if isinstance(v, (int, float)):
        if isinstance(v, float) and not math.isfinite(v):
            return None
        d = Decimal(str(v))
    else:
        s = _text(v)
        if s is None:
            return None
        neg = s.startswith("(") and s.endswith(")")
        s = s.strip("()").strip()
        if not re.fullmatch(r"[+-]?\d+(?:\.\d+)?[eE][+-]?\d+", s):   # keep scientific notation as is
            s = re.sub(r"[^\d.,+\-]", "", s)                          # drop currency symbols and units
        if not s or not any(c.isdigit() for c in s):
            return None
        if "," in s and "." in s:                       # the later one is the decimal mark
            s = s.replace(",", "") if s.rfind(".") > s.rfind(",") else s.replace(".", "").replace(",", ".")
        elif "," in s:                                  # 1,234 (thousands) vs 12,5 (decimal comma)
            tail = s.split(",")[-1]
            s = s.replace(",", "") if len(tail) == 3 and s.count(",") >= 1 and len(s.split(",")[0]) <= 3 else s.replace(",", ".")
        try:
            d = Decimal(s)
        except InvalidOperation:
            return None
        if neg:
            d = -d
    if not d.is_finite():
        return None
    if places is not None:
        d = d.quantize(Decimal(1).scaleb(-places), rounding=ROUND_HALF_UP)
    return d


def norm_enum(v, allowed):
    """Case, separators and camelCase are noise: 'Add To Cart' / 'addToCart' / 'ADD-TO-CART' -> add_to_cart.
    Anything that is not exactly one allowed value is None (never guess an alias unless the README says so)."""
    s = _text(v)
    if s is None:
        return None
    s = re.sub(r"[^a-z0-9]+", "_", re.sub(r"(?<=[a-z0-9])(?=[A-Z])", "_", s).lower()).strip("_")
    if s in allowed:
        return s
    compact = {a.replace("_", ""): a for a in allowed}
    return compact.get(s.replace("_", ""))


def norm_id(v, pattern, fmt):
    """Keys: upper/lower, padding, missing prefix. pattern = regex with groups, fmt = output format."""
    s = _text(v)
    if s is None:
        return None
    m = re.search(pattern, s.upper())
    return fmt.format(*m.groups()) if m else None

# =====================================================================
# [B] FIELD CLEANERS + ROW BUILDING  (week specific)
# =====================================================================

def build_row(f):
    """f = flat dict {canonical name: raw value}. Return the target row dict, or None for 'no row'.
    Rules of thumb:  key unusable -> None (a row with a wrong key costs -2).
                     value unusable -> None for that column (0 points, never a guess that may cost -1)."""
    oid = norm_id(f.get("order_id"), r"(?:ORD)?[-_ ]?(\d{6})", "ORD-{}")
    if oid is None:
        return None
    ts = _epoch(f.get("ordered_at"))
    amount = parse_number(f.get("amount"), places=2)
    return {
        "order_id": oid,
        "customer": (_text(f.get("customer")) or "").lower() or None,
        "amount": float(amount) if amount is not None else None,
        "ordered_at": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime(math.floor(ts))) if ts is not None else None,
        "status": norm_enum(f.get("status"), STATUSES),
    }


KEY = "order_id"

# =====================================================================
# Handler (shared skeleton)
# =====================================================================

class Handler:
    def __init__(self):
        self.done = set()      # hash(key) of everything already emitted or held (retry filter, 8 bytes each)
        self.held = {}         # DEDUPE == "newest": key -> (version, row)
        self.partial = {}      # key -> row built from a truncated line; a complete copy may follow
        self.carry = None      # first half of a record whose line break fell in the middle
        self._nk = {}          # raw key -> normalized key (cache)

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
        fields, partial = self.normalize_line(raw)
        if partial and isinstance(raw, str):
            self.carry = raw
        if not fields:
            return []
        row = build_row(fields)
        if row is None:
            return []
        key = row[KEY]
        h = hash(key)
        if DEDUPE == "newest":
            version = _epoch(fields.get(VERSION_FIELD)) or 0
            old = self.held.get(key)
            if old is None or version >= old[0]:
                self.held[key] = (version, row)                # emitted once, in finalize()
            return []
        if h in self.done:
            return []                                          # a second row for a key costs -2
        if partial:
            self.partial.setdefault(h, row)                    # keep what survived, wait for a full copy
            return []
        self.partial.pop(h, None)
        self.done.add(h)
        return [row]

    def finalize(self):
        out = [row for _, row in self.held.values()]
        self.held = {}
        for h, row in self.partial.items():
            if h not in self.done:
                self.done.add(h)
                out.append(row)
        self.partial = {}
        return out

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
