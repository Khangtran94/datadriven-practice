# Week 14: The Tap

*An app logs every tap on the phone it happened on. Analytics needs 1 row per event: what happened, when, and who did it.*

[The Gauntlet on DataDriven](https://datadriven.io/community/week-14)

You're a data engineer at a company whose app runs on iPhones, on Android phones and on the web. Each app logs what people do in it (a screen opened, a search, a purchase) and sends every event to a collector, which writes 1 JSON line per event. The analytics team counts users and measures sign-ups and sales from those events, and needs 1 clean row for each. Write the code that turns the collector's log into that table.

## Result

| | |
|---|---|
| Score | 0.8539 |
| Rank | #2 of 9, top 22% |
| Points | +150 |
| Records recovered | 914,656 of 930,444 |
| Work per record | 4.5x median |
| Statements | 447 |
| Scored | 2026-12-20 |

610 rows matched no record. Together they cost 1,220 points.

## Columns

| Column | Correct | Wrong | Missed |
|---|---:|---:|---:|
| `user_id` | 79% | 180,437 | 16,609 |
| `event_time` | 80% | 165,919 | 15,788 |
| `event_name` | 83% | 0 | 157,372 |
| `device_id` | 98% | 2,415 | 15,788 |
| `event_id` | 98% | 0 | 15,788 |
| `platform` | 98% | 0 | 15,788 |
| `app_version` | 98% | 0 | 15,788 |

## What the stream held

Every condition in the data, ordered by what it cost. "Handled" means its records came through about as well as the rest of the run.

| Condition | Of stream | Recovered | Handled |
|---|---:|---:|:---:|
| The OS under its own name | 30.5% | 78% | no |
| Times in other units | 29.9% | 82% | no |
| Build number glued on | 21.2% | 81% | no |
| The wait in a key of its own | 15.0% | 75% | no |
| Upper case ids | 39.1% | 90% | yes |
| Names from a tracking plan | 14.6% | 75% | no |
| The flag as text | 14.3% | 77% | no |
| Names in Title Case | 19.4% | 88% | yes |
| Names in other casings | 13.3% | 84% | no |
| Key order changes | 30.0% | 92% | yes |
| An id that is no id | 8.1% | 78% | no |
| Times written as text | 10.3% | 84% | no |
| An anonymous id as the user | 7.1% | 76% | no |
| Pixel GET lines | 1.5% | 0% | no |
| The user id as a float | 8.5% | 81% | no |
| Only a build number | 7.9% | 79% | no |
| The phone clock is off | 20.7% | 96% | yes |
| Thousands marks in an id | 5.5% | 86% | no |
| A 12 hour clock | 2.5% | 69% | no |
| Collector bookkeeping fields | 10.0% | 92% | yes |
| Named by a later sign in | 7.4% | 90% | yes |
| navigator.platform on the web | 9.8% | 94% | yes |
| No send time at all | 3.9% | 86% | no |
| Sent hours or days late | 5.2% | 92% | yes |
| Sent again by a retry | 3.0% | 91% | yes |
| Names off the list | 4.3% | 93% | yes |
| Numerals of another alphabet | 1.3% | 80% | no |
| After someone signs out | 1.9% | 89% | yes |
| Turkish i and I | 0.6% | 79% | no |
| Clock reset in between | 3.6% | 96% | yes |
| Year 2569 or year 0008 | 0.6% | 82% | no |
| A UUID run together | 1.4% | 97% | yes |
| A word where the user goes | 0.6% | 95% | yes |
| Keys in camelCase | 2.5% | 100% | yes |
| User id as a number | 15.7% | 100% | yes |

### Why these happen

**The OS under its own name.** The older mobile releases filled the platform from the operating system, which names itself iOS, iPhone OS or iPadOS depending on the device and the year, and Android with a capital.

**Times in other units.** Android and browsers count time in milliseconds, and the first iOS releases sent the system's seconds with a fraction. Some releases built the number into the record as a string.

**Build number glued on.** Each store keeps 2 numbers for a binary, the release people see and the build that was uploaded, and older releases of the SDK sent both in 1 string: 3.4.1 (2041), 3.4.1+30401. The older web releases put a v in front.

**The wait in a key of its own.** 4 of the older mobile releases never stamped the upload. They counted how long each event sat in the queue and sent that as queue_ms, the way offline hits have long been reported to analytics collectors. It is the wait itself, free of the phone's clock, and the event happened that long before the collector's time.

**Upper case ids.** iOS prints a UUID in upper case and every other platform in lower case. They are the same 128 bits.

**Names from a tracking plan.** The older iOS releases were written against the tracking plan, which follows the industry's object and action convention in the past tense: Application Opened, Products Searched, Product Added, Order Completed, Signed In. They are the same 8 events under the plan's names.

**The flag as text.** Older releases wrote the development flag as 0 or 1, or as the text false or true. A check that asks only whether the value is empty reads the text false as set and drops a real user's events.

**Names in Title Case.** The web app names its events the way its tracking plan lists them, in Title Case with spaces. Screen View is screen_view.

**Names in other casings.** The older web and Android releases kept their language's own convention for a constant: screenView in JavaScript, SCREEN_VIEW in Java.

**Key order changes.** JSON objects are unordered, and each SDK builds the record from a map. Key order carries no meaning and should never be relied on.

**An id that is no id.** The older iOS releases took the phone's advertising id as the device id, and iOS hands every app the same id of all zeros when the owner limits tracking. A visitor who refuses the consent banner is sent with the id withheld, and a release that could not read an id wrote a word. An id that thousands of installs share joins them into 1 device, and their owners into 1 user.

**Times written as text.** Some older releases format the time as ISO 8601 text on the device: the iOS ones with the system's date formatter, the web ones with the browser's own, which adds milliseconds.

**An anonymous id as the user.** Several analytics SDKs keep 1 identity field: it holds the install's own id until someone signs in, and the user's id after. Releases built that way write the device id, or $device: and the device id, where the user id goes. Read as a user, every signed-out install becomes a user of its own, and its events are never given to the person who signs in next.

**Pixel GET lines.** A browser with scripts blocked cannot run the SDK, so the page carries an invisible image whose address holds the event's fields. The collector logs that request line as it came: no JSON, no device clock, the values percent-encoded.

**The user id as a float.** The older Android releases held the user id in a floating point number. Written as a number it is 12345678.0, and printed as text Java switches to scientific notation from 10 million up: 1.2345678E7. All 8 digits are still there.

**Only a build number.** The first mobile releases read the wrong one of the store's 2 numbers and sent the build. 2041 does not say which release it was built from, and nothing in the record does.

**The phone clock is off.** A phone's clock is set by its owner, by a carrier, or by nothing since its battery last died, so a share of devices run minutes, hours or years off. The error is the same when the event is logged and when it is sent, so the gap between those 2 readings is still the true wait, and the collector's own clock less that wait is when the event happened.

**Thousands marks in an id.** A number formatted for display takes the owner's separators: 12,345,678 in English, 12.345.678 in German, 1,23,45,678 on a phone set to an Indian locale, a narrow space in French, Arabic-Indic digits in Arabic. 2 releases formatted the user id that way before sending it. Every digit is still there.

**A 12 hour clock.** On iOS an owner's choice of a 12 hour clock overrides a fixed format string unless the formatter is pinned to a fixed locale: the hours lose their padding and AM or PM appears before the Z. 1:43:45 PM is 13:43:45.

**Collector bookkeeping fields.** The collector adds what it knows about the request: the country of the address, which collector took it, the upload it came in. They describe how the event travelled and do not belong in the table.

**Named by a later sign in.** The sign-in is a line of its own, later in the log. The rows before it on the same device are not finished until it arrives.

**navigator.platform on the web.** The older web releases filled the platform from the browser, which answers with the machine it runs on: MacIntel, Win32, Linux armv8l on an Android phone, iPhone in Safari. A later release read the operating system out of the user agent instead, so a visit from a phone's browser says iOS or Android, the same words the 2 mobile apps use. The event still came from the web app, and the SDK that logged it says so.

**No send time at all.** The oldest Android release stamped the event and never the upload: the key is left out, null, 0 or an empty string. With 1 device reading there is no wait to measure, and a lone device reading comes from a clock nobody can check.

**Sent hours or days late.** An app used on a plane or in a tunnel keeps its events and sends them when the phone is next online, hours or days later. The collector's time is then far from the event's, and only the wait measured on the device brings it back.

**Sent again by a retry.** An SDK that gets no reply sends the upload again, and the collector may have written the first one already. The event id is made once on the device so that the 2 copies can be told to be 1 event.

**Names off the list.** The apps log more than the 8 events analytics models: pushes opened, experiments shown, tutorial steps. They are real events with real rows, and their name is outside the list.

**Numerals of another alphabet.** Formatting a number or a date with the device's own locale writes the owner's digits. A phone set to Arabic sends its times and its release number in Arabic-Indic numerals, which are still digits, 0 to 9.

**After someone signs out.** A tablet at home is shared. After a sign-out the events carry no user until the next sign-in, which is often someone else, and sometimes never comes. A table that remembers the device's last user gives the next person's first minutes to the person before them.

**Turkish i and I.** Upper-casing a name with the phone's own locale follows that language's alphabet. Turkish has a dotted and a dotless i, so on a phone set to Turkish screen_view becomes SCREEN_VİEW, with a letter that is not the I of any other phone.

**Clock reset in between.** A phone that starts with a dead clock logs events dated 1970 or 2000 until the network sets the time, and an owner who moved the clock forward moves it back. When that happens between the event and its upload, the 2 device readings no longer share an error: the wait comes out below 0, or longer than the SDK keeps an event at all. No wait can be read from such a record, and the collector's time is all that is known.

**Year 2569 or year 0008.** A date formatter that is not pinned to a fixed locale writes the year of the owner's calendar: 2569 on a phone set to the Buddhist calendar, 0008 on one set to the Japanese calendar, where 2026 is year 8 of the era. Both device readings carry the same year, so the wait between them is still right.

**A UUID run together.** 1 web release stripped the hyphens from its UUIDs to save bytes. The 32 characters are the same id, and a row keyed on them as written matches nothing.

**A word where the user goes.** A page that builds the record before anyone has signed in turns nothing into text: undefined, null, anonymous, 0, -1. Kept as an id, it makes 1 very active user out of every visitor who never signed in.

**Keys in camelCase.** The 2 oldest web releases sent the record with JavaScript's own key names: eventId, userId, clientTs. The collector passes a record through as it came and adds received_at under its own name, so 1 line carries both conventions.

**User id as a number.** The Android app holds the user id as a number and writes it as one. It is the same id the other apps write as text.

Concepts exercised: pyArithmetic, pyBooleanOps, pyBreakContinue, pyClassBasic, pyClassMethods, pyCsvJson, pyDataTypes, pyDecorators, pyDictComprehension, pyDictCreate, pyDictIterate, pyDictMethods, pyDictNested, pyDunderMethods, pyEnumerate, pyExceptionTypes, pyForBasic, pyFuncDef, pyGuardClauses, pyIfElse, pyIterators, pyJsonHandling, pyListCreate, pyListModify, pyMathOps, pyModules, pyNestedComprehensions, pyNestedLoops, pyRecursion, pyRegex, pySetOperations, pySets, pySlicing, pyStackQueue, pyStringBasic, pyStringFormat, pyStringMethods, pyStringSplitJoin, pyTernary, pyTryExcept, pyTuples, pyTypeConversion, pyUnpacking, pyVariables, pyWhileLoops

## Submission

The handler that was graded is in [`handler.py`](./handler.py).
