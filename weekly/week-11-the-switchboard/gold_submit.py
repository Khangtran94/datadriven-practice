import json
import re
import unicodedata
from datetime import datetime, timedelta, timezone
from functools import lru_cache
 
 
_MISSING = frozenset(("", "-", "--", "null", "none", "nil", "n/a", "na", "nan",
                      "unknown", "undefined", "not available", "unset"))
_MOC = frozenset(("moc", "mo", "mocall", "mocallrecord", "mobileoriginated",
                  "mobileoriginatedcall", "originating", "originated",
                  "outbound", "outgoing", "outboundcall", "outgoingcall",
                  "mocpartial", "moccontinuation", "mocfinal"))
_NO_PICKUP = frozenset(("0", "0.0", "never", "unanswered", "not answered", "not connected"))
_DIRECT = frozenset(("record_type", "call_id", "caller", "callee",
                     "connect_time", "release_time", "cause"))
_WRAPPERS = frozenset(("cdr", "record", "payload", "data", "event", "call", "mocallrecord"))
_GROUPS = frozenset(("parties", "numbers", "timing", "times", "timestamps", "release",
                     "termination", "session", "details"))
_TYPE_KEYS = ("recordtype", "cdrtype", "calltype", "recordkind", "eventtype", "type", "kind")
_GENERIC_TYPES = frozenset(("voice", "call", "cdr", "record"))
_KEY = re.compile(r"[^a-z0-9]+")
_EXTENSION = re.compile(r"(?:\s*(?:ext(?:ension)?\.?|x|#)\s*[:=]?\s*[0-9]+)\s*$", re.I)
_OUTSIDE_LINE = re.compile(
    r"^[09](?:\s*[,;wWpP]+\s*|\s+(?=(?:011|00|\+)\s*[1-9]))"
)
_PHONE_SEPARATORS = re.compile(r"[\s().\-‐‑–—]+")
_PAUSE = re.compile(r"[,;]")
_PHONE_URI = re.compile(r"^(?:sips?|tel):", re.I)
_ESCAPED_PHONE = {"%2B": "+", "%2D": "-", "%28": "(", "%29": ")", "%20": " "}
_ESCAPE = re.compile(r"%[0-9a-fA-F]{2}")
_COMPACT = re.compile(r"([0-9]{12}|[0-9]{14})([.,][0-9]{1,6})?\s*(Z|[+-][0-9]{2}(?::?[0-9]{2})?)?", re.I)
_EPOCH_TEXT = re.compile(r"[0-9]{9,19}(?:\.[0-9]{1,9})?")
_UTC_SUFFIX = re.compile(r"\s+(?:UTC|GMT)$", re.I)
_OFFSET = re.compile(r"([+-])([0-9]{2})(?::?([0-9]{2}))?")
_CAUSE_LABEL = re.compile(r"(?:^|[;\s])(?:q\.?850\s*[:=/ ]\s*|cause\s*=\s*)([0-9]{1,3})(?=$|[;\s,()])", re.I)
_CAUSE_PREFIX = re.compile(r"([0-9]{1,3})(?:\s*\([^()]+\)|\s*[-:]\s*\D.*)?")
_NAMED_CAUSES = {"userbusy": 17, "busy": 17, "normalclearing": 16,
                 "normalcallclearing": 16, "noresponse": 18, "nouserresponding": 18,
                 "noanswer": 19, "nouseranswer": 19, "noanswerfromuser": 19}
_EPOCH = datetime(1970, 1, 1)
_US = 1_000_000
_MAX_US = 253_402_300_800_000_000
_TIME_BITS = _MAX_US.bit_length()
_TIME_MASK = (1 << _TIME_BITS) - 1
_PHONE_BITS = (10**15 - 1).bit_length()
_PHONE_MASK = (1 << _PHONE_BITS) - 1
_BAD_TIME = object()
 
 
def _key(value):
    return _KEY.sub("", value.lower())
 
 
def _pick(record, keys):
    for key in keys:
        if key in record:
            value = record[key]
            if value is not None and value != "":
                return value
    return None
 
 
def _fields(record):
    """Resolve aliases only within a call record and its known sections."""
    if record.get("record_type") == "MOC" and _DIRECT <= record.keys():
        return (record["call_id"], record["caller"], record["callee"],
                record["connect_time"], record["release_time"], record["cause"],
                _pick(record, ("utc_offset", "utc_offset_minutes", "timezone_offset", "tz_offset")))
 
    root = {_key(key): value for key, value in record.items()}
    flat = dict(root)
    implied_moc = False
    inner_kind = None
    for key, value in root.items():
        if key in _WRAPPERS and isinstance(value, dict):
            implied_moc |= key == "mocallrecord"
            inner = {_key(name): field for name, field in value.items()}
            if inner_kind is None:
                inner_kind = _pick(inner, _TYPE_KEYS)
            if key in ("call", "cdr", "record", "mocallrecord") and "id" in inner and "callid" not in inner:
                flat.setdefault("callid", inner["id"])
            for name, field in inner.items():
                flat.setdefault(name, field)
    for key, value in tuple(flat.items()):
        if key in _GROUPS and isinstance(value, dict):
            for name, field in value.items():
                flat.setdefault(_key(name), field)
 
    kind = _pick(flat, _TYPE_KEYS)
    if isinstance(kind, str) and _key(kind) in _GENERIC_TYPES and inner_kind is not None:
        kind = inner_kind
    if isinstance(kind, str):
        kind = _key(kind)
    elif type(kind) is int and kind == 0:
        kind = "0"
    if kind is None or (isinstance(kind, str) and kind in _GENERIC_TYPES):
        direction = _pick(flat, ("calldirection", "direction"))
        if isinstance(direction, str):
            kind = _key(direction)
            if kind in ("out", "orig"):
                kind = "moc"
        elif implied_moc and kind is None:
            kind = "moc"
    if not isinstance(kind, str) or (kind not in _MOC and kind != "0"):
        return None
 
    return (
        _pick(flat, ("callid", "callidentifier", "callreference", "callreferencenumber",
                     "callref", "calluuid", "uuid", "id")),
        _pick(flat, ("caller", "callingnumber", "callingpartynumber", "callingparty",
                     "calling", "callernumber", "originationnumber", "originator",
                     "orig", "aparty", "anum", "anumber", "ani", "src", "source", "from")),
        _pick(flat, ("callee", "callednumber", "calledpartynumber", "calledparty",
                     "called", "calleenumber", "destinationnumber", "dialednumber",
                     "diallednumber", "dialed", "dialled", "bparty", "bnum", "bnumber", "dnis",
                     "dest", "dst", "destination", "to")),
        _pick(flat, ("connecttime", "connectedat", "answertime", "answerat", "answeredat",
                     "connectts", "answerts", "connecttimestamp", "answertimestamp",
                     "connectms", "answerms", "connecttimems", "answertimems", "connectepochms", "answerepochms",
                     "connect", "answer", "pickup", "pickuptime")),
        _pick(flat, ("releasetime", "releasedat", "releaseat", "disconnecttime", "disconnectedat",
                     "endtime", "endat", "endedat", "stopat", "releaseepochms",
                     "releasems", "releasetimems", "endms", "releasets", "endts", "releasetimestamp",
                     "endtimestamp", "release", "disconnect", "end", "stop")),
        _pick(flat, ("cause", "causecode", "releasecause", "q850cause", "q850",
                     "disconnectcause", "causeforterm", "terminationcause")),
        _pick(flat, ("utcoffset", "timezoneoffset", "tzoffset", "utcoffsetminutes",
                     "offsetminutes", "timezone", "tz")),
    )
 
 
def _decode(raw):
    try:
        obj = json.loads(raw.lstrip("\ufeff") if raw.startswith("\ufeff") else raw)
        if isinstance(obj, str) and obj.lstrip().startswith("{"):
            obj = json.loads(obj)
    except (ValueError, RecursionError):
        return None
    return obj if isinstance(obj, dict) else None
 
 
def _international(digits):
    if 8 <= len(digits) <= 15 and digits[0] != "0" and (digits[0] != "1" or len(digits) == 11):
        return int(digits)
    return None
 
 
def _unescape_phone(match):
    code = match[0].upper()
    return _ESCAPED_PHONE.get(code, code)
 
 
def _phone(value, dialed=False):
    """Return the validated E.164 digits as an integer for compact storage."""
    if isinstance(value, dict):
        if value.get("withheld") is True or value.get("anonymous") is True:
            return None
        number = _pick(value, ("e164", "number", "digits", "address", "uri", "value"))
        country = _pick(value, ("country_code", "countryCode", "cc"))
        if type(country) is int and 1 <= country <= 999:
            country = str(country)
        if isinstance(country, str) and isinstance(number, str):
            country = country.lstrip("+")
            if re.fullmatch(r"[1-9][0-9]{0,2}", country) and not number.startswith(("+", "00", "011")):
                number = "+" + country + number
        value = number
    if type(value) is int and 0 < value < 10**18:
        value = str(value)
    elif type(value) is float and 0 < value < 10**15 and value.is_integer():
        value = str(int(value))
    if not isinstance(value, str) or not value or len(value) > 256:
        return None
    value = value.strip()
    if value.isascii():
        digits = value[1:] if value.startswith("+") else value
        if digits.isdigit() and value.startswith("+"):
            return _international(digits)
    else:
        value = unicodedata.normalize("NFKC", value)
        value = "".join(str(unicodedata.decimal(char)) if char.isdecimal() else char for char in value)
 
    if "<" in value and ">" in value:
        value = value.partition("<")[2].partition(">")[0].strip()
    uri = _PHONE_URI.match(value)
    if uri:
        value = value[uri.end():].split("?", 1)[0].split("@", 1)[0]
        if "%" in value:
            value = _ESCAPE.sub(_unescape_phone, value)
        value = value.split(";", 1)[0]
    if dialed:
        value = _OUTSIDE_LINE.sub("", value, count=1)
        if value.startswith(("*67", "*82")):
            value = value[3:].lstrip()
    value = _EXTENSION.sub("", value)
    if "," in value or ";" in value:
        value = _PAUSE.split(value, maxsplit=1)[0]
    # In an international dial string, a parenthesized zero is usually national
    # trunk notation. Italy's geographic numbers retain their leading zero.
    if "(0)" in value:
        prefix = _PHONE_SEPARATORS.sub("", value.partition("(0)")[0])
        if prefix.startswith(("+", "00", "011")) and prefix not in ("+39", "0039", "01139"):
            value = value.replace("(0)", "", 1)
    value = _PHONE_SEPARATORS.sub("", value)
    if value.startswith("+"):
        digits = value[1:]
        return _international(digits) if digits.isascii() and digits.isdigit() else None
    if not value.isascii() or not value.isdigit():
        return None
    if value.startswith("011"):
        return _international(value[3:])
    if value.startswith("00"):
        return _international(value[2:])
    if len(value) == 10 and value[0] in "23456789":
        return int("1" + value)
    if len(value) >= 11:
        return _international(value)
    return None
 
 
@lru_cache(maxsize=64)
def _tz(text):
    match = _OFFSET.fullmatch(text)
    if not match:
        return None
    sign, hours, minutes = match.groups()
    hours, minutes = int(hours), int(minutes or "0")
    if hours >= 24 or minutes >= 60:
        return None
    total = hours * 60 + minutes
    return timezone(timedelta(minutes=-total if sign == "-" else total))
 
 
def _row_timezone(value):
    if type(value) is int and -1440 < value < 1440:
        return timezone(timedelta(minutes=value))
    if isinstance(value, str):
        text = value.strip().upper().removeprefix("UTC").removeprefix("GMT").strip()
        return _tz(text)
    return None
 
 
def _epoch_micros(value):
    if value <= 0:
        return None if value == 0 else _BAD_TIME
    if value < 10**11:
        micros = int(value * _US)
    elif value < 10**14:
        micros = int(value * 1_000)
    elif value < 10**17:
        micros = int(value)
    else:
        micros = int(value // 1_000)
    return micros if micros < _MAX_US else _BAD_TIME
 
 
def _timestamp(value, default_zone=None):
    if isinstance(value, dict):
        zone = _pick(value, ("offset", "utc_offset", "offset_minutes", "timezone", "tz"))
        default_zone = _row_timezone(zone) or default_zone
        value = _pick(value, ("timestamp", "value", "iso", "epoch", "seconds", "ms", "local", "time"))
    if value is None:
        return None
    if type(value) in (int, float):
        return _epoch_micros(value) if 0 <= value < 10**21 else _BAD_TIME
    if not isinstance(value, str) or len(value) > 80:
        return _BAD_TIME
    value = value.strip()
    marker = value.lower()
    if marker in _MISSING or marker in _NO_PICKUP or value.startswith("0000-00-00"):
        return None
    try:
        match = _COMPACT.fullmatch(value)
        if match:
            digits, fraction, offset = match.groups()
            if not digits.strip("0"):
                return None
            if len(digits) == 12:
                digits = ("19" if digits[:2] >= "69" else "20") + digits
            value = (f"{digits[:4]}-{digits[4:6]}-{digits[6:8]}T"
                     f"{digits[8:10]}:{digits[10:12]}:{digits[12:14]}"
                     f"{fraction or ''}{(offset or '').upper()}")
        elif _EPOCH_TEXT.fullmatch(value):
            return _epoch_micros(float(value) if "." in value else int(value))
        else:
            value = _UTC_SUFFIX.sub("Z", value)
            if value.endswith("z"):
                value = value[:-1] + "Z"
            if len(value) < 15:
                return _BAD_TIME
        stamp = datetime.fromisoformat(value)
        tz = stamp.tzinfo or default_zone
        local = stamp.replace(tzinfo=None)
        delta = local - _EPOCH
        if tz is not None and tz is not timezone.utc:
            delta -= tz.utcoffset(stamp)
        micros = (delta.days * 86400 + delta.seconds) * _US + delta.microseconds
    except (ValueError, OverflowError):
        return _BAD_TIME
    if micros == 0:
        return None
    return micros if 0 < micros < _MAX_US else _BAD_TIME
 
 
def _cause(value):
    if isinstance(value, dict):
        value = _pick(value, ("q850", "code", "value", "cause"))
    if type(value) is int:
        return value if 0 <= value <= 127 else None
    if not isinstance(value, str) or len(value) > 200:
        return None
    text = value.strip()
    match = _CAUSE_PREFIX.fullmatch(text) or _CAUSE_LABEL.search(text)
    if match:
        code = int(match[1])
        return code if code <= 127 else None
    if re.fullmatch(r"0[xX][0-9a-fA-F]{1,2}", text):
        return int(text, 16) & 127
    return _NAMED_CAUSES.get(_key(text))
 
 
def _earlier(left, right):
    return right if left is None or (right is not None and right < left) else left
 
 
def _later(left, right):
    return right if left is None or (right is not None and right > left) else left
 
 
def _unpack_times(packed):
    return (packed >> _TIME_BITS) or None, (packed & _TIME_MASK) or None
 
 
@lru_cache(maxsize=8192)
def _utc_text(seconds):
    return (_EPOCH + timedelta(seconds=seconds)).isoformat(timespec="seconds") + "Z"
 
 
class _Row:
    # CPython shares attribute keys across instances; __dict__ is a plain dict.
    def __init__(self, call_id, caller, callee, connected_at, talk_s, outcome):
        self.call_id = call_id
        self.caller = caller
        self.callee = callee
        self.connected_at = connected_at
        self.talk_s = talk_s
        self.outcome = outcome
 
 
class Handler:
    def __init__(self):
        self.held = {}
 
    def process(self, raw: str) -> list[dict]:
        record = _decode(raw)
        if record is None:
            return []
        try:
            fields = _fields(record)
            if fields is None:
                return []
            call_id, raw_caller, raw_callee, raw_connected, raw_released, raw_cause, zone = fields
            if not isinstance(call_id, str) or call_id.strip().lower() in _MISSING:
                return []
            zone = _row_timezone(zone)
            connected = _timestamp(raw_connected, zone)
            released = _timestamp(raw_released, zone)
            caller, callee = _phone(raw_caller), _phone(raw_callee, dialed=True)
            cause = _cause(raw_cause)
        except (ValueError, TypeError, OverflowError):
            return []
        uncertain = connected is _BAD_TIME
        connected = None if uncertain else connected
        released = None if released is _BAD_TIME else released
        cause_time = released if cause is not None else None
 
        previous = self.held.get(call_id)
        if previous is not None:
            old_numbers, old_times = previous[:2]
            old_connected, old_released = _unpack_times(old_times)
            caller = (old_numbers >> _PHONE_BITS) or caller
            callee = (old_numbers & _PHONE_MASK) or callee
            connected = _earlier(old_connected, connected)
            released = _later(old_released, released)
            if connected is None:
                old_cause, old_cause_time, old_uncertain = previous[2:]
                uncertain = old_uncertain or uncertain
                if cause is None or (old_cause_time is not None and
                                     (cause_time is None or old_cause_time > cause_time)):
                    cause, cause_time = old_cause, old_cause_time
        # Zero marks a missing field in each of the two packed pairs.
        packed_times = ((connected or 0) << _TIME_BITS) | (released or 0)
        packed_numbers = ((caller or 0) << _PHONE_BITS) | (callee or 0)
        state = (packed_numbers, packed_times)
        # Once a pickup is known, the release cause cannot change the outcome.
        if connected is None:
            state += (cause, cause_time, uncertain)
        self.held[call_id] = state
        return []
 
    def finalize(self) -> list[dict]:
        rows = []
        durations = {}
        shrink_at = len(self.held) // 4 if len(self.held) >= 65_536 else -1
        while self.held:
            call_id, state = self.held.popitem()
            packed_numbers, packed_times = state[:2]
            caller = packed_numbers >> _PHONE_BITS
            callee = packed_numbers & _PHONE_MASK
            connected, released = _unpack_times(packed_times)
            if connected is None:
                cause, _, uncertain = state[2:]
                connected_at = None
                talk_s = None if uncertain else 0
                outcome = "busy" if cause == 17 else "missed" if cause in (16, 18, 19) else "failed"
            else:
                connected_at = _utc_text(connected // _US)
                talk_s = (released - connected) // _US if released is not None and released >= connected else None
                if talk_s is not None and 256 < talk_s <= 86_400:
                    talk_s = durations.setdefault(talk_s, talk_s)
                outcome = "completed"
            row = _Row(call_id, f"+{caller}" if caller else None, f"+{callee}" if callee else None,
                       connected_at, talk_s, outcome)
            rows.append(row.__dict__)
            if len(self.held) == shrink_at:
                # popitem releases entries while the dictionary keeps its table.
                self.held = dict(self.held.items())
        self.held.clear()
        rows.reverse()
        return rows
 
