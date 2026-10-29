# Combat round D3: 4 entries

D2 (fresh critic, W P N D C): Packet Lanes 36, Contested Bus 32, Charge and Release 32, Loaded Slots 29, current game
29. The critic's notes on what each still needs are in `_reviews/REVIEW_D2.md`.

Designer, 2026-10-27: "Run both hybrids, but let's also consider a setup where the player constructs their unique
per-operative wheel to represent their hacking code base, with shields, defensive attackers, attackers, etc. So we keep
the spinner, but get rid of the enemy spinner, and replace it with something different, be it incoming waves of attacks
like a solitary rotating tower defending."

Same common fight (operative 60 HP, 10-12 card deck, 5-card hand, RAM 3; Claims Adjuster), the same census and
frames as D1/D2 plus the D2 additions (loss split, lookahead minus greedy). D2 targets apply, and two more:
- HP actually taken per enemy turn is at least 12 % of max HP (D2's lanes absorbed too much);
- the entry shows something that carries past the fight (Heat, a damaged code base, a debt).

## A. Lanes + Gates + Trace (critic's Hybrid 1)
- D2_C's three lanes, packet countdowns, per-lane incoming sums and printed Adjuster cycle.
- Your programs are D2_D's dual-use gates: each placed program both deals damage down its lane and is a wall packets
  must chew through; a wall that is overwhelmed is lost (you lose its damage too).
- D2_D's Trace meter: LOUD cards add Trace; at 8 the core locks down (a big hit); the final Trace becomes campaign Heat.
- D2 critic fixes: Payout pierces one wall (or overflow carries past it), so HP taken rises to 12-15 %; a lane cleared
  this turn gives a **breach** (that lane's programs hit the Adjuster double next turn).

## B. Lanes fired by the charge wheel (critic's Hybrid 2)
- D2_C's lanes, packets and Adjuster cycle.
- The player's rig is D2_A's charge wheel: 6 slices, each wired to a lane (2 per lane) and with a type (strike, wall,
  burst). The needle sweeps; slices gain charge as it passes; SEND IT fires the charged slice into its lane (a strike
  hits the front packet / the Adjuster; a wall sets a firewall in that lane with the slice's charge as HP).
- The Adjuster has no wheel: it acts through the lanes on its printed cycle.

## C. Clockwork Tower (designer's idea, deterministic rotation)
- The player's wheel is the **code base**: 6-8 slices built per operative (class starting wheel; rewards add, upgrade
  or replace slices between fights): SHIELD (blocks a hit from the direction it faces), TURRET (fires at the nearest
  packet in its arc each turn), BURST (one big shot when it faces a target), DECOY, REPAIR, CACHE (RAM).
- The wheel sits in the middle; attack **waves** come in from 4 directions (N, E, S, W) on printed countdowns, shown
  2-3 turns ahead (Into the Breach / tower-defense telegraph). Each packet hits the slice facing its direction on
  arrival; a SHIELD stops it, anything else is damaged (slices have HP; a broken slice stays broken for the fight =
  a damaged code base; HP damage only if the facing slice is already broken or empty).
- There is no enemy wheel. The Adjuster sits outside the ring: it is hit by BURSTs facing its direction and by
  turrets with range; its waves come from its printed schedule.
- The tower turns a printed fixed step each turn (clockwork); cards rotate it further (Spin N, Nudge), swap two slices,
  repair, overclock a slice for a turn.
- Decision: rotate so shields meet this turn's packets and the burst meets the Adjuster, against next turn's waves.

## D. Spinning Tower (designer's idea, random rotation)
- As C, but the tower **respins randomly** at the start of each turn (the spinner keeps its randomness, like a hand
  draw); cards correct it (Nudge ±1, Spin N, Lock = keep this rotation next turn). Waves stay printed 2-3 turns ahead.
- Decision: correct this turn's random facing against known waves; spend Lock to set up next turn.

## Build delivers
Same as D2, under `D:/rc_tmp/combat_concepts/D3_<A|B|C|D>/`. For C and D, also a `codebase.md`: two operative
starting wheels (e.g. Breaker: aggressive, 2 BURST; Ghost: evasive, DECOY + REPAIR) and 3 reward slices, to show the
build identity; the census runs on Breaker.

## E. Shifting Waves (designer, 2026-10-27, added)
Designer: "Add another, where ours doesn't spin each turn, we control that with cards/actions, and instead waves of
enemies coming in rotate, move, shift, and we see several future layers of enemies so we can do some pre-planning,
and we rotate our defenses to try and adapt to the changing incoming enemies."
- The code-base wheel from C (6-8 slices: SHIELD, TURRET, BURST, DECOY, REPAIR, CACHE; per-operative build). It never
  turns on its own: only cards and actions rotate it (Spin N, Nudge ±1, Swap two slices, Brace).
- The attack is a set of concentric **wave rings** around the tower, split into the same number of sectors as the
  wheel. 3-4 rings are visible at once (the future layers). Each turn the innermost ring arrives and hits the slice
  facing each of its sectors; every outer ring moves one ring inward, and each ring also **rotates or shifts** by its
  own printed amount on the way in (e.g. ring 2 turns +1 sector per turn, ring 3 turns −2, a "shuffle" ring swaps
  two sectors) so the threat pattern that arrives is not the one you see now; the motion is printed, so it is
  predictable.
- Enemy units in the rings have types (packet = hits; worm = damages a slice on contact; jammer = disables the slice
  it hits for a turn; payload = big hit). The Adjuster is a unit in the outermost ring that cycles back out after it
  strikes, and is hit by BURST / TURRET when it is in range (the inner rings).
- Decision: rotate now for the ring arriving this turn, or set up for the rings two and three turns out, knowing how
  each will turn on the way in; RAM is tight, so you cannot fully re-face every turn.
- Built under `D:/rc_tmp/combat_concepts/D3_E/` like C and D (with `codebase.md`).

### Wave manipulation (designer, 2026-10-27, added to E; C and D get the subset that fits)
"Would also love to see ways to manipulate the incoming enemy waves." Cards that act on the rings, not the tower:
- **Stall** — a ring does not advance next turn (the rings behind it bunch up: they arrive together later).
- **Reverse** — flip a ring's printed rotation for its next step.
- **Shove** — push one unit one sector sideways (into a sector your SHIELD faces, or into another unit: collision).
- **Pull** — drag one unit one ring inward (bring the Adjuster into BURST / TURRET range early, or trigger a weak packet now).
- **Scramble** — swap two units in the same ring.
- **Firewall sector** — mark a sector of the outermost visible ring: units entering it lose 2 HP per ring they travel.
Costs and LOUD (Trace) are the builder's call; the point is that the player now has two levers each turn, turning the
tower or bending the waves, and must split RAM between them.
