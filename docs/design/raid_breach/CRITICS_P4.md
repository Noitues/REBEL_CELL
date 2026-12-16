# Mock P round 4: expert critics (2026-12-15)

Three fresh critics, each a strong player, played round 4 only through `node_api.js` (no sim source, no outcome
search). Full reviews and play logs: `D:/rc_tmp/critics_p4/c1|c2|c3/REVIEW.md`.

| critic (lens) | raids | wins |
|---|---|---|
| C1 tower defense (Kingdom Rush, Defense Grid) | ~300 (60-raid final table) | 48/60 |
| C2 roguelike deckbuilder (Slay the Spire, Monster Train) | 15 + 96-raid sweeps | ~50% |
| C3 autobattler (TFT, Mechabellum, Frozen Synapse) | 61 | 38/60 |

Scores /10 (C1 / C2 / C3 where asked): decision depth 6 / picks 3 / planning 6; counterplay vs commanders 5;
power growth 4 / 5; build identity 3; campaign growth 5; information 5; tension while watching 4; cause and effect 5;
clarity of the race 6; fun 6 / 5 / 5.

## Agreed by all three
- The race works: wins end with 5-9 corp units still on the map; the gold projected-finish mark is the best thing on
  the screen. Routes redrawing as you aim a wall, the commander's next state one pause ahead and the plain causal log
  lines are keepers.
- SMOKE, WIPE and DRAIN do not move the projected finish when picked (nothing is pinned or jammed at a pause); only
  THERMITE does, so three burn families look dead and the "burn first" tip misleads.
- Losses are one early leaker (squads 1-2), never the last wave; the last wave is a spectator.
- The pick barely matters: blind first offer 52%, burn-first 49%, counter 51% (C2). Placement is the skill.

## Decision sheet (designer)
1. Burn picks invisible. A (default): a ghost mark on the timeline at the finish using last run's average of pinned
   / jammed / stalled units for that class (history, not a corp forecast). B: change SMOKE / WIPE / DRAIN to effects
   that read instantly (e.g. burn per installation in a busy zone).
2. Corp side of the race. A (default): mark the lead unit's unhindered arrival tick on the timeline (a raw clock) and
   tag each live unit "N streets to site". B: the streets-to-site tag only.
3. Picks interchangeable, builds unsteerable, combos dead (live in 28 of 318 pauses). A (default): each pick attaches
   to one installation you choose, with a steep stack (x1, x2.5, x4.5); one offer each pause from the class of your
   last pick. B: keep class-wide picks, steepen rarity only (1 / 2.5 / 5).
4. LOCKDOWN has no counter (RIVER/LOCKDOWN 1/5 for C1). A (default): it locks one installation of the named class,
   you choose which. B: keep the whole-class lock.
5. Climax at the end. A (default): a lever so the first arrival can never come before the second pause, and the last
   squad enters at near entries ("final push") timed to meet the no-upgrade burn. B: only the first part.
6. Free reshuffle erases setup (C1 moved 5-7 installations every pause). A (default): moves stay free, but an
   installation that stayed put is "entrenched" (first action ready, +1 wall strength); a moved one starts with its
   cooldowns full. B: keep pure free moves.
7. Automatic spoof can help the corp. A (default): the HACKER aims its spoof branch like a SAPPER aims its wall.
   B: automatic, but only onto a branch no shorter to the site.

## Fixes I make unless the designer objects
- Barricade "N ticks to break" was wrong in 97 of 100 breaks: show it at the current rate (breakers, SIEGE, kind).
- DECOY is read off the entry marks (90/90 setups): the false route starts from a marked entry.
- Log numbers for every burn gain (SMOKE, WIPE, DRAIN, MEND) and where a spoof sent the unit.
- FIXER breaks 0 units, yet briefings say "beaten by FIXER": give the FIXER a small base slow on its streets so its
  counter is real.
- Explain PATROL / SCOUT / BREACHER in the legend.
- Offers depend only on the seed (same offers whatever the layout or commander): mix in the layout and commander.
