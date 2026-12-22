---
week: 14
folder: week-14-the-tap
title: The Tap
format: python
domain: Product analytics - mobile and web event tracking
difficulty: 5
yoe_problem: 5-7
yoe_you: 4-6 (medium)
yoe_gold: 6-9
confidence_you: medium
score: 0.8539
rank: 2/9
analysis: yes
---

# Week 14: The Tap - Problem overview

Python handler · score 0.8539, rank #2 of 9 `[measured]` · analysis: [Claude_Analysis.md](./Claude_Analysis.md)

## 1. The problem in one paragraph

iPhone, Android and web apps send every user action to a collector, which writes one line per event. Analytics needs **1 clean row per event**: `event_id, event_name, event_time, user_id, device_id, platform, app_version`. The hard part: phone clocks are wrong, a signed-out event belongs to whoever signs in next on that device, and years of app releases write the same value in different ways.

## 2. Domain and real-world context

Product analytics tracking. Real pipelines deal with the same things: retries that resend events, offline uploads, identity stitching from anonymous to signed-in, and SDK versions that never get upgraded.

## 3. Difficulty: 5/5

37 data conditions `[measured]`, 7 output columns, 930,444 expected records `[measured]`. They interact: a bad `user_id` or time also breaks the sign-in matching of other rows `[inferred]`.

## 4. Problems the data throws at you

1. **Names:** OS names as platform (30.5%), tracking-plan names (14.6%), other casings (13.3%), build glued to version (21.2%).
2. **Time:** other units (29.9%), `queue_ms` (15%), wrong phone clock (20.7%), 12-hour clock, Buddhist or Japanese years.
3. **Identity:** upper-case UUIDs (39.1%), placeholder device ids (8.1%), anonymous id as user (7.1%), formatted numbers.
4. **Delivery:** retries, late uploads, pixel GET lines.

## 5. Data-engineering concepts to know

| Concept | Here | Search keywords |
|---|---|---|
| Deduplication | retries share an `event_id` | `idempotency` |
| Identity stitching | name earlier anonymous rows | `identity resolution` |
| Clock skew correction | collector time minus device wait | `event time vs processing time` |
| Bounded state | hold rows without holding everything | `watermark` |

## 6. Estimated years of experience (YoE) `[inferred]`

| | Range | Confidence | Deciding evidence |
|---|---|---|---|
| Problem | 5-7 | medium | skew, stitching, streaming state |
| Your code | 4-6 | medium | layered parser, per-device sign-in runs (L433-489), memoized cleaners |
| Gold code | 6-9 | medium | watermark flush, bisect anchors, wide locale coverage |

These describe the level of the problem and the code, not a person.

## 7. Common traps

- Using the phone's clock as the event time.
- Treating any non-empty `user_id` as a user.
- Reading the text `"false"` as a set debug flag.
- Giving the next person's rows to the last user after sign-out.

## 8. Mindset difference (you vs gold)

Your structure is sound and compact (a shared parse layer, then value cleaning). The gold is **broader on spellings**: placeholders, locales, pixel lines. Both miss `queue_ms`. The next step for you is checking each README condition against one input line.

## 9. Matching interview questions

1. **(mid)** How do you dedupe at-least-once delivery? *Hint: a stable event id.*
2. **(senior)** The device clock is two days off. How do you recover the event time? *Hint: the difference of two readings of the same clock.*
3. **(senior)** When is it safe to emit an anonymous event? *Hint: after its sign-in, or when a watermark passes.*

## 10. Learning path

Value normalization → event time and skew → identity stitching → watermarks.

- **Exercise 1:** clean `12.345.678`, `1.2345678E7`, `$device:abc`. Check: two ids and one null.
- **Exercise 2:** write 3 lines (anonymous, sign-in, anonymous after sign-out). Check: only the first gets the user.

## 11. Links

- [Claude_Analysis.md](./Claude_Analysis.md)
- [The Gauntlet - Week 14](https://datadriven.io/community/week-14)
