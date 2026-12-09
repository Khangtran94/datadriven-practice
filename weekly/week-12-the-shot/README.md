# Week 12: The Shot

*Every machine on the factory floor keeps a running count of what it makes. Planning needs to know what each job produced.*

[The Gauntlet on DataDriven](https://datadriven.io/community/week-12)

You're a data engineer at a company that molds plastic parts. A machine closes a mold, fills it with plastic and opens it again: 1 cycle, called a shot, makes 1 part in each hollow of the mold, called a cavity. Planning needs 1 clean row per job, a run of 1 part: its shots, the parts it made, the scrap, when it started and how long it ran. The machine controllers provide shot_counts, a log of each machine's shot counter, read every 2 hours and whenever the job on the machine changes. The quality tablets provide scrap_tickets, a log with a row each time an operator books scrap against a job. The planning system provides jobs, a nightly snapshot of the jobs on the floor. Write the DAG that builds planning's table of the jobs run from 2026-11-06 to 2026-12-05.

## 1) Raw tables

#### A. SOURCE INVENTORY — TABLE RETENTION AND SAMPLE COUNTS

| Table | Contents and retention | Full-table rows | Sample rows |
|---|---|---:|---:|
| shot_counts | Machine-counter log, read every 2 hours and when jobs change; 1 UTC-day file copied the next morning; keeps the last 3 nights. | 61,909 | 17 |
| scrap_tickets | Log of operator scrap bookings; 1 UTC-day file copied the next morning; keeps the last 3 nights. | 9,410 | 3 |
| jobs | Nightly snapshot of jobs on the floor; keeps only the latest copy. | 28,683 | 15 |

## Result

| | |
|---|---|
| Score | 0.5867 |
| Rank | #3 of 3, top 100% |
| Points | +120 |
| Rows built | 5,791 of 7,168 |
| Work per raw row | 0.48x median |
| Statements | 4 |
| Scored | 2026-12-06 |

## Columns

| Column | Correct | Wrong | Missed |
|---|---:|---:|---:|
| `scrap_parts` | 58% | 1,661 | 1,377 |
| `shots` | 62% | 1,346 | 1,377 |
| `parts_made` | 62% | 1,346 | 1,377 |
| `run_hours` | 66% | 1,053 | 1,377 |
| `started_at` | 79% | 144 | 1,377 |
| `job` | 81% | 0 | 1,377 |
| `part` | 81% | 0 | 1,377 |

## What the tables held

Every condition in the data, ordered by what it cost. "Handled" means its records came through about as well as the rest of the run.

| Condition | Of tables | Recovered | Handled |
|---|---:|---:|:---:|
| A count that starts above 0 | 100.0% | 70% | yes |
| A job no longer on the floor | 95.3% | 70% | yes |
| Keyed on a number pad | 20.8% | 4% | no |
| Reads in more than 1 file | 37.9% | 66% | no |
| Scrap put on a scale | 29.2% | 69% | yes |
| Copied after the run began | 23.1% | 68% | yes |
| Time as a count of seconds | 21.8% | 68% | yes |
| A press under 2 tags | 9.3% | 43% | no |
| Time on a 1904 clock | 14.4% | 63% | no |
| A count below zero | 17.0% | 70% | yes |
| A job typed in by hand | 16.0% | 62% | no |
| A job keyed in late | 13.2% | 67% | yes |
| Polls that got no reply | 13.0% | 68% | yes |
| Scrap in pounds or grams | 10.3% | 63% | no |
| Set aside, then put back on | 9.0% | 59% | no |
| Run 2 of a job, keyed -2 | 6.3% | 50% | no |
| Lost power, back to 0 | 6.6% | 53% | no |
| Scrap by the shot | 8.0% | 62% | no |
| Scrap found days later | 8.1% | 68% | yes |
| Parts written ea or pc | 14.0% | 63% | no |
| Moved to a second press | 5.4% | 60% | no |
| Ran 1 short after a mold fix | 4.5% | 57% | no |
| Rolled past 65,535 to 0 | 5.2% | 68% | yes |
| Scrap taken back off | 5.5% | 70% | yes |
| The same ticket twice | 8.0% | 71% | yes |
| Flipped sign at 32,767 | 3.7% | 66% | no |
| A day the jobs list never came | 3.5% | 70% | yes |

### Why these happen

**A count that starts above 0.** The counter belongs to the machine. Nobody zeroes it for a new job, so a job starts wherever the last one stopped, and the job's shots are how far the counter ran while it was on, never what the counter says.

**A job no longer on the floor.** The planning system's snapshot holds the jobs on the floor today. A job that ended last week is on none of this week's snapshots, and its part, its cavities and its part weight are known only to a pipeline that kept the snapshots it was on.

**Keyed on a number pad.** The older machines' panels have a number pad and no letter keys, so the operator keys the job as its 6 digits. The planning system and the newer panels write the same job with its J.

**Reads in more than 1 file.** A job that runs past midnight has reads in 2 daily files, and a long one in 3. The files are kept 3 nights, so the first reads of a long job are gone before its last ones are copied: only a pipeline that keeps every read still holds the whole run.

**Scrap put on a scale.** Nobody counts a bin of small parts. The operator puts it on the scale and books the weight in kg; the parts are that weight over the weight of 1 part, which is on the planning system's snapshot in grams.

**Copied after the run began.** The copy job starts after the day's file closes, and on some mornings it starts hours late. That day's reads are first seen by the run after, between reads the pipeline has already taken, so a rise worked out once and never again is worked out from the wrong 2 reads.

**Time as a count of seconds.** On some machines the row for a poll is stamped by the data collector as a count of seconds since 1970, and the row for a job change by the panel as a date and time. As text the 2 forms do not sort by time, and the rise between 2 reads in the wrong order is not a rise.

**A press under 2 tags.** A plant that replaces its data collector runs the old one and the new one side by side for a few days. Both log every read of the same counter, and the new one writes the machine without the zeros: M-14 is M-014. Taken as 2 machines, each has the whole count, and the job is counted twice.

**Time on a 1904 clock.** 1 contractor wrote its data collector in a lab automation tool whose clock counts the seconds from 1904-01-01, not from 1970. Its polls are 10 digits like any other count of seconds and 2,082,844,800 more: 3878956680 is 2026-12-01. Read from 1970 they are 66 years ahead, after every job change the panel stamped, and no 2 reads of the machine are in their order.

**A count below zero.** 1 make of data collector reads the same 16 bit register as a signed number, so the upper half of its range shows as negative: 40,000 is written -25,536. The count is still running upward; a rule that drops a negative read, or takes the largest, loses the job.

**A job typed in by hand.** An operator books scrap on a tablet and types the job from the sheet clipped to the machine: in lower case, with a hyphen after the J, or as the 6 digits alone. It is the same job; as text it matches no job the planning system knows.

**A job keyed in late.** An operator starts the next job and keys it in at the panel when there is a moment, a poll or 2 later; until then the collector's rows show no job. The shift lead fixes the log the next day, and the fix is the same rows sent again with the job in a later file. A pipeline that keeps both, or keeps the first, starts the job late and short.

**Polls that got no reply.** When a controller does not reply, the collector still writes its row for the poll, with a counter of 0 and a quality that is not 192. It is not a read. Taken as one, the count seems to fall to 0 and then to jump by everything the machine has ever made.

**Scrap in pounds or grams.** Some plants' scales are set to pounds, and a bench scale for small parts reads grams. The tablet books what the scale shows with its unit, as that plant writes it: 4.05 lb, 4.05 lbs and 4.05 # are all 1,837 grams.

**Set aside, then put back on.** A job is taken off for a rush order and put back on the same machine when the rush is done. Between its 2 halves the counter ran for another job: the first read of the second half less the last read of the first is the rush job's shots, and the hours between are not its hours.

**Run 2 of a job, keyed -2.** A job that goes back on a machine is a second run of the same job, and on some panels the operator keys it with its run: J104233-2. The job is still J and its 6 digits. Read as another job, the second run's shots belong to no job on the plan, and the first run stands alone.

**Lost power, back to 0.** A controller that loses power comes back counting from 0. The read after it is lower than the one before, like a turn of the register, but a turn of the register leaves a small rise and a restart would be a rise of tens of thousands of shots in 2 hours, which no machine makes.

**Scrap by the shot.** The first shots after a mold goes in are thrown away whole, and the operator books them as shots, not parts. A shot is 1 part from every cavity running, so 5 shots on an 8 cavity mold are 40 parts of scrap.

**Scrap found days later.** Quality sorts a suspect lot days after the job ended and books what it rejects against the job. By then the job is off the floor and off the snapshot, and its figure has been written by every run since it ended.

**Parts written ea or pc.** Each plant set up its own tablets, and a count of parts is ea (each) at one plant and pc at another. A rule that knows only pcs reads those tickets as weights, or as nothing.

**Moved to a second press.** When a machine breaks down in the middle of a job, the mold is moved to the machine beside it and the job finishes there. Each machine has its own counter, so the job is 2 runs of 2 counters, and 1 series ordered by time mixes them.

**Ran 1 short after a mold fix.** A mold with a damaged cavity is pulled overnight, the cavity is blocked off, and the job goes back on making 1 part fewer per shot. The planning system shows the new count from the next snapshot; the shots before it were made on every cavity.

**Rolled past 65,535 to 0.** The controller keeps its count in a 16 bit register: after 65,535 comes 0. A machine that cycles every 5 seconds passes it every 4 days, in the middle of whatever job is on. The rise across it is the later read plus 65,536, less the earlier one.

**Scrap taken back off.** A ticket booked for too many parts is not edited. The operator books a second one with a negative count, and the scrap is the sum of the 2.

**The same ticket twice.** The copy job retries a file transfer it thinks has failed, and the file it already loaded is loaded again: the same ticket, the same stamp. Scrap added up from the rows is counted twice.

**Flipped sign at 32,767.** On the collector that reads the register as signed, the count climbs to 32,767 and the next shot shows -32,768. Nothing restarted: as a 16 bit number the rise across it is the difference, taken around the register.

**A day the jobs list never came.** On 1 morning the snapshot never came. The jobs that started that day were on the snapshot of the morning before, and a pipeline that looks only for the day's own snapshot finds none.

Concepts exercised: sqlBasicTypes, sqlCaseWhen, sqlCast, sqlCoalesce, sqlConcat, sqlConditionalAgg, sqlCte, sqlDateFormat, sqlDateTrunc, sqlDecimalType, sqlExtract, sqlGroupBy, sqlInList, sqlInequalityJoin, sqlInnerJoin, sqlIsNull, sqlLagLead, sqlLeftJoin, sqlLength, sqlLike, sqlLimit, sqlLowerUpper, sqlMinMax, sqlMultipleJoins, sqlMultipleWindows, sqlNullif, sqlOperatorPrecedence, sqlPartitionBy, sqlRegexMatch, sqlReplace, sqlRowNumber, sqlSelectFrom, sqlSelfJoin, sqlStringBuilding, sqlSubqueryIn, sqlSubqueryScalar, sqlSubstring, sqlSumAvg, sqlTimestampType, sqlTrim, sqlTryCast, sqlWhere, sqlWindowDedup

## Submission

The DAG that was graded is in [`dag.sql`](./dag.sql).
