# Critics on Mock Q, Strike and Fade (2026-12-19)

Reviews: D:/rc_tmp/critics_q1/c1..c3/REVIEW.md. Nine raids by hand (two clean), 305 turns, no take-backs (c1 kept one move after a mistaken
preview), then bots.

| | decisions | theme | cohesion | payoff | counterplay | clarity | tension | pacing | fun |
|---|---|---|---|---|---|---|---|---|---|
| c1 tactics / stealth | 6.5 | 7 | 6.5 | 6.5 | 6 | 5 | 6 | 4.5 | 5.5 |
| c2 tower defense | 6.5 | 6 | 6.5 | 7.5 | 6.5 | 5 | 7 | 5 | 6.5 |
| c3 roguelike | 6 | 6 | 6.5 | 5.5 | 5 | 5.5 | 6.5 | 4 | 5.5 |

**Mean fun 5.8** for a first version (Mock P: 5.8 at the start of its loop, best 7.17). Turns: 93 hard (30%), 72 obvious (24%), 140 empty (46%).

## Findings
- **Twice too long (all three):** 27-41 turns, nearly half empty. All propose 12-20 turns.
- **The hunt is no danger (c1, c3):** with chases off the look-ahead bot's clean rate does not change (53 and 53%; 40 and 40%).
  Courtyards and instant cooling make cells safe turrets; "nobody fades". c2 disagrees in part: baiting squads is the signature verb, but too
  cheap (one cell pulled four squads). c3 measured the same: it leaves 11.8 evidence with chases, 23.2 without, so being hunted helps you.
- **The four cells do the same job (c2, c3):** all buy squad-turns. c1: the Fixer's loud call is the strongest by far (53% clean with
  it, 6% without); c2's small sample shows less.
- **The maze works (all three):** it sets up the strikes (evidence left 9 planned, 23 random, 29 none, c2), but nobody touches it after the
  start and planning is a longest-path puzzle.
- **An endless stall (c3):** one Fixer repeating a loud call held a raid for 40 turns.
- **The penalty is close to pass or fail (all three):** 3 and 24 left cost the same, and the text reads as if less left hurts more.
- **Hidden numbers (all three):** turns-to-site ignores chases; quiet strikes halve a later loud one without saying so.
- No lock: best bot about 40-55% clean.
- Keep: leading squads away, exact routes with announced events, bunching squads for one loud strike, the analyst.

## Verdict
All three: worth one more round, with a stop condition: if chases still do not matter, or it still plays as one convoy, drop it. Ceiling
estimates with one structural change: about 8 (c1, pursuit at the center), 8 (c2, two burn points), 7-7.5 (c3, a hideout works once).

## Ideas
**All three, separately: evidence as named files whose burning order you choose,** so what is left decides the penalty. Others: two squads
in the same dark spot report each other (c1); streets and scenes stay on the district map for the next raid (c1); rival corp departments, rumor
crowds as a drifting maze (c2); leak true facts at a lasting cost, a witness deck, squads that stay wary across raids (c3).
