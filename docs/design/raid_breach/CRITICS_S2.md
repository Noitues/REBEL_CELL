# Critics on Mock S (Slow Burn) version 2, 2026-12-20

Three fresh critics, different streets, not told a plan or any earlier score. Full reviews: D:/rc_tmp/critics_s2/c1..c3/REVIEW.md (scratch).

| | C1 strategy player | C2 build-crafter | C3 designer, first-timer | Mean |
|---|---|---|---|---|
| Decisions | 7 | 6 | 7 | 6.7 |
| Enemy identity | 7 | 7 | 7 | 7.0 |
| Power growth | 5 | 7 | 6 | 6.0 |
| Theme | 7 | 6 | 5 | 6.0 |
| Cohesion | 7 | 6 | 6 | 6.3 |
| Strategic payoff | 6 | 7 | 5 | 6.0 |
| Counterplay | 7 | 6 | 7 | 6.7 |
| Clarity | 6 | 5 | 5 | 5.3 |
| Tension | 5 | 4 | 6 | 5.0 |
| Pacing | 6 | 5 | 5 | 5.3 |
| Replay | 5 | 5 | 5 | 5.0 |
| **Fun** | **6.5** | **6** | **6** | **6.2** (version 1: 5.9) |
| Expected after one more round | 7.5 | 7 | 7 | 7.2 |

All three: develop.

## Found by all three
1. **Nothing hurts.** HQ 60 is so roomy that leftovers are shrugged off; packing and LOUD are nearly always right for a good player. (C3's weak bot: an average player who packs everything ends near 0 HQ, and is never told the price.)
2. **One recipe.** Make one corridor, bunch them, spring the big trap. The streets change where, not what. The same three places return each raid.
3. **Picks add strength, not style.** C1 owned all 14 before raid 4.
4. **RUN walked units out in silence** while a trap, crew skill or card was unused. Fixed, see below.
5. **The commander's text was wrong**: the effect returns when the hold ends. Fixed, see below.

## Found by one or two
- C2, measured (60 seeds, stage 1, no traps): moving a roadblock with DRIVER at the last moment lasts 15.4 steps against 9.8 for three fixed ones. The bots do not see this, so the balance tables miss it.
- C1: winning early is punished, because it gives up later prizes. C2: a stage won early leaves empty stages behind.
- C3: the first two screens ask for QUIET / LOUD and a loan before the game says what a step or an HQ hit is.
- C3: six units on one corner hide each other.
- C1, C2, C3: a trap that holds the whole group but misses the leader reports "was not caught", which reads as a failure though it was the right play.

## What works
The drawn route, "would catch SCOUT and 2 TROOPERS", the scout's clock, bridges as a way to bunch them, the container, the truck and bike. Every best moment was a planned turn near the end: the column
turned back round the city, or FOAM on the commander so that FALSE ORDERS could work.

## The big ideas
- One unbroken street run instead of three boards; what you block and spend stays, and you lay the next block while the last one holds (C1 and C2, independently).
- Keep one roadblock and one trap unplaced and set them live, ahead of the column (C3; C2's version is the moved roadblock).
- Burn named things from your own campaign, in an order you choose; what is left is what the corp learns (C3).
- Call the number a trap will catch before START, for a burst of burning (C1).
- Three evidence stashes on possible routes (C2). Close to the fires the designer turned down.

## Fixed straight away
- RUN always stops one step before a unit walks out while something could still be used, and names what is left.
- A trap's "last chance" is told again when the units on it change.
- The commander's text says the effect returns when the hold ends.
Bots after the fix: raid 1 68% clean, raid 3 70% clean (as before); 18 to 19 stops a raid.
