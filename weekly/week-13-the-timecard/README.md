# Week 13: The Timecard

*Hourly staff swipe a badge at the door when they start work and when they stop. Payroll needs to know what each week came to.*

[The Gauntlet on DataDriven](https://datadriven.io/community/week-13)

You're a data engineer at a company that runs warehouses. Hourly staff swipe a badge at a time clock when they start work, when they stop, and around their meal break. Payroll needs 1 clean row per employee per week: the days and hours worked, the overtime, the punches still waiting for a partner, and the hourly rate. The time clocks provide punches, a log with a row for every swipe. The timekeeping app provides timecard_edits, a log with a row each time a manager adds a punch someone forgot or deletes one made by mistake. The HR system provides staff, a nightly snapshot of everyone on the payroll with their badge and pay rate. Write the DAG that builds payroll's table for the 4 weeks from 2026-11-15 to 2026-12-12.

## Result

| | |
|---|---|
| Score | 0.4183 |
| Rank | #3 of 4, top 75% |
| Points | +120 |
| Rows built | 1,098 of 1,670 |
| Work per raw row | 1.0x median |
| Statements | 7 |
| Scored | 2026-12-13 |

60 rows matched no record. Together they cost 120 points.

## Columns

| Column | Correct | Wrong | Missed |
|---|---:|---:|---:|
| `hours_worked` | 36% | 503 | 572 |
| `overtime_hours` | 46% | 335 | 572 |
| `days_worked` | 48% | 290 | 572 |
| `unpaired_punches` | 53% | 210 | 572 |
| `employee_id` | 66% | 0 | 572 |
| `week_start` | 66% | 0 | 572 |
| `hourly_rate` | 66% | 0 | 572 |

## What the tables held

Every condition in the data, ordered by what it cost. "Handled" means its records came through about as well as the rest of the run.

| Condition | Of tables | Recovered | Handled |
|---|---:|---:|:---:|
| A meal in the middle | 80.6% | 52% | no |
| Copied after the run began | 67.5% | 54% | yes |
| Badge with zeros in front | 24.3% | 13% | no |
| A paid rest break | 37.2% | 47% | no |
| MEAL_OUT and MEAL_IN | 30.4% | 42% | no |
| The same swipe twice | 30.0% | 55% | yes |
| A badge with a code in front | 11.9% | 12% | no |
| Put in by hand, days later | 26.6% | 62% | yes |
| A punch with no partner | 19.7% | 50% | no |
| A badge with a second owner | 12.9% | 25% | no |
| A shift past midnight | 17.8% | 52% | yes |
| Time on a 12 hour clock | 19.8% | 61% | yes |
| A punch struck out later | 14.8% | 56% | yes |
| No longer on HR's list | 11.6% | 43% | no |
| IN pressed on the way out | 13.8% | 53% | yes |
| Non-exempt, with a rate | 6.2% | 0% | no |
| A lost badge, a new number | 8.8% | 61% | yes |
| A night shift over 2 weeks | 6.2% | 48% | no |
| A raise keyed in early | 7.5% | 58% | yes |
| A raise keyed in late | 6.2% | 55% | yes |
| An edit with no E on the id | 4.4% | 52% | no |
| A clock that was offline | 5.6% | 70% | yes |

### Why these happen

**A meal in the middle.** An unpaid meal is an OUT and an IN in the middle of a shift, so 1 day at work is 2 pairs of punches. The first swipe of the day to the last is the time at the building, never the time paid.

**Copied after the run began.** The copy job starts after the day's file closes, and on some mornings it starts hours late. That day's punches are first seen by the run after, and a pipeline that reads only the night's own day never sees them.

**Badge with zeros in front.** 1 model of clock writes the badge as the 8 digits its reader holds, zeros in front. HR writes the number printed on the card. As text the 2 never match.

**A paid rest break.** The newest clocks also have a button for the 10 or 15 minute rest break. A rest break is paid time, so BREAK_OUT and BREAK_IN change nothing: read as an OUT and an IN, they take the break out of the hours.

**MEAL_OUT and MEAL_IN.** The newest clocks have a button for the meal break. A meal is unpaid, so MEAL_OUT stops the clock like an OUT and MEAL_IN starts it like an IN; read as neither, the meal is paid.

**The same swipe twice.** Someone who is not sure the clock took the swipe swipes again, and the clock writes both: the same badge, the same button, the same minute, 2 ids. Left in, the second one has no partner, or it splits a pair.

**A badge with a code in front.** A proximity card holds the company's code, the same on every card the company buys, and the card's own number, which is the one printed on it and the one HR keys in. Some clocks' readers hand over both as 1 number, the code above the card number's 20 bits: 1825689169 is card 118353. The badge is the remainder by 1,048,576, and read whole it is a badge HR never listed: nobody.

**Put in by hand, days later.** A manager goes through the week's missing punches and adds each one in the timekeeping app, a day or 5 after the shift. The edit names the person, the direction and the time, and counts as if the clock had written it. By then the day's own file is gone from the 3 nights kept.

**A punch with no partner.** People forget to punch. The shift is real, but a clock cannot say when it ended, so it pays nothing until a manager adds the punch, and the punch left over is what payroll chases. Pairing by counting (the first with the second, the third with the fourth) puts every later punch of the week with the wrong partner.

**A badge with a second owner.** When someone leaves, HR takes the badge back and gives it to a later new hire. The clock only ever writes the badge, so the same number is 2 people a few weeks apart, and a swipe belongs to whoever HR showed holding it at the time.

**A shift past midnight.** A night shift starts one evening and ends the next morning. It is 1 shift, on the day it started, and pairing the punches of each calendar day apart leaves an IN at night and an OUT at dawn with no partner.

**Time on a 12 hour clock.** The oldest clocks write the time the way their display shows it: 11/16/2026 07:58 AM. As text it sorts by month and then by hour, so a timeline in the order of the text is no timeline. The hour after midnight is 12 AM and the hour after noon is 12 PM: 12:07 AM is 00:07.

**A punch struck out later.** A punch made by mistake is deleted in the timekeeping app days later. The clock's row is never changed: the edit says which punch never happened, and the pairs on both sides of it close up.

**No longer on HR's list.** HR's snapshot holds the people on the payroll today. Someone who left in the second week is on none of the later snapshots, and their badge and their rate are known only to a pipeline that kept the snapshots they were on.

**IN pressed on the way out.** At the end of a shift someone presses IN again. The clock writes what was pressed, so the day shows 2 INs and no OUT, and neither has a partner. The manager's fix is 2 edits: the IN deleted and an OUT added at the same minute.

**Non-exempt, with a rate.** HR's newer records give the pay type in the labor law's words. Non-exempt staff are owed overtime and are paid by the hour (the row carries their rate); exempt staff are salaried. A filter on the word hourly drops every week of the people hired since.

**A lost badge, a new number.** A lost badge is replaced with a new one, and HR's snapshot shows only the number held today. The swipes of the old badge are still that person's, and nothing on today's snapshot says so.

**A night shift over 2 weeks.** A shift that starts on the last night of the week ends on the first morning of the next. All of it belongs to the week it started in: by the day of each punch, its hours fall in neither.

**A raise keyed in early.** HR keys a raise in a week or 2 before it starts. From that morning the snapshot shows the new rate beside a date still to come, and the weeks before that date are paid at the old rate, which only the earlier snapshots held.

**A raise keyed in late.** A raise approved late is keyed in after the day it starts. The weeks since that day were already on snapshots at the old rate; the rate in effect is the one whose date had come.

**An edit with no E on the id.** Some sites still run the timekeeping app's older release, which writes an employee as payroll's number, the 6 digits with no E. It is the same person, and as text it matches nobody HR knows, so the manager's corrections for that site are never applied.

**A clock that was offline.** A clock that loses its network keeps its punches and sends them when it is back, a morning or 2 after the rest of that day's file. A shift that looked open, or a day that looked empty, is filled in after a run has already written the week.

Concepts exercised: sqlAggregateOver, sqlBasicTypes, sqlCaseWhen, sqlCast, sqlCoalesce, sqlConcat, sqlConditionalAgg, sqlCount, sqlCountDistinct, sqlCte, sqlDateFormat, sqlDateTrunc, sqlDateVsTimestamp, sqlDistinct, sqlExtract, sqlGroupBy, sqlInList, sqlInnerJoin, sqlIsNull, sqlLagLead, sqlLeftJoin, sqlLength, sqlLike, sqlLimit, sqlLowerUpper, sqlMinMax, sqlMultipleJoins, sqlMultipleWindows, sqlNullif, sqlOperatorPrecedence, sqlOrderBy, sqlPartitionBy, sqlReplace, sqlRowNumber, sqlSelectFrom, sqlSelfJoin, sqlStringBuilding, sqlSubqueryScalar, sqlSubstring, sqlSumAvg, sqlTimestampType, sqlTrim, sqlUnion, sqlWhere, sqlWindowDedup, sqlWindowFrame

## Submission

The DAG that was graded is in [`dag.sql`](./dag.sql).
