# Design decisions and lessons

## 1. Read the score before designing

| Outcome | Points | Consequence |
|---|---|---|
| Right value (a right null counts) | +1 | emit every row you can get right |
| Null where the source held a value | 0 | uncertainty is cheap |
| Wrong value | -1 | do not guess below ~50% confidence |
| Row that should not exist, or a second row for a key | -2 | one emission per key, no invented keys |

Ties are broken by work per record, so keep per-line work small.

## 2. Emit and memory patterns

- **Default: first copy wins, emit at once.** State = `set(hash(key))`, 8 bytes per key plus set overhead (about 65 MB per million keys).
- **Newest wins** forces holding rows until the end (a later copy may replace an earlier one and you may emit only once). Hold compact tuples, build dicts in `finalize`, pop as you go so memory falls while the list grows.
- **Dependent rows** (value comes from a later line, e.g. next sign-in): hold a compact tuple per device or key, resolve when the answer arrives. Add a closeness limit for early answers when late data can change them (The Tap: 600 s).
- **Week 4 lesson:** all state in dicts per record plus emit-everything-in-finalize ran out of memory at the last record and scored 0. Measure at 1M lines, assume the platform needs about 1.3x your local number, and prefer tuples over dicts for held state.
- Free big structures at the start of `finalize` (retry set, history) before building the output list.
- Run the shared `normalize_line` first; truncated or odd lines become `partial` rows that only survive if no complete copy arrives.

## 3. Late data and ordering

Streams are ordered by arrival, not by event time. If a rule depends on order ("next", "previous", "latest"):

1. Compute an event time per row.
2. Resolve with the information seen so far only when a late line cannot change the answer, or when the cost of waiting is too high.
3. Build an oracle test: generate events with known truth, shuffle by arrival with long and short delays, compare. The Tap: early resolution was 0.9% wrong with harsh delays; the 600 s limit cut it to 0.13% with no memory pain.

## 4. Test strategy

1. Sample rows from the DOC must match exactly.
2. One case per DOC sentence (story and Notes). The hidden data is whatever the DOC's mess paragraph and Notes hint at.
3. Every structure wrapper (key order, camel, upper, kebab, nested, prefix, double encoded, repr, split in two lines, truncated).
4. Duplicate checks: a key may appear once, even when copies differ.
5. Random combinations of wrappers and value mutations.
6. 1M-line run: time under 10 min (aim for under 1 min), memory under 512 MB.
7. Re-run everything after each rule change; a fix for one condition often moves another.

## 5. Things that cost points before

| Week | What happened | Rule |
|---|---|---|
| 1 | 854,938 second rows for keys already emitted; class-level dict shared state | one emission per key; state on `self` |
| 2 | Wrong codec/bitrate/duration units; rung from width not height | read the DOC's reason paragraph for each unit |
| 3 | Local time labels, interval start vs end, estimates vs real reads | conventions are per source; rank quality |
| 4 | Score 0, memory | never hold everything; measure memory |
| 10 | 60,340 second rows, 9,855 rows with no matching record | emit once; never emit an invented key |
| 11 | Parts closed later, zero-as-no-time, local time with offsets | merge parts; 0 can be a sentinel |
| The Tap | 0.8539, #2 | contract-literal nulls, diff of device stamps, next-sign-in attribution, shared skeleton |

## 6. Guesses to log every week

Write each guess in the reply ("`3.4` becomes `3.4.0`", "unknown event name is null") so the score can be checked against the DOC's condition table afterwards, then update `condition_catalog.md`.
