# Critics on Mock P round 10d (2026-12-17)

Three fresh critics (tower defense c1, deckbuilder c2, autobattler c3); reviews in D:/rc_tmp/critics_p10/c1..c3/REVIEW.md.
Round 10e (base cut so a burn pick is optional) was building while they played; they judged 10d.

| | decisions | identity | counterplay | growth | clarity | tension | readability | fun |
|---|---|---|---|---|---|---|---|---|
| c1 TD | 5 | 4 | 5 | 5 | 6 | 4 | 6 | 5 |
| c2 deck | 4 | 3 | 3 | 3 | 7 | 5 | 6 | 4 |
| c3 auto | 5 | 4 | 4 | 5 | 7 | 5 | 6 | 5 |

## What all three found
- **Burn picks are a tax, not a build.** A burn family's first step is -15%, its second about -1%. Taking every first
  step reaches the 50% floor and adds 12-73 points to every build; without burn picks the best is 10-21% clean. The draft
  then barely matters (c2: no build at all + burn = 72%, archetypes 66-77%).
- **Ceiling (all three):** put the burn cut on depth. Remove the four standalone burn families; each family's step 2
  and capstone lower the burn needed. Committing to a build becomes the way to lower the bar.
- **Hunters pay you:** a finished hunt counts as burned, 16-19% of all burn (c3); outpost spawns rout in 1-2 ticks
  beside parked gunners, so outposts feed the burn more than they threaten it (c1).
- **No opponent to read:** every counter type appears in every raid, so the draft never adapts (c2, c3).
- **Counters uneven:** DISCIPLINED hits every build (routs are the only burn); NAV and SPRINTER do not hurt Labyrinth and
  Glacier on a board re-placed each pause; SWEEPER and HARDENED bite hard.
- **Glacier and Stasis are traps:** they buy time, and time no longer burns (c3).
- **Placement is solved coverage:** moving the board onto the drawn routes each pause is worth about 50 points; a 40-line
  greedy bot gets close to the oracle (c2, c3).
- Keep: free moves between waves, signs (worth 25-30 points), LOCKDOWN telegraphed a wave ahead.

## Decisions (my default first)
1. **Burn on depth.** A: remove the four burn families; each family's step 2 is "-8% burn needed" and its capstone
   "-12%" (on top of its own effect); the base cut stays. B: keep burn families but flatten them (10e is already
   flattening the first step).
2. **Finished hunters.** You ruled they count as burned; the critics show it is free burn. A: a hunter counts only when
   routed (one that finishes its hunt escapes, like an outpost taker). B: keep counting it.
3. **Outposts.** A: units that take an outpost rejoin the last wave, so the final push is the wave you must survive to
   leave and every lost outpost makes it bigger (c1's ceiling). B: outpost spawns arrive fresh (a morale bonus) so they
   don't rout beside parked gunners.
4. **A readable opponent.** A: each raid has a corp profile with two favored counter types (drawn from the campaign,
   never your build), shown before the first pick; its waves lean on them. B: keep the full mix every raid.
5. **Time builds (Glacier, Stasis).** A: slowed and stopped units lose morale each tick they are held, so buying time
   also burns. B: leave them as time-buyers that need a morale partner.
6. **Placement depth.** A: positions dig in: an installation gains a rank each wave it stays put, moving resets it
   (c2 and c3 both proposed it), so moving is free but costs power. B: keep free moves as they are.
Also fixed without asking: `state().pause` reads one higher than the log, and offers stay listed after the pick.

## Out-of-the-box ideas (not fixes; pick any to try)
- **a Rout cascade (c3):** a routed unit walking home takes morale from corp units it passes; kill zones near an entry
  can fold a column.
- **b Bounty outposts (c3):** you may leave one outpost to be taken; units spawning there burn 2 shares when routed.
- **c Burn price tags (c2):** rare picks raise the burn needed; burn upgrades pay it down (Balatro-style risk).
- **d Pick your next squad (c2):** at each pause choose a small squad carrying your counter or a bigger one without it.
- **e Evidence caches (c1):** each outpost taker leaves a cache you burn by moving an installation onto it, at a cost.
- **f Maze inventory (c1):** traps and signs become pieces you place each pause; SWEEPER and NAV destroy what they trip.
- **g Overstay (c1):** after reaching the burn needed you may stay for the remaining waves to bank salvage, risking a tier.
