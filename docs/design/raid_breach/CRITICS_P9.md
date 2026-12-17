# Mock P round 9: expert critics (2026-12-17)

Three fresh critics played round 9 through `node_api.js`, all strong players. Their copy included the designer's
FORENSICS change (each FORENSICS cuts the upgrade burn by 10%). The brief asked them to judge strategy rather than
visuals, to answer a ceiling question, and to give out-of-the-box ideas. Full reviews are in
`D:/rc_tmp/critics_p9/c1|c2|c3/REVIEW.md`. Each critic's win rates come from its own bot.

| critic (lens) | play | fun |
|---|---|---|
| C1 tower defense | 3 by hand (all clean) + ~800 bot raids | 5 |
| C2 roguelike deckbuilder | 2 by hand + ~1,000 scripted | 5 |
| C3 autobattler | 3 by hand + 504 bot raids | 5 |

Fun by round: 8 was 5 / 5 / 6; 6b was 6 / 6 / 5.

Bench after the FORENSICS change (`bal.js 24`, HEAT 2):
- Pyre: 91% clean exits (was 81%). It drops 37 points against a FORENSICS majority (was 5).
- Archetype spread: 27 points.
- Signs: worth 27 points.
- Outposts: cost 5 points.
- Tiers: no bot loss went past the integrity tier.

## Agreed
- **Keep:**
  - the sign maze, "the best decision in the game": one HACKER pair stretched a 58-long route to 218 (C3);
  - photo-finish endings;
  - the capstone turn on the steep stack curve, which feels great (C2).
- **Early waves have no stake; one fight decides the raid.** The raid is about 6 drafting pauses, then the final push.
  - C2: placing only at the last two pauses scored 28/30, against 29/30 every pause.
  - C1: a static maze plus a 10-17 tick race after the push decides everything.
- **The penalty ladder never comes into play.** In about 2,300 critic raids, no loss went past the integrity tier, even
  at HEAT 4. With "first arrival ends the raid", losses always land just short of the finish (at most 16% unburned).
- **The sign maze is close to a lock.** Two search-placed base signs plus random picks gave 88% clean exits (C1).
- **The stack curve is too steep.**
  - The deepen offer is always there, so every build reaches its capstone by pause 3.
  - A first pick is nearly worthless (0.4) and picks 4-5 lock the game: FOLLOW-UP x4 pins 6 units for 16 ticks every
    2 ticks (C3).
  - Caps make picks 4-5 dead: SIGNAL is the same at picks 4 and 5.
  - Soft lock (C2): deepen VIRUS or CHILL to 4, take SIGNAL to 3, sign at the last pause. That gets 88-90%.
- **Builds:** Glacier, Stasis and Pyre are dominant. Labyrinth is a niche, but 0/12 against a NAV majority. Trapper
  (46%) and Terror (58%) are traps.
- **Counters:** HARDENED barely bites. Its immunity starts only after a stop, and one 16-tick stop covers the whole
  decisive window.
- **Free moves are seldom used after setup** (C1, C3). The designer has ruled free moves stay, because building the
  maze is the fun.

## Ceiling answers: all three point at the same cap
- **C1:** each unit that reaches the site carries off evidence, and the raid goes on until the burn finishes. Every
  wave counts, and the tiers spread out.
- **C2:** every wave becomes a scored skirmish with its own stake (take an outpost, burn back evidence), and its result
  feeds the next wave.
- **C3:** one tempo currency per pause, spent on picks, rerolls, moves and signs. Whatever is left unspent burns
  evidence, so you choose between greed and safety (the TFT economy).

## Decision sheet (designer)
1. **Every wave has a stake.** This revisits round 8's 1B, because all three ceilings land here and the tiers never
   trigger.
   - A (default): a unit that reaches the site carries off 1 evidence and leaves. The raid runs until the final push
     is through. The tier comes from all evidence lost: carried off, plus whatever is unburned at the end.
   - B: keep "first arrival ends the raid".
2. **Sign maze near-lock.**
   - A (default): a sign falls after it has turned N units (lever, about 4), so a maze needs upkeep.
   - B: no base signs; signs come only from SIGNAL picks.
   - C: keep.
3. **Stack curve.**
   - A (default): a smoother curve (about [1, 2, 3.5, 5.5, 8]), and the deepen offer comes at half the pauses instead
     of every pause.
   - B: keep the curve and only drop the always-on deepen offer.
4. **Out-of-the-box ideas: pick any to prototype.** Ideas raised by two critics are marked.
   - a. **Tempo currency (C3's ceiling):** one budget per pause for picks, rerolls and signs; what's left unspent
     burns evidence.
   - b. **Corp threat draft (C2, C3):** after each wave, the corp's next squad or counter-card is drawn from 2-3 shown
     options. In C3's version you pick which squad comes; in C2's the corp draws in the open.
   - c. **Tower hunters / front line (C1, C3):** corp units that reach an installation, or a stalled crowd, switch it
     off for 2 waves, so the maze must be defended and rebuilt.
   - d. **Torch (C1):** burn one of your installations for a burst of burn and a burning street.
   - e. **Evidence caches (C1, round 8 too):** the evidence sits in 3 caches that units chase, so the maze has a moving
     goal.
   - f. **Jack out early (C3):** leave at the current tier, while the final push grows each pause you stay.
   - g. **Scars (C2):** relics or scars carried between the ~4 raids of a campaign.

## Fixes unless the designer objects
- **Offer text:** show what this pick adds (HOT read +0.7, the first pick gave +0.28; SIGNAL R read +3 signs, the
  card gave +1). This is the pick's own stat, not the stack result.
- **Caps:** never offer a pick whose stat is already capped; picks 4-5 must add something.
- **HARDENED:** immunity counts from the first stop's start, so a long stop doesn't cover the whole window.
- **Balance pass:** raise Trapper and Terror; trim Glacier and Stasis; keep Pyre's counter drop above 20.
- **Bugs:**
  - SIEGE's note still mentions barricades;
  - the trap log prints the freeze before SIEGE halves it;
  - the R7.7 check (THERMITE burn-finish probe) fails since the FORENSICS change.
