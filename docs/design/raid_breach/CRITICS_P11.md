# Critics on Mock P round 11b (2026-12-18)

Three fresh critics (tower defense c1, deckbuilder c2, autobattler c3); reviews in D:/rc_tmp/critics_p11/c1..c3/REVIEW.md.

| | decisions | identity | counterplay | growth | clarity | tension | readability | fun |
|---|---|---|---|---|---|---|---|---|
| c1 TD | 5 | 5 | 4 | 6 | 6 | 5 | 5 | 5 |
| c2 deck | 5 | 5 | 4 | 5 | 6 | 5 | 6 | 5.5 |
| c3 auto | 6 | 4 | 5 | 6 | 7 | 5 | 6 | 5 |

Fun history: round 5 6/6/6, 6b 6/6/5, 8 5/5/6, 9 5/5/5, 10d 5/4/5, 11b 5/5.5/5. Identity and decisions rose a point.

## What they found
- **The gunner routs for every build (all three).** It lands 56-88% of routs even in trap, slow and stop builds; the
  others mostly buy it time. Always taking GUNNER offers is the best line (c2 74-76%), not a lock: LOCKDOWN drops it to
  about 33%. Terror is "the gunner build under another name".
- **Placement is solved, not planned (c1, c3).** Routes are drawn exactly and moves are free, so the answer each pause
  is "stand on the line". Freezing the board after setup drops builds 24-41 points; a one-wave lookahead lifts the
  gunner build to 92%, and good placement erases the commander counters (Glacier 9/9 vs SIEGE).
- **The offer pool rarely completes a two-family build (c2).** Default-pool drafters cap both families in 17-30% of
  raids; the bench's 66-76% comes from archetype bots that only see their own families, so it overstates the real game.
  Picks also get taken for their "-6% / -9% burn needed" alone (c3: a themeless burn-cut bot ties Glacier).
- **Escaped hunters raise the bar for free (c2, c3):** they stay in the unit total, so each one is unburnable share.
- **Early waves are empty:** waves 1-3 are 1-2 units for 4-6 ticks; early pauses carry no stakes.
- **No real maze (c1):** Labyrinth averages 3.5 sign-follows a raid; a capstone sign just routs whoever takes it.
- Keep: commander mixes with the full briefing (LOCKDOWN's offline rotation is a good puzzle), outposts feeding the
  final push, short waves with mid-wave clean exits.

## Decisions (my default first)
1. **The gunner engine.** You said you prefer "synergy to pair with an attacker". A: synergy capstones: the gunner's big
   capstones (AIM, HOT) get their bonus only on units another class is holding (slowed, frozen, stopped, on a sign), so
   the gunner needs a partner and the partner decides the build. B: each build's capstone gets its own rout condition
   (e.g. a unit frozen twice routs), so a build can rout without the gunner.
2. **Placement (revisits free moves).** Two critics name free moves as what caps the score; your 6B kept free moves
   against a dig-in bonus, which is a different fix. A: place freely at setup, then relocate up to 2 installations per
   pause, so the briefing and the commander's mix become a whole-raid plan. B: keep free moves.
3. **Offer pool.** A: tilt the draw toward families you already own (your earlier "tilting the odds" idea), so committed
   builds complete more often; the bench archetypes switch to the real pool. B: a market row that persists between
   pauses and shows the next cards one pause ahead (c2's ceiling change).
4. **Escaped hunters.** A: a hunter that escapes leaves the unit total (it neither burns nor raises the bar). B: keep.
5. **Early waves.** A: waves 1-3 get more, weaker units (low morale) so early routs build the burn and early pauses
   matter. B: leave the slow start.
6. **Signs.** A: signs stay between pauses and build up over the raid (each SIGNAL pick adds more); NAVs strip the signs
   they pass. B: leave signs as they are.
Also fixed without asking: offer text shows capstone effects (AIM step 3 hid its "always crit").

## Out-of-the-box ideas (not fixes)
- **a Rout cascade (all three critics):** a routed unit walking home takes morale from corp units it passes
  (DISCIPLINED immune), so where you rout matters and a wave can fold.
- **b Torch a rooftop (c2):** burn down one installation for a permanent -8% burn needed.
- **c Evidence couriers (c2):** early-wave couriers that raise the needed mark 4% if they escape (cap 12%).
- **d Tempo bank (c3):** skip a pick on a quiet wave to take two later.
- **e Corp memory (c1):** the corp routes around last wave's deadliest street (reads the board's history, not the build;
  needs your call against "the corp never reads the build").
