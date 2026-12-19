# Critics on Mock P round 12b (2026-12-18)

Three fresh critics (tower defense c1, deckbuilder c2, autobattler c3); reviews in D:/rc_tmp/critics_p12/c1..c3/REVIEW.md.

| | decisions | identity | counterplay | growth | clarity | tension | readability | fun |
|---|---|---|---|---|---|---|---|---|
| c1 TD | 5.5 | 6 | 5 | 6.5 | 7 | 5 | 6.5 | 6 |
| c2 deck | 5.5 | 6 | 5 | 6 | 7 | 5 | 6 | 5.5 |
| c3 auto | 5.5 | 5 | 5 | 7 | 6 | 6 | 6 | 6 |

Fun history: 5 6/6/6, 6b 6/6/5, 8 5/5/6, 9 5/5/5, 10d 5/4/5, 11b 5/5.5/5, **12b 6/5.5/6** (highest since round 6b).

## What they found
- **The board is solved once (c1, c3).** Most routes merge into one corridor and the entrances are shown, so one good
  starting board, or a rule that just puts the gunners on the entrances, wins 69-85%. (The bench's frozen-board cost
  measures bots with a poor starting board.) The corp never answers where you rout it.
- **The climax is skipped (all three).** 38-71% of clean exits come before or at the very start of the final push; the
  bar is sometimes met by a pick between waves, with no fight.
- **The draft plays itself (c2, c3).** "Deepen whatever is offered" wins 79-91%, level with or above the named builds;
  choosing the build from the commander is the only better plan and barely pays elsewhere.
- **AIM + SIGNAL is the strongest line (c1): 93% at HEAT 2, 80% at HEAT 4.** The synergy capstone rarely pays (3 of 52
  shots) because AIM's own crit chance reaches 100% without a held unit (c2).
- **LOCKDOWN can be a lock draw (c2).** In AIM + CHILL's 18 losses there the gunner was the locked class every time,
  and the lock shows only after the drafting that could answer it.
- Keep: persistent signs (the one real maze, +23-26 points), the commander mix shown at setup, relocations, the rout
  cascade, the steep capstones.

## Decisions (my default first)
1. **The corp answers your board.** A: burned streets (c1 tested it: relocating went from worth 2 points to 13): each
   street where you rout a unit counts as longer for the corp from the next wave, so routes drift away from a fixed kill
   zone. It reads where routs happened, never your build. B: a no-build ring around the entrances, so you can't camp
   them and fights happen inside the district (c3).
2. **The climax.** A: meeting the bar opens the exit; you leave clean, or hold another wave for a named prize (salvage,
   intel) with the full tier risk back on (c1 and c2 both proposed it). B: a clean exit is only possible in or after the
   final push.
3. **Draft decisions.** A: some offers carry a visible corp rider ("+1 SPRINTER in wave 7"): stronger picks add a named
   unit to a later wave, so drafting, countering and the push become one decision (c2's ceiling change). B: after your
   pick, the commander takes one of the remaining offers as a trait for the final push (c3).
4. **LOCKDOWN's lock.** A: show the next locked class two waves ahead (still the hard commander). B: lock one
   installation instead of a class.
5. **AIM.** A: AIM's crit chance on a unit nobody holds tops out at 50%, so its capstone really wants a partner; Terror
   stays the attacker build. B: leave AIM.
Also fixed without asking: Undo no longer refunds a Reroll; DECOY ghosts stop showing in the node state.

## Out-of-the-box ideas (not fixes)
- **a Corp columns (c3):** squads march as point / core / tail with links you must break in the right order.
- **b Let them in (c3, cheapest):** routs deeper in the district burn 1 / 1.5 / 2 shares, so you choose how greedy to be.
- **c Scuttle (c2):** blow up one installation per pause so its twin acts twice, or it routs the next unit near it.
- **d Move the evidence (c1):** 2-3 evidence rooms; each pause you pick which burns, and so where the corp walks.
