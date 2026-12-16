# Mock P round 6b: expert critics (2026-12-16)

Three fresh critics (no prior reviews), all strong players, played round 6b only through `node_api.js`. Full reviews
and logs are in `D:/rc_tmp/critics_p6/c1|c2|c3/REVIEW.md`.

| critic (lens) | play | headline |
|---|---|---|
| C1 tower defense | 3 by hand + ~3,000 bot raids | slows stack to a near-lock (CHILL decks 86%); blind spots on short streets |
| C2 roguelike deckbuilder | 4 by hand + ~900 bot raids | builds don't form: capstone in 2-13% of raids; "highest rarity" (54%) beats every archetype |
| C3 autobattler | 3 by hand + build matrix | the climax comes first: 1 of 68 losses from the final push; reading counters doesn't pay |

Scores /10 (C1 / C2 / C3):

| | C1 | C2 | C3 |
|---|---|---|---|
| decisions | 6 | 6 | 6 |
| build identity | 5 | 3 | 5 |
| counterplay | 5 | 4 | 4 |
| power growth | 7 | 6 | 5 |
| clarity | 4 | 6 | 6 |
| tension | 5 | 6 | 5 |
| readability | 6 | 5 | 6 |
| fun | 6 | 6 | 5 |

Round 5 fun was 6 / 6 / 6.

The critics' bots disagree with the bench: C3's bot spread the builds 48 points apart, against bal.js's 17. Build
balance depends on how a bot places its pieces.

## Agreed
- **Keep:**
  - the pause puzzle (free moves, signs, routes redrawn with lengths);
  - the full squad briefing at setup;
  - counters that really bite when they are the majority;
  - wall-plus-gunner kill boxes;
  - the graded burn race.
- **The final push almost never matters.** It spawns 12-16 ticks of walking away with about 9-11 ticks left after the
  75% mark. Raids are decided by squads 1 and 2: C3 counted 0 final-push arrivals in 24 losses, and squad 1 caused 26
  of 30 losses on PLAZA.
- **False signs dominate.** They cost nothing and come with every build. Signs alone lift a bot from 31% to 54% (C2) or
  from 36% to 60% (C1). One sign beside the site added +612 route length. One NAV wipes them out for its whole squad
  (Labyrinth falls from 65% to 0%).
- **Slow is the soft dominant line.** Slows from different sources multiply, and the slow floor of 0.1 makes a stack
  close to a stop with none of the stop limits. Results: CHILL decks 86% (C1); "site lock" (wall the last streets,
  stack slow) 77%, best in 10 of 12 cells (C3).
- **Builds rarely form.** With one random offer per class, a bot chasing one family reached its capstone in 2-13% of
  raids. Taking the highest rarity every time beat every archetype (C2).
- **LOCKDOWN is a coin flip.** The offline class shows only at the pause it bites. C2's bot lost 77 of 84 raids under
  it; C1 saw a 44% vs 100% swing against other commanders.
- **Dead picks and traps.** SIGNAL C does nothing ("reach 0, sign reach +0", an integer floor). HOT, HAYWIRE, SMOKE,
  SCORCH, REWIRE and MARK sit at 22-39%. Pyre is a trap.

## Decision sheet (designer)
1. **Climax.**
   - A (default): the final push spawns at the entries nearest the site and keeps its wave tick; burning faster can
     pull it earlier only by a capped amount (about one pause). Squads 1 and 2 get lighter, so the peak moves to the end.
   - B: just move the push mark to 85% burned.
2. **Signs.**
   - A (default): each HACKER keeps 1 base sign, no sign may stand within 1 street of the site, SIGNAL adds at most +2,
     and NAV shields only itself and units on its street.
   - B: no base sign; signs come only from SIGNAL picks.
3. **Slow stacking.**
   - A (default): the strongest slow counts in full, plus 25% of the next; the slow floor goes back to 0.25.
   - B: keep slows multiplying and raise the other axes to match.
4. **Builds don't form.**
   - A (default): one of the 4 offers is always a "deepen" offer, a random family you already hold (seeded, still
     random, one per class kept for the other 3).
   - B: the capstone lands on the 2nd pick.
   - C: keep it as is.
5. **LOCKDOWN.**
   - A (default): show the seeded lockdown rotation at setup (it never reads the build), so you plan around it; a
     locked SAPPER's walls stay up but cannot be repaired.
   - B: keep it hidden until the pause it bites.
6. **Reading counters.**
   - A (default): counter kinds can appear from squad 1 (lever `counterFrom` 1), and the reroll can be spent twice per
     raid.
   - B: keep squad 1 as plain patrols.
7. **Burn (Pyre) is now a trap.**
   - A (default): raise the burn pieces until one burn pick is worth about a pause of burning.
   - B: leave burn as a weak support axis.

## Fixes unless the designer objects
- **Blind spots:** a unit standing on a junction counts as on every street that meets there, and units crossing a short
  street in one tick can still be hit (sub-steps). C1 lost seed 1 RIVER to a 6-long street crossed past a GUNNER.
- **Dead and weak pieces:** every integer piece is at least 1 at strength 1 (SIGNAL C works). Trap families (HOT,
  HAYWIRE, SMOKE, SCORCH, REWIRE, MARK) move up to price parity through the price bench.
- **Wrong text:**
  - "slow 145%";
  - a barricade at 12 of max 11.25;
  - a tie logged as "0 evidence unburned comes off integrity": a tie stays a loss and logs the evidence left.
- **Hidden rules made visible:**
  - the legend says installations shoot the unit nearest the site;
  - a unit that has used up its stop budget on a street shows "STOP SPENT";
  - NAV's shield is drawn.
- **DECOY:** ghosts are marked in the unit list as "unconfirmed", so the list does not double.
