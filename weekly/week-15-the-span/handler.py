import json
import math
import re
import unicodedata
from datetime import datetime, timezone
from decimal import Decimal

WINDOW = 200_000  # spans allowed to wait for a better report

KINDS = ("SERVER", "CLIENT", "INTERNAL", "PRODUCER", "CONSUMER")
KIND_MAP = {"1": "INTERNAL", "2": "SERVER", "3": "CLIENT", "4": "PRODUCER", "5": "CONSUMER",
                        **{k.lower(): k for k in KINDS}}

NULLS = frozenset({"", "null", "none", "nil", "nan", "n/a", "na", "undefined", "unknown",
                                     "-", "--", "?", "(null)", "<null>"})

# normalized key (lower case, letters and digits only) -> canonical field
ALIASES = {
        "trace_id": "traceid",
        "span_id": "spanid",
        "service": "service servicename svc appname localservicename localendpointservicename "
                             "processservicename resourceservicename",
        "name": "name operationname operation spanname",
        "kind": "kind spankind",
        "start": "starttime startedat startts starttimeunixnano starttimens starttimeus "
                         "starttimems starttimemicros starttimemillis startns startus startms "
                         "startunixnano start timestamp timestampus timestampms timestampns ts",
        "end": "endtime endedat endts endtimeunixnano endtimens endtimeus endtimems "
                     "endtimemicros endtimemillis endns endus endms endunixnano end finishtime",
        "duration": "duration durationms durationmillis durationus durationmicros durationns "
                                "durationnano durationnanos durations durationsec elapsed elapsedms "
                                "elapsedus elapsedns latency latencyms tookms",
        "status": "status statuscode otelstatuscode",
}
LOOKUP = {alias: field for field, al in ALIASES.items() for alias in al.split()}
PRIORITY = {alias: i for al in ALIASES.values() for i, alias in enumerate(al.split())}

# attribute keys (normalized)
HTTP_KEYS = ("httpresponsestatuscode", "httpstatuscode", "httpstatus", "responsestatuscode")
PATH_KEYS = ("httproute", "httptarget", "urlpath", "httppath", "httpurl", "urlfull")

LOG_KEYS = frozenset({"severity", "severitytext", "severitynumber", "body", "message", "msg",
                                            "metric", "metricname", "metrictype", "datapoints"})
LEVEL_KEYS = frozenset({"level", "loglevel"})  # some span adapters add these too
ATTR_KEYS = frozenset({"attributes", "tags", "attrs"})
WRAPPERS = frozenset({"span", "data", "payload", "record", "event", "after", "context",
                                            "spancontext", "localendpoint", "process", "resource", "log",
                                            "timing", "timings", "timestamps", "time"})

HEALTH_PATH = re.compile(
        r"(?:^|/)(?:healthz?|health[_-]?check|readyz?|readiness|livez?|liveness|ping|_health|"
        r"actuator/health(?:/\w+)?|health/(?:live|ready))/?$", re.I)
NON_ALNUM = re.compile(r"[^a-z0-9]")
HEX = re.compile(r"[0-9a-f]+")
THOUSANDS = re.compile(r"\d{1,3}(?:,\d{3}){2,}")
NUMBER = re.compile(r"[+-]?\d+(?:\.\d+)?(?:[eE][+-]?\d+)?")
ISO = re.compile(r"(\d{4})([-/]?)(\d\d)\2(\d\d)[T ](\d\d):?(\d\d):?(\d\d)(?:[.,](\d+))?"
                                 r"\s*(Z|UTC|GMT|[+-]\d\d(?::?\d\d)?)?(?:\s*UTC)?", re.I)
OTHER_TIMES = ("%a, %d %b %Y %H:%M:%S %z", "%a, %d %b %Y %H:%M:%S GMT", "%d/%b/%Y:%H:%M:%S %z")
CLOCK = re.compile(r"(\d+):([0-5]\d):([0-5]\d(?:\.\d+)?)")
GO_DUR = re.compile(r"(?:(\d+)h)?(?:(\d+)m)?(\d+(?:\.\d+)?)s")
ISO_DUR = re.compile(r"PT(?:(\d+)H)?(?:(\d+)M)?(?:(\d+(?:\.\d+)?)S)?", re.I)
UNIT_DUR = re.compile(r"(\d+(?:\.\d+)?)\s*(ns|us|µs|μs|ms|s)", re.I)
UNIT_NS = {"ns": 1, "us": 1_000, "µs": 1_000, "μs": 1_000, "ms": 1_000_000, "s": 1_000_000_000}
DECODER = json.JSONDecoder(strict=False)  # tolerates raw tabs inside strings


def nk(key):
        return NON_ALNUM.sub("", str(key).lower())


def text(v):
        """Padded / null-spelled scalar -> clean string or None."""
        if not isinstance(v, str):
                return None
        if not v.isascii():  # full-width and other localized digits / letters
                v = unicodedata.normalize("NFKC", v)
                v = "".join(str(unicodedata.decimal(c)) if c.isdecimal() else c for c in v)
        s = v.strip().strip("\ufeff\u200b").strip()
        return None if s.lower() in NULLS else s


B64 = {c: i for i, c in enumerate(
        "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/")}
B64.update({"-": 62, "_": 63})


def hex_id(v, size):
        """Any way a library prints an id (size = 16 or 32 hex chars) -> lower-case hex.
        Hex (0x, dashes, colons, upper case, lost leading zeros), decimal, base64, bytes."""
        if isinstance(v, dict):
                v = v.get("data")  # {"type": "Buffer", "data": [...]}
        if isinstance(v, list):
                if len(v) not in (8, size // 2) or not all(type(b) is int and 0 <= b <= 255 for b in v):
                        return None
                out = bytes(v).hex()
        elif type(v) is int:
                out = _from_int(v, size)
        else:
                s = text(v)
                if s is None:
                        return None
                h = s.lower()
                h = h[2:] if h.startswith("0x") else h.replace("-", "").replace(":", "")
                if HEX.fullmatch(h) and len(h) in (16, size):
                        out = h
                elif s.lstrip("-").isdigit() and len(s.lstrip("-")) >= 15:
                        out = _from_int(int(s), size)
                elif (b := _from_base64(s, size)) is not None:
                        out = b
                elif HEX.fullmatch(h) and size - 3 <= len(h) < size:
                        out = h.zfill(size)  # leading zeros dropped
                elif size == 32 and HEX.fullmatch(h) and 13 <= len(h) < 16:
                        out = h.zfill(16)
                else:
                        return None
        if out is None or len(out) not in (16, size) or not out.strip("0"):
                return None
        return out.zfill(size)


def _from_int(n, size):
        if abs(n) < 10 ** 14:  # a counter or a junk number, not a random 8-byte id
                return None
        if n < 0:  # signed 64 / 128 bit print
                n += 1 << (64 if n >= -(1 << 63) else 128)
        if not 0 < n < 1 << (size * 4):
                return None
        return format(n, "016x" if n < 1 << 64 else "032x")


def _from_base64(s, size):
        body = s.rstrip("=")
        for nbytes in (size // 2, 8):
                if len(body) == (nbytes * 8 + 5) // 6 and all(c in B64 for c in body):
                        n = 0
                        for c in body:
                                n = n * 64 + B64[c]
                        extra = len(body) * 6 - nbytes * 8
                        if n & ((1 << extra) - 1):
                                return None
                        return format(n >> extra, f"0{nbytes * 2}x")
        return None


def pair_ns(v):
        """[seconds, nanos] (JS HrTime) or {"seconds":, "nanos":} -> integer ns."""
        if isinstance(v, dict):
                v = [v.get("seconds", v.get("_seconds")),
                         v.get("nanos", v.get("_nanoseconds", v.get("nanoseconds", 0)))]
        if isinstance(v, list) and len(v) == 2:
                try:
                        sec, nano = int(v[0]), int(v[1])
                except (TypeError, ValueError):
                        return None
                if sec >= 0 and 0 <= nano < 1_000_000_000:
                        return sec * 1_000_000_000 + nano
        return None


def epoch_ns(v):
        """s / ms / us / ns, ISO and other texts, time pairs -> (integer ns, unit in ns)."""
        if isinstance(v, (list, dict)):
                ns = pair_ns(v)
                return (ns, 1) if ns else (None, None)
        if isinstance(v, bool) or v is None:
                return None, None
        if isinstance(v, str):
                s = text(v)
                if s is None:
                        return None, None
                if THOUSANDS.fullmatch(s):
                        s = s.replace(",", "")
                elif s.count(",") == 1 and NUMBER.fullmatch(s.replace(",", ".")):
                        s = s.replace(",", ".")
                if s.isdigit():
                        v = int(s)
                elif NUMBER.fullmatch(s):
                        v = Decimal(s)
                else:
                        return text_time_ns(s)
        elif isinstance(v, float):
                if not math.isfinite(v):
                        return None, None
                v = Decimal(repr(v))
        if not isinstance(v, (int, Decimal)) or not 0 < v < 10 ** 20:
                return None, None
        unit = 1 if v >= 10 ** 17 else 10 ** 3 if v >= 10 ** 14 else 10 ** 6 if v >= 10 ** 11 else 10 ** 9
        return int(v * unit), unit


def text_time_ns(s):
        m = ISO.fullmatch(s)
        frac = 0
        try:
                if m:
                        year, _, month, day, hour, minute, sec, digits, zone = m.groups()
                        year, hour = int(year), int(hour)
                        if year > 2400:  # Buddhist calendar
                                year -= 543
                        carry = 0
                        if hour == 24:
                                hour, carry = 0, 86400
                        zone = "+0000" if not zone or zone.upper() in ("Z", "UTC", "GMT") else zone
                        zone = zone.replace(":", "").ljust(5, "0")
                        stamp = datetime.fromisoformat(
                                f"{year:04d}-{month}-{day}T{hour:02d}:{minute}:{sec}{zone[:3]}:{zone[3:]}")
                        seconds = int(stamp.timestamp()) + carry
                        frac = int((digits or "")[:9].ljust(9, "0"))
                else:
                        for fmt in OTHER_TIMES:
                                try:
                                        stamp = datetime.strptime(s, fmt)
                                        break
                                except ValueError:
                                        continue
                        else:
                                return None, None
                        if stamp.tzinfo is None:
                                stamp = stamp.replace(tzinfo=timezone.utc)
                        seconds = int(stamp.timestamp())
        except (ValueError, OverflowError):
                return None, None
        return seconds * 1_000_000_000 + frac, 1_000_000


def duration_ns(key, v, start_unit):
        """Stopwatch value -> ns. Unit: from the value, else the key name, else the unit
        this library uses for its start stamp (1 library, 1 unit)."""
        if isinstance(v, (list, dict)):
                return pair_ns(v)
        if isinstance(v, bool) or v is None:
                return None
        if isinstance(v, str):
                s = text(v)
                if s is None:
                        return None
                if THOUSANDS.fullmatch(s):
                        s = s.replace(",", "")
                elif s.count(",") == 1 and "." not in s:
                        s = s.replace(",", ".")  # decimal comma
                if m := UNIT_DUR.fullmatch(s):
                        return int(Decimal(m.group(1)) * UNIT_NS[m.group(2).lower()])
                if (m := ISO_DUR.fullmatch(s)) and any(m.groups()) or (m := GO_DUR.fullmatch(s)) \
                                or (m := CLOCK.fullmatch(s)):
                        h, mi, sec = (Decimal(g or 0) for g in m.groups())
                        return int((h * 3600 + mi * 60 + sec) * 10 ** 9)
                if not NUMBER.fullmatch(s):
                        return None
                v = Decimal(s)
        elif isinstance(v, float):
                if not math.isfinite(v):
                        return None
                v = Decimal(repr(v))
        if not isinstance(v, (int, Decimal)) or not 0 <= v < 10 ** 20:
                return None
        if key.endswith(("ms", "millis")):
                unit = 10 ** 6
        elif key.endswith(("us", "micros")):
                unit = 10 ** 3
        elif key.endswith(("ns", "nano", "nanos")):
                unit = 1
        elif key.endswith(("durations", "sec")):
                unit = 10 ** 9
        else:
                unit = start_unit or 10 ** 6
        return int(v * unit)


def plain(v):
        """Unwrap OTLP typed values such as {"stringValue": "x"}."""
        if isinstance(v, dict) and len(v) == 1:
                key = next(iter(v))
                if key.endswith("Value"):
                        return v[key]
        return v


def read_attrs(v, out):
        """Attributes as an object, a list of {key, value}, or a JSON string."""
        if isinstance(v, str) and v.lstrip()[:1] in ("{", "["):
                try:
                        v = DECODER.decode(v)
                except ValueError:
                        return
        if isinstance(v, dict):
                for k, x in v.items():
                        out[nk(k)] = plain(x)
        elif isinstance(v, list):
                for item in v:
                        if isinstance(item, dict) and "key" in item:
                                out[nk(item["key"])] = plain(item.get("value"))


class Handler:
        def __init__(self):
                self.done = set()       # span ids already emitted or ruled out
                self.waiting = {}       # span id -> (rank, trace, service, kind, start_s, dur_us, error)
                self.services = {}      # one shared copy of every service name
                self.seconds = {}       # one shared copy of every start second
                self.carry = None       # first half of a line broken in the middle

        def process(self, raw):
                out = []
                try:
                        if isinstance(raw, bytes):
                                raw = raw.decode("utf-8", "replace")
                        carry, self.carry = self.carry, None
                        if carry and raw.lstrip()[:1] != "{":
                                records, partial = self.normalize_line(carry + raw)
                                if records and not partial:
                                        raw = carry + raw
                        records, partial = self.normalize_line(raw)
                        if partial:
                                self.carry = raw
                        for record in records:
                                try:
                                        self._take(record, partial, out)
                                except Exception:
                                        continue
                except Exception:
                        pass
                return out

        def finalize(self):
                out = []
                while self.waiting:
                        sid, state = self.waiting.popitem()
                        out.append(self._row(sid, state))
                return out

        def _take(self, record, partial, out):
                fields, attrs = self._fields(record)
                span = hex_id(fields["span_id"][1], 16) if "span_id" in fields else None
                if span is None:
                        return
                sid = int(span, 16)
                if sid in self.done:
                        return
                if self._is_signal(record, fields, attrs):
                        return

                value = {f: pair[1] for f, pair in fields.items()}
                start, start_unit = epoch_ns(value.get("start"))
                end, _ = epoch_ns(value.get("end"))
                dur = None
                if "duration" in fields:
                        dur = duration_ns(*fields["duration"][:2], start_unit)
                if start is None and "start" not in fields and end is None and dur is None:
                        return  # no timing at all: not a span report
                if self._is_health(value.get("name"), attrs):
                        self.done.add(sid)
                        self.waiting.pop(sid, None)
                        return

                if end is not None and start is not None:
                        dur = end - start if end >= start else None
                elif start is None and end is not None and dur is not None:
                        start = end - dur
                ended = dur is not None

                kind_raw = value.get("kind")
                if kind_raw is None:
                        kind_raw = attrs.get("spankind")
                if kind_raw is None or (isinstance(kind_raw, str) and text(kind_raw) is None):
                        kind = "INTERNAL"
                else:
                        k = str(kind_raw).strip().lower().replace("span_kind_", "").replace("spankind.", "")
                        kind = KIND_MAP.get(k)

                service = text(value.get("service")) or text(attrs.get("servicename"))
                if service:
                        service = service.lower()
                        service = self.services.setdefault(service, service)
                trace = hex_id(value.get("trace_id"), 32)
                second = None
                if start is not None:
                        second = start // 1_000_000_000
                        second = self.seconds.setdefault(second, second)

                # SERVER side first, then a whole line over a cut one, then ended over started
                rank = (kind == "SERVER") * 4 + (not partial) * 2 + ended
                old = self.waiting.get(sid)
                if old is not None and rank < old[0]:
                        return
                state = (rank, int(trace, 16) if trace else None, service, kind, second,
                                 (dur + 500) // 1000 if ended else None,
                                 self._is_error(kind, value.get("status"), attrs))
                if rank == 7:  # finished SERVER span from a whole line: final
                        self.waiting.pop(sid, None)
                        self.done.add(sid)
                        out.append(self._row(sid, state))
                        return
                self.waiting[sid] = state
                if len(self.waiting) > WINDOW:
                        oldest = next(iter(self.waiting))
                        self.done.add(oldest)
                        out.append(self._row(oldest, self.waiting.pop(oldest)))
                        # keep the insertion-ordered dict from filling with deleted slots
                        if len(self.done) % WINDOW == 0:
                                self.waiting = dict(self.waiting)

        def _fields(self, record):
                """Flat canonical fields {field: (raw key, value)} and merged attributes."""
                fields, attrs = {}, {}
                queue = [("", record)]
                for prefix, node in queue:  # breadth first, so shallow keys win
                        for key, v in node.items():
                                k = nk(key)
                                if k in ATTR_KEYS:
                                        read_attrs(v, attrs)
                                        continue
                                if isinstance(v, dict) and k == "service":
                                        v = v.get("name")
                                if isinstance(v, dict) and k == "http":  # {"http": {"status_code": 503}}
                                        for a, b in v.items():
                                                if isinstance(b, dict):
                                                        for c, d in b.items():
                                                                attrs["http" + nk(a) + nk(c)] = d
                                                else:
                                                        attrs["http" + nk(a)] = b
                                        continue
                                timed = LOOKUP.get(k) in ("start", "end", "duration") and pair_ns(v) is not None
                                printed = LOOKUP.get(k) in ("span_id", "trace_id")
                                if isinstance(v, dict) and k != "status" and not timed and not printed \
                                                and len(queue) < 12:
                                        if k in WRAPPERS:
                                                queue.append((k, v))
                                        continue
                                if isinstance(v, str) and k in WRAPPERS and v.lstrip()[:1] == "{":
                                        try:
                                                queue.append((k, DECODER.decode(v)))
                                        except ValueError:
                                                pass
                                        continue
                                if k.startswith("http"):  # HTTP fields written next to the span fields
                                        attrs[k] = v
                                        continue
                                if str(key).startswith(("attributes.", "tags.")):
                                        attrs[nk(str(key).split(".", 1)[1])] = v
                                        continue
                                alias = prefix + k if prefix + k in LOOKUP else k
                                field = LOOKUP.get(alias)
                                if not field:
                                        continue
                                # a usable value beats an empty one, then alias priority, then depth
                                empty = v is None or isinstance(v, str) and text(v) is None
                                rank = (empty, PRIORITY[alias], len(prefix) > 0, k)
                                if field not in fields or rank < fields[field][2]:
                                        fields[field] = (k, v, rank)
                # Zipkin style: "id" is the span id when a trace id sits beside it
                if "span_id" not in fields and "trace_id" in fields and "id" in record:
                        fields["span_id"] = ("id", record["id"], None)
                return fields, attrs

        @staticmethod
        def _is_signal(record, fields, attrs):
                """Log and metric lines share the pipe and may even carry a span_id."""
                kind = str(record.get("signal") or record.get("type") or "").lower()
                if kind in ("log", "logs", "metric", "metrics"):
                        return True
                if "kind" in fields or "spankind" in attrs or {"start", "end"} <= fields.keys():
                        return False  # clearly a span
                keys = {nk(k) for k, v in record.items() if not isinstance(v, dict)}
                if keys & LOG_KEYS:
                        return True
                return bool(keys & LEVEL_KEYS) and not {"end", "duration"} & fields.keys()

        @staticmethod
        def _is_health(name, attrs):
                for key in PATH_KEYS:
                        path = text(attrs.get(key))
                        if path:
                                path = path.split("?", 1)[0]
                                if "://" in path:
                                        path = "/" + path.split("://", 1)[1].partition("/")[2]
                                if HEALTH_PATH.search(path):
                                        return True
                agent = str(attrs.get("useragentoriginal") or attrs.get("httpuseragent") or "").lower()
                if agent.startswith(("kube-probe", "elb-healthchecker", "googlehc")):
                        return True
                if "grpc.health." in str(attrs.get("rpcservice") or "").lower():
                        return True
                name = (text(name) or "").lower()
                if "grpc.health." in name or name.replace("-", "").replace("_", "") in ("healthcheck", "health"):
                        return True
                target = name.split()[-1] if name else ""
                return target.startswith("/") and bool(HEALTH_PATH.search(target))

        @staticmethod
        def _is_error(kind, status, attrs):
                for key in HTTP_KEYS:
                        s = str(attrs.get(key, "")).strip()
                        m = re.match(r"\d{3}(?!\d)", s)  # 503, "503", 503.0, "503 Service Unavailable"
                        s = m.group() if m else ""
                        if s and 100 <= int(s) <= 599:
                                code = int(s)
                                return code >= 500 or (code >= 400 and kind == "CLIENT")
                if isinstance(status, dict):
                        status = status.get("code", status.get("status_code"))
                for mark in (status, attrs.get("otelstatuscode")):
                        s = str(mark).strip().lower()
                        if s in ("2", "error", "status_code_error", "statuscode.error"):
                                return True
                flag = attrs.get("error")  # Zipkin / Jaeger error tag
                if flag is None or flag is False:
                        return False
                return str(flag).strip().lower() not in ("false", "0", "null", "none")

        @staticmethod
        def _row(sid, state):
                _, trace, service, kind, second, dur_us, error = state
                started = None
                if second is not None:
                        try:
                                started = datetime.fromtimestamp(second, timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
                        except (ValueError, OverflowError, OSError):
                                pass
                return {
                        "span_id": f"{sid:016x}",
                        "trace_id": None if trace is None else f"{trace:032x}",
                        "service": service,
                        "kind": kind,
                        "started_at": started,
                        "duration_ms": None if dur_us is None else f"{dur_us // 1000}.{dur_us % 1000:03d}",
                        "error": error,
                }

        def normalize_line(self, raw):
                """Raw text -> (list of record dicts, cut flag). Handles BOM, log prefix, trailing
                junk, doubly serialized JSON, several objects per line, batches and cut lines."""
                if not isinstance(raw, str):
                        return [], False
                s = raw.strip().lstrip("\ufeff").strip()
                items, partial = [], False
                for _ in range(3):  # JSON serialized twice
                        if s[:1] != '"':
                                break
                        try:
                                s = str(DECODER.decode(s)).strip()
                        except ValueError:
                                break
                pos = s.find("{") if s[:1] != "[" else 0
                if pos >= 0:  # a brace inside the log prefix is not the start of the record
                        pos = self._first_object(s, pos)
                while 0 <= pos < len(s):
                        try:
                                obj, end = DECODER.raw_decode(s, pos)
                        except ValueError:
                                if not items:
                                        obj = self._repair(s[pos:])
                                        if obj is not None:
                                                items, partial = [obj], True
                                        else:
                                                partial = True
                                break
                        items.extend(obj if isinstance(obj, list) else [obj])
                        pos = s.find("{", end)
                records = []
                for item in self._unpack_otlp(items):
                        if not isinstance(item, dict):
                                continue
                        batch = item.get("spans")
                        if isinstance(batch, list):
                                shared = {k: v for k, v in item.items() if k != "spans"}
                                records.extend({**shared, **x} for x in batch if isinstance(x, dict))
                        else:
                                records.append(item)
                return records, partial

        @staticmethod
        def _first_object(s, first):
                """Position of the record: the first brace, or a later one holding a whole span."""
                pos = first
                for _ in range(4):
                        try:
                                obj = DECODER.raw_decode(s, pos)[0]
                        except ValueError:
                                pass
                        else:
                                if pos == first or (isinstance(obj, dict) and
                                                                        {"span_id", "spanId", "resourceSpans", "data", "span"} & obj.keys()):
                                        return pos
                        pos = s.find("{", pos + 1)
                        if pos < 0:
                                break
                return first

        @staticmethod
        def _unpack_otlp(items):
                """resourceSpans -> scopeSpans -> spans, keeping the resource on every span."""
                for item in items:
                        if not isinstance(item, dict) or not isinstance(item.get("resourceSpans"), list):
                                yield item
                                continue
                        for block in item["resourceSpans"]:
                                if not isinstance(block, dict):
                                        continue
                                for scope in block.get("scopeSpans") or []:
                                        for span in (scope or {}).get("spans") or []:
                                                if isinstance(span, dict):
                                                        yield {**span, "resource": block.get("resource")}

        @staticmethod
        def _repair(s):
                """Cut a truncated object back to its last complete value and close the braces."""
                cut = len(s)
                for _ in range(8):
                        cut = s.rfind(",", 0, cut)
                        if cut <= 0:
                                return None
                        for tail in ("}", "}}", "}}}"):
                                try:
                                        obj = DECODER.decode(s[:cut] + tail)
                                except ValueError:
                                        continue
                                if isinstance(obj, dict):
                                        return obj
                return None
