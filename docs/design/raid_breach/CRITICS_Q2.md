# Critics on Mock Q round 2, Strike and Fade (2026-12-19)

Reviews: D:/rc_tmp/critics_q2/c1..c3/REVIEW.md. Nine raids by hand (three clean), 111 turns, then bots. c1 replayed one turn after a refused order.
None was told about round 1 or its scores.

| | decisions | theme | cohesion | payoff | counterplay | clarity | tension | pacing | fun |
|---|---|---|---|---|---|---|---|---|---|
| c1 tactics / stealth | 7 | 7.5 | 6.5 | 6 | 6.5 | 4.5 | 7 | 5.5 | 6.5 |
| c2 tower defense | 7.5 | 7.5 | 7 | 7 | 7.5 | 5.5 | 6.5 | 5.5 | 7 |
| c3 roguelike | 7.5 | 7.5 | 6.5 | 7 | 7 | 4.5 | 6.5 | 5 | 6.5 |

**Mean fun 6.7** (round 1: 5.8; Mock P's best after 15 rounds: 7.17). Turns: 54 hard (49%), 30 obvious (27%), 27 empty (24%); round 1 had 30 / 24 / 46%.

## Findings
- **The hunt costs something real (all three):** hunt and searches off lifts clean raids 58 to 77%. They split on the feel: "mostly fun, not a tax" (c3), "a real
  cost, not yet a danger" (c2), "mostly a tax" (c1). Bots are almost never caught, because the ring says so first. **Leading squads away was the best moment for
  all three.**
- **Settled too early (c2, c3; c1 finds the opening turns dead):** in 45 bot raids the last 5 of 11.8 turns no longer change the penalty.
- **One axis (all three):** every job reads "+N turns"; only the earliest squad matters. The Hacker is the weakest cell.
- **The maze counts (c1: 58% clean planned, 32 random, 27 none)** but few spots work (about 3 of 45, c2) and it fades by turn 8.
- **File order is thin (all three):** choosing well saves about 0.4 penalty points (c1); evidence can be dumped into Plans by switching files for a strike (c2).
- **Labels and unwritten rules (all three):** clarity is the lowest score. "+N turns" hides which squad sets the arrival.
- **Bug (c1), fixed:** on a turn when a squad would arrive, the squads after it showed "wait". `intents()` now moves them all; a check covers it.
- No lock: look-ahead 58% clean, greedy 32%.
- Keep: places that work once, outcomes named on the rings, leading squads away, held-back tricks.

## Verdict
All three: worth developing. Estimates: 7-7.5 with polish, about 8 (c1, c3) or 8-8.5 (c2) with one structural change: hunted cells act (c1: Draw Off, hand over the heat),
a getaway at the end (c2), vanish on any turn plus prizes (c3). c3's early vanish and c1's "raid goes on after the first arrival" break designer rulings of
2026-12-19 (no leaving before the evidence is burned; one unit ends the raid).

## Ideas
**All three separately: burned places, closed streets and wary squads stay on the district map for the next raid** (fits the owed scars proposal). Others: a suspicion map
you can feed (c2), let a squad in with planted evidence (c2), the corp builds a face from sightings (c3), frame job: carry files to a rival's address (c3), busy
streets as cover (c1).
