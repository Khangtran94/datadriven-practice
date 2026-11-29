import json
import re
from datetime import datetime, timezone

_UTC = timezone.utc
_PHONE_CHARS_RE = re.compile(r"^\+?[0-9\s()./-]+$")
_EPOCH_RE = re.compile(r"^(\d+)(?:\.\d+)?$")
_EPOCH_SCALE = {10: 1.0, 13: 1e3, 16: 1e6, 19: 1e9}
_HOUR_OFFSET_RE = re.compile(r"^(\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2})([+-]\d{2})$")
_LEGACY_TIMESTAMP_RE = re.compile(r"^\d{12}[+-]\d{2}:?\d{2}$")
_KEY_NORM_RE = re.compile(r"[^a-z0-9]+")
_Q850_RE = re.compile(r"q\.?\s*850", re.I)
_CAUSE_RE = re.compile(r"cause\D*(\d+)", re.I)
_DIGITS_RE = re.compile(r"\d+")
_ALL_DIGITS_RE = re.compile(r"[0-9]+")

# FIX: a bare number is accepted only when followed by , } ] (never at end of
# text), so a truncated "cause": 1 (cut from 17) is not salvaged as 1.
_FIELD_RE = re.compile(
    r'"([^"\\]+)"\s*:\s*'
    r'(?:("(?:[^"\\]|\\.)*")'
    r'|(-?\d+(?:\.\d+)?|true|false|null)(?=\s*[,}\]]))',
    re.I,
)
_FIELD_ALIASES = {
    "recordtype": "record_type", "type": "record_type",
    "callid": "call_id", "switchid": "switch",
    "callerphone": "caller", "callingnumber": "caller",
    "calleephone": "callee", "callednumber": "callee",
    "setuptime": "setup_time",
    "connecttime": "connect_time", "connectedtime": "connect_time",
    "releasetime": "release_time",
    "causecode": "cause", "releasecause": "cause",
    "disconnectcause": "cause", "q850": "cause",
}
_CALL_FIELDS = {"record_type", "call_id", "switch", "caller", "callee",
                "setup_time", "connect_time", "release_time", "cause"}


# ---------------------------------------------------------------- phones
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


def _apply_phone_business_rules(value):
    if not isinstance(value, str) or not value:
        return None
    has_plus = value[0] == "+"
    digits = value[1:] if has_plus else value
    if not _ALL_DIGITS_RE.fullmatch(digits):
        return None
    if not has_plus:
        # international dial prefixes (00 = ITU, 011 = NANP exit code)
        if digits.startswith("011") and len(digits) >= 11:
            digits, has_plus = digits[3:], True
        elif digits.startswith("00") and len(digits) >= 9:
            digits, has_plus = digits[2:], True
    n = len(digits)
    if n <= 6:                      # service codes (911, 112 ...) and junk like "+1"
        return None
    if has_plus:
        normalized = "+" + digits
    elif n == 10:
        normalized = "+1" + digits
    elif n >= 11:
        normalized = "+" + digits
    else:
        return None
    if normalized[1] == "0":        # E.164 country code never starts with 0
        return None
    return normalized if len(normalized) - 1 <= 15 else None


# ------------------------------------------------------------ timestamps
def _parse_timestamp(value):
    if value is None or isinstance(value, bool) or not isinstance(value, (str, int, float)):
        return None
    text = str(value).strip()
    if not text:
        return None

    m = _EPOCH_RE.fullmatch(text)
    if m:
        scale = _EPOCH_SCALE.get(len(m.group(1)))
        if scale is not None:
            try:
                return datetime.fromtimestamp(float(text) / scale, tz=_UTC)
            except (OverflowError, OSError, ValueError):
                return None
        if "." in text:
            return None

    hm = _HOUR_OFFSET_RE.fullmatch(text)
    if hm:
        text = f"{hm.group(1)}{hm.group(2)}:00"
    try:
        if _LEGACY_TIMESTAMP_RE.fullmatch(text):
            ts = datetime.strptime(text, "%y%m%d%H%M%S%z")
        else:
            if text[-1] in "Zz":
                text = text[:-1] + "+00:00"
            ts = datetime.fromisoformat(text)
    except ValueError:
        return None
    if ts.tzinfo is None:
        return ts.replace(tzinfo=_UTC)
    return ts.astimezone(_UTC)


# ----------------------------------------------------------------- cause
def _normalize_cause(value):
    if value is None or isinstance(value, bool):
        return None
    if isinstance(value, int):
        return str(value)
    if isinstance(value, float):
        return str(int(value)) if value.is_integer() else None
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


# ------------------------------------------------- keys / json recovery
def _norm_key(value):
    return _KEY_NORM_RE.sub("", str(value).strip().lower())


def _flatten(value, parent=""):
    result = {}
    if isinstance(value, dict):
        for key, item in value.items():
            path = f"{parent}.{key}" if parent else str(key)
            if isinstance(item, dict):
                result.update(_flatten(item, path))
            else:
                result[path] = item
    elif parent:
        result[parent] = value
    return result


def _canonicalize(source):
    candidates = {}
    for path, value in _flatten(source).items():
        leaf = _norm_key(path.rsplit(".", 1)[-1])
        field = _FIELD_ALIASES.get(leaf, leaf)
        if field not in _CALL_FIELDS or value is None or value == "":
            continue
        candidates.setdefault(field, []).append(
            (leaf, _norm_key(path), repr(value), value))
    canonical = {}
    for field, options in candidates.items():
        exact = [o for o in options if o[0] == _norm_key(field)]
        canonical[field] = min(exact or options, key=lambda o: o[:3])[3]
    return canonical


def _rows_from_value(value):
    if isinstance(value, list):
        return [i for i in value if isinstance(i, dict)]
    if not isinstance(value, dict):
        return []
    for key in ("rows", "records", "items", "calls"):
        nested = value.get(key)
        if isinstance(nested, list):
            return [i for i in nested if isinstance(i, dict)]
    return [value]


def _decode_json(text):
    for _ in range(5):
        try:
            value = json.loads(text)
        except (ValueError, TypeError):
            return None, False
        if isinstance(value, str):
            text = value.strip()
            continue
        return value, True
    return None, False


def _repair_line_breaks(text):
    output, in_string, escaped = [], False, False
    for char in text:
        if in_string and char in "\r\n":
            continue
        output.append(char)
        if in_string:
            if escaped:
                escaped = False
            elif char == "\\":
                escaped = True
            elif char == '"':
                in_string = False
        elif char == '"':
            in_string = True
    return "".join(output)


def _extract_complete_objects(text):
    decoder = json.JSONDecoder()
    rows, object_depth, array_depth = [], 0, 0
    in_string = escaped = False
    index = last_end = 0
    while index < len(text):
        char = text[index]
        if not in_string and char == "{" and object_depth == 0 and array_depth <= 1:
            try:
                value, end = decoder.raw_decode(text, index)
            except ValueError:
                pass
            else:
                if isinstance(value, dict):
                    rows.append(value)
                    last_end = end
                    index = end
                    continue
        if in_string:
            if escaped:
                escaped = False
            elif char == "\\":
                escaped = True
            elif char == '"':
                in_string = False
        elif char == '"':
            in_string = True
        elif char == "{":
            object_depth += 1
        elif char == "}":
            object_depth = max(0, object_depth - 1)
        elif char == "[":
            array_depth += 1
        elif char == "]":
            array_depth = max(0, array_depth - 1)
        index += 1
    return rows, text[last_end:]


def _has_incomplete_structure(text):
    od = ad = 0
    in_string = escaped = False
    for char in text:
        if in_string:
            if escaped:
                escaped = False
            elif char == "\\":
                escaped = True
            elif char == '"':
                in_string = False
        elif char == '"':
            in_string = True
        elif char == "{":
            od += 1
        elif char == "}":
            od -= 1
        elif char == "[":
            ad += 1
        elif char == "]":
            ad -= 1
    return in_string or od > 0 or ad > 0


def _salvage_fields(text):
    fields = {}
    for m in _FIELD_RE.finditer(text):
        key, s, other = m.groups()
        try:
            fields[key] = json.loads(s if s is not None else other)
        except ValueError:
            continue
    return fields


# ---------------------------------------------------------------- entry
def _make_entry(src, full):
    """src: canonical dict. Returns (call_id, compact tuple) or None.

    tuple = (full, release_epoch, caller, callee, connected_at, talk_s, outcome)
    Only what the target needs is kept (no datetimes, no switch/setup_time).
    """
    rt = src.get("record_type")
    if not isinstance(rt, str) or rt.strip().upper() != "MOC":
        return None
    cid = src.get("call_id")
    if isinstance(cid, int) and not isinstance(cid, bool):
        cid = str(cid)
    if not isinstance(cid, str):
        return None
    cid = cid.strip()
    if not cid:
        return None

    connect = _parse_timestamp(src.get("connect_time"))
    release = _parse_timestamp(src.get("release_time"))
    cause = _normalize_cause(src.get("cause"))

    if connect is not None:
        outcome = "completed"
        connected_at = connect.strftime("%Y-%m-%dT%H:%M:%SZ")
        talk = None if release is None else max(0, int((release - connect).total_seconds()))
    else:
        connected_at = None
        talk = 0
        if cause == "17":
            outcome = "busy"
        elif cause in ("16", "18", "19"):
            outcome = "missed"
        else:
            outcome = "failed"

    caller = _apply_phone_business_rules(_normalize_phone(src.get("caller")))
    callee = _apply_phone_business_rules(_normalize_phone(src.get("callee")))
    rel = int(release.timestamp()) if release is not None else -1
    return cid, (full, rel, caller, callee, connected_at, talk, outcome)


class Handler:
    def __init__(self):
        self.records = {}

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

    def _slow(self, raw):
        text = _repair_line_breaks(raw.lstrip("\ufeff").strip())
        value, decoded = _decode_json(text)
        if decoded:
            rows, tail = _rows_from_value(value), ""
        else:
            rows, tail = _extract_complete_objects(text)
        for r in rows:
            self._store(_make_entry(_canonicalize(r), True))
        # each line stands alone: salvage a truncated tail, never glue lines
        if tail and (not rows or _has_incomplete_structure(tail)):
            fields = _salvage_fields(tail)
            if fields:
                self._store(_make_entry(_canonicalize(fields), False))

    def process(self, raw: str) -> list[dict]:
        if not isinstance(raw, str):
            return []
        try:
            try:
                obj = json.loads(raw)
            except ValueError:
                obj = None
            # fast path: clean flat record with canonical keys
            if (type(obj) is dict and "record_type" in obj and "call_id" in obj
                    and not any(type(v) is dict for v in obj.values())):
                self._store(_make_entry(obj, True))
            else:
                self._slow(raw)
        except Exception:
            pass
        return []

    def finalize(self) -> list[dict]:
        rows = []
        recs = self.records
        while recs:  # popitem frees stored tuples while output is built
            cid, (_, _, caller, callee, conn, talk, outcome) = recs.popitem()
            rows.append({"call_id": cid, "caller": caller, "callee": callee,
                         "connected_at": conn, "talk_s": talk, "outcome": outcome})
        rows.reverse()
        return rows
