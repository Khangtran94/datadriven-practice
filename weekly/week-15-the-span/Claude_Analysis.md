# Week 15: The Span: handler.py vs gold_submit.py

Score 0.8747, rank #4 of 16, +60 points, 811,521 of 864,431 records, 6.4x median work, 477 statements `[measured]`. 2,911 rows matched no record (5,822 points) `[measured]`.

Evidence tags: `[measured]` README, `[inferred]` from reading code, `[estimate]` local synthetic test, `[not available]`, `[untested]`.

## Impact ranking

| # | Area | README evidence `[measured]` | Gap vs gold |
|---|---|---|---|
| 1 | .NET dump: W3C id as span id, kind from 0 | 5.5% of stream, 0% recovered | id: gold handles. kind: neither |
| 2 | X-Ray and 2-half trace ids | 10.3% at 85%, 6.5% at 79%; 64,470 wrong trace_id | gold handles |
| 3 | Real service name | 83,636 wrong service; dependency 71%, namespace 89% | neither handles the alias tags |
| 4 | Unnamed service, nested status code | 1.8% at 86%, 5.3% at 84% | gold handles |

The per-column counts cannot be split exactly between these causes `[inferred]`. "Times as text" (9.3%, 40% recovered) is probably mostly the .NET dump, since losing 5.5 of 9.3 points leaves about 41% `[inferred]`.

## 1. .NET Activity dump

**Your code** and **Before** (handler.py L99-116)
```python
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
```
**Gold code** (gold_submit.py L239-245)
```python
    m = _XRAY.fullmatch(s)
    if m:
        s = m.group(1) + m.group(2)
    else:
        m = _TRACEPARENT.fullmatch(s)
        if m:
            s = m.group(1 if nib == 32 else 2)
```
**Example input:** `"span_id": "00-<32 hex>-<16 hex>-01", "kind": 1`

**Your behavior:** dashes are removed, the result is 55 characters, the span is dropped.
**Gold behavior:** reads the third part as the span id; kind 1 is read as INTERNAL.

**Why it matters:** the whole row is lost, all 7 columns.

**After**
```python
if m := W3C.fullmatch(s):
        s = m.group(1 if size == 32 else 2)
elif size == 32 and (m := XRAY.fullmatch(s)):
        s = m.group(1) + m.group(2)
```
```python
# .NET dumps: whole W3C id as span id, kind counted from 0
if type(kind_raw) is int and W3C.fullmatch(str(fields["span_id"][1]).strip()):
        kind = dict(enumerate(("INTERNAL", "SERVER", "CLIENT", "PRODUCER", "CONSUMER"))).get(kind_raw)
```
**How it works:** a W3C-shaped id is split first. A numeric kind on such a record uses the .NET scale (0 Internal, 1 Server). Add `W3C` and `XRAY` regexes above `hex_id`: `W3C = re.compile(r"[0-9a-f]{2}-([0-9a-f]{32})-([0-9a-f]{16})-[0-9a-f]{2}", re.I)`.

**Proof** `[estimate]`: synthetic stream, 3 seeds, 3,000 lines per case in total; fully correct rows old 0/3000, gold 0/3000 (kind wrong), new 3000/3000. The .NET key names in the real feed are not known, so test records used the documented keys.

## 2. Trace ids: X-Ray and 2 halves

**Your code** and **Before** (handler.py L375-375)
```python
                trace = hex_id(value.get("trace_id"), 32)
```
**Gold code** (gold_submit.py L1095-1101)
```python
        if trace < _TWO64:  # the upper half in a field of its own
            high = _id(got.get("trace_hi"), 16, siblings)
            if high is None:
                tid = got.get("@tid")
                high = int(tid, 16) if tid.__class__ is str and len(tid) == 16 and _HEX.fullmatch(tid) else None
            if high is not None:
                trace |= high << 64
```
**Example input:** `"1-6940b3a0-5c0e4f1a9b7d3e2f8a6c4b1d"  |  "trace_id": "<decimal>", "meta": {"_dd.p.tid": "<16 hex>"}`

**Your behavior:** X-Ray becomes 33 characters and is rejected; `meta` is never read, so the high half is lost.
**Gold behavior:** handles both.

**Why it matters:** trace_id is your weakest column: 78% correct `[measured]`.

**After**
```python
elif size == 32 and (m := XRAY.fullmatch(s)):
        s = m.group(1) + m.group(2)
```
```python
high = str(attrs.get("ddptid") or "").strip().lower()
if trace and trace[:16] == "0" * 16 and len(high) == 16 and HEX.fullmatch(high):
        trace = high + trace[16:]
```
```python
XRAY = re.compile(r"1-([0-9a-f]{8})-([0-9a-f]{24})", re.I)
ATTR_KEYS = frozenset({"attributes", "tags", "attrs", "meta"})
```
**How it works:** the X-Ray version and dashes are stripped. `meta` is read like attributes, and the high half replaces the zero padding.

**Proof** `[estimate]`: synthetic stream, 3 seeds, 3,000 lines per case in total; X-Ray old 0/3000, new 3000/3000. Halves old 0/3000, gold 2997/3000, new 3000/3000.

## 3. The real service name

**Your code** and **Before** (handler.py L371-374)
```python
                service = text(value.get("service")) or text(attrs.get("servicename"))
                if service:
                        service = service.lower()
                        service = self.services.setdefault(service, service)
```
**Gold code** `[not available]`: the gold has no rule for this

**Example input:** `"service": "tax.shop", "attributes": {"istio.canonical_service": "tax"}`

**Your behavior:** keeps `tax.shop`, `tax-redis`, or the pod name.
**Gold behavior:** does the same `[inferred]`.

**Why it matters:** 83,636 wrong `service` values `[measured]`; this is where you can pass the winner.

**After**
```python
printed = text(value.get("service")) or text(attrs.get("servicename"))
pod_of = text(attrs.get("k8sdeploymentname")) or text(record.get("k8s.deployment.name"))
if pod_of and printed and printed.lower().startswith(pod_of.lower() + "-"):
        printed = pod_of  # only a pod's hostname is replaced
service = text(attrs.get("ddbaseservice")) or text(attrs.get("istiocanonicalservice")) or printed
```
**How it works:** the vendor's and the mesh's own tags win. The deployment name replaces the printed name only when that name starts with `<deployment>-`, so normal names stay.

**Proof** `[estimate]`: synthetic stream, 3 seeds, 3,000 lines per case in total; dependency, namespace and pod cases: old 0/3000, gold 0/3000, new 3000/3000 each. How many of the 83,636 this recovers is unknown.

## 4. Unnamed service and nested status code

**Your code** and **Before** (handler.py L279-292)
```python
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
```
**Gold code** (gold_submit.py L533-534)
```python
    # unknown_service[:process] is what OpenTelemetry writes when nobody set a name.
    return None if s in _NO_VALUE or s.startswith(("unknown_service", "unknown-service")) else s
```
**Example input:** `"service": "unknown_service:java"  |  "attributes": {"http": {"response": {"status": 503}}}`

**Your behavior:** keeps the placeholder as a name; the nested block stays one dict value, so the code is never seen.
**Gold behavior:** returns null for the placeholder and flattens nested attributes.

**Why it matters:** wrong `service` and wrong `error`.

**After**
```python
x = plain(x)
if nk(k) == "http" and isinstance(x, dict):
        for a, b in x.items():
                for c, d in (b.items() if isinstance(b, dict) else [("", b)]):
                        out["http" + nk(a) + nk(c)] = d
else:
        out[nk(k)] = x
```
```python
if service and service.lower().startswith("unknown_service"):
        service = None
if service:
        service = service.lower()
        service = self.services.setdefault(service, service)
```
```python
HTTP_KEYS = ("httpresponsestatuscode", "httpstatuscode", "httpstatus", "responsestatuscode", "httpresponsestatus")
```
**How it works:** nested `http` blocks are flattened to one key such as `httpresponsestatus`, which is now a known code key. The placeholder becomes null.

**Proof** `[estimate]`: synthetic stream, 3 seeds, 3,000 lines per case in total; unnamed old 0/3000, new 3000/3000. Nested code old 0/3000, new 3000/3000.

## Cost of the change `[estimate]`

100,000 synthetic lines: 3.19 s before, about 3.6 s after; peak traced memory 56 MB before, 62 MB after. Plain base records stayed 3000/3000.

## Not compared

- Gold has no result table in the repo, so its per-condition recovery is `[not available]`.
- The 2,911 extra rows: cause not established. The gold's health-check patterns are wider (L600-616), which may be part of it `[inferred]`, `[untested]`.
- "A length and no end" (75% recovered) is only partly explained by the .NET dump.

## Recommended pattern

Keep your structure. Put each new spelling in one small rule (id shape, tag name), and write one input line per README condition before submitting.
