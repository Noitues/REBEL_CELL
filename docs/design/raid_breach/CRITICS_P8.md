# Mock P round 8: expert critics (2026-12-17)

Three fresh critics played round 8 through `node_api.js` with the new brief, all strong players. The brief asked them
to judge strategic potential rather than visuals, to answer a ceiling question, and to give out-of-the-box ideas. Full
reviews and logs are in `D:/rc_tmp/critics_p8/c1|c2|c3/REVIEW.md`. Each critic's win rates come from its own bot, so
compare them within one review, not across reviews.

| critic (lens) | play | fun |
|---|---|---|
| C1 tower defense | 2 by hand + ~2,500 bot raids | 5 |
| C2 roguelike deckbuilder | 3 by hand + ~700 bot raids | 5 |
| C3 autobattler | by hand on all layouts and commanders + 504 bot raids | 6 |

Fun by round: 6b was 6 / 6 / 5. C2's other scores: decisions 5, build identity 4, counterplay 5, power growth 7,
tension 6.

## Agreed
- **Keep:**
  - the burn race with burn-driven wave marks (C1: "elegant");
  - the plan / watch / adjust loop;
  - the final pause, a real puzzle: C3 turned a loss into a win by re-positioning only at that pause, with the same
    picks.
- **Only the end matters.** Raids are decided at the last pause, on the last 2-3 streets: wins land 3-6 ticks after
  the final pause (C3). Early waves have no stakes and pile into a blob. Late waves spawn 2-3 streets out, so the map
  does no work (C1).
- **Breadth beats depth.** Drafting by rarity alone ties or beats the builds:
  - C3: 81%, against Stasis also at 81%;
  - C1: random picks 73%, which beats 4 of the 6 archetypes;
  - C2: a bot that takes new families wins 92-94%, against 67-71% for one that deepens what it holds.
  
  The first pick of a family gives the most value, and caps (stop 12, the slow floor, the street stop budget) blunt
  the deep stacks. Committing to a build is a mistake.
- **Stop × burn is the dominant line** (85-89%, C1). Burn pays per stopped unit, so the corp's own crowd is the fuel.
  Pyre is "the multiplier everyone takes" rather than a build.
- **Placement is solved by free moves.** Freezing placement after setup costs only 8 points (C1).
- **Reading counters doesn't pay.** C3: picking by the counters scored 67%, against 77% for always Stasis. C1: a
  forced HARDENED majority does not stop stop × burn (92%).
- **Labyrinth is a trap** (34%; 4% on PLAZA, 83% on GRID). The final push spawns inside the no-sign zone, and the NAV
  shield spreads through the blob: 25 of 28 units shielded (C3).
- **Outposts:** C1 says late waves should spawn only at the front or at taken outposts, so outposts matter.

## Ceiling answers (the one change each critic says makes an 8)
- **C1, true mazing:**
  - corp units walk around barricades;
  - the site can never be sealed;
  - late waves spawn only at the front or at outposts the corp has taken.
  
  The length of your maze becomes the main lever.
- **C2, builds per installation:** a pick goes on one installation (G1, not all GUNNERs). Each installation holds 2
  family slots, and power comes from depth. Drafting and placement become one decision.
- **C3, stakes every wave:** a unit from an early squad that reaches the site seizes 1 unburned evidence and leaves.
  The burn-first win is then judged against the final push.

## Decision sheet (designer)
1. **Early-wave stakes.**
   - A (default): a unit from any non-final squad that reaches the site seizes 1 unburned evidence and leaves, and
     the raid goes on. The race is lost only if the final push arrives before the burn finishes. Every wave matters.
   - B: keep the first arrival as the end.
2. **Depth over breadth.**
   - A (default): builds per installation. A pick goes on one installation, which holds 2 family slots, and stacking
     grows.
   - B: keep class-wide picks, but make later picks of a family worth more than the first and raise the caps.
   - C: keep as is.
3. **Mazing.**
   - A (default): units walk around walls and the site can never be fully sealed. Late waves spawn only at the front
     or at outposts the corp has taken: wave advance is off, so outposts matter. Signs are allowed next to the site
     except on the final push's spawn streets. This revisits the "no sign within 1 street" ruling.
   - B: keep as is.
4. **Placement limits.**
   - A (default): at most 2 moves per pause, plus scouting of the next 2 squads' entries.
   - B: a moved installation sits out the next burst.
   - C: keep free moves.
5. **Burn as a multiplier.**
   - A (default): burn families pay per installation condition (for example, per wall standing, per quiet street),
     never per corp unit stopped, and burn per tick is capped.
   - B: keep as is.
6. **NAV shield.**
   - A (default): the shield covers only units of the NAV's own squad that stand on its street, and does not chain
     through a blob.
   - B: keep as is.
7. **Out-of-the-box ideas: pick any to prototype (several allowed).**
   - a. **Evidence caches (C1):** the evidence sits in 3 caches; the order you burn them in pulls the corp through
     your kill zones.
   - b. **Evidence on rooftops (C3):** each installation holds part of the evidence and burns it. Units on its streets
     seize it, so placement is a bet between burning faster and staying safe.
   - c. **Offers cost burn (C1):** taking an offer or rerolling costs burn progress, a greed-versus-safety economy.
   - d. **Elite squads (C2):** opt in to face a harder squad for rarer offers, like Slay the Spire's elites.
   - e. **Intel (C2):** early waves earn intel that thins your class decks, so builds depend less on the draw.
   - f. **Doctrines (C2):** cross-class capstones, like Balatro jokers, so builds come from synergy.
   - g. **Exfil routs (C3):** a routed unit that reaches its entry leaves for good, so morale becomes the answer to
     the blob.
   - h. **Panic chain (C1):** a rout spreads panic down its street, a chain reaction.

## Fixes unless the designer objects
- `node_api.js` flags the capstone at the 4th pick (FAM_CAP), but the sim fires it at the 3rd (CAP_AT).
- A family already stacked 4 deep is still offered, but cannot be picked.
- Moving a HACKER silently deletes all its signs. Signs should move with it where still legal, and the log should say
  which were dropped.
- Stat text shows values past the hidden caps ("stop 41.5 ticks" while the cap is 12). It should show the capped
  value.
- Deepen offers show the card's own stat. They should also show what the stack becomes: a stat, not a prediction.
