# Combat divergence round D1: 12 concepts

Designer, 2026-10-27: "Since it is stagnating, create 6 ideas that iterate the spinner combat (break any rule) and 6
non-spinner ideas that capture a cyberpunk hacking theme (break any rule). Keep visual polish to a minimum; critics
score them without the visual polish scores; then iterate. Looking to get away from the local maximum."

The current game scores 28/50 (rounds B0-R2). Every critic names the same ceiling: perfect information plus an exact
preview makes each turn one puzzle with one answer, nothing carries over to the next turn, and enemies are not
threatening enough to plan around. Slay the Spire, Into the Breach and Balatro score 38-44 because their turns call for
planning ahead, the hand is a random resource, and threats are telegraphed and big.

Every concept keeps the frame: roguelite deckbuilder, a run of netrun fights against Solace Biosystems (the medical
megacorp), an operative with HP, a deck of cards and a RAM budget. Everything else may break. Each concept defines its
own numbers and states them; mockup numbers are computed by its sim, never hand-set.

Common fight for every mockup: the operative (60 HP, 5-card hand, RAM 3 per turn unless the concept says otherwise)
against the **Claims Adjuster** elite (90 HP; it hits for 10 / 16 and blocks 8; it "processes claims": it builds toward a
big hit that the player must plan for), plus one small add where the concept uses adds.

## Spinner set (S): iterate the wheel

### S1 Telegraph Orbit (the designer's idea)
- Enemy wheels never respin: each turns a fixed, printed step every turn (Adjuster: +5 ticks = one slice). Its landing
  for the next 3 turns is drawn as an intent strip (like StS intents, 3 deep). The Overflow 16 comes round on a schedule.
- The player's wheel respins every turn: that is the draw. Cards nudge, spin, flip, hold.
- Moving an enemy wheel persists (it orbits on from where you left it), so you can push its Overflow out of sync for
  later turns at a cost now. Hold (card): your wheel keeps this rotation for next turn.
- Decision: spend this turn's RAM shoving their schedule versus landing your own big slice now.

### S2 Three Reels (slot machine, Slice & Dice / Luck be a Landlord)
- Your "wheel" is 3 small reels of 6 symbols each, built from your deck between fights (cards are symbols).
- Each turn all reels spin. You get 2 rerolls: hold any reels, reroll the rest. Matching symbols across reels combo
  (pair ×2, triple ×3); adjacent-type synergies (ATTACK next to AMP).
- Enemy shows a numeric intent for this turn and a telegraph for next turn (StS style).
- Decision: which reels to hold, when to chase the triple versus take the safe pair, block now versus combo.

### S3 One Shared Wheel
- One big wheel between you and the enemy. Your needle sits at 12 o'clock, the enemy's at 6 o'clock (elites: 2 needles).
- Slices are owned: yours (cyan) and theirs (red) alternate around the wheel; a slice's effect fires for its owner only
  when an owner's needle lands on it. Landing on an enemy slice with your needle "jams" it (it is deleted for 2 turns).
- Every rotation moves both needles' landings at once, so every move is a trade-off; cards also swap or re-own slices.
- The wheel does not respin: the enemy turns it by a printed amount at the end of its turn (telegraphed).

### S4 Charge and Release (momentum)
- The wheel does not resolve every turn. Each turn your needle sweeps forward by the sum of your played spin cards and
  charges every slice it passes (+1 charge each). You choose when to SEND IT: the landed slice fires ×(its charge).
- The enemy does the same on a printed sweep, with a visible countdown to its release (Wildfrost-style counter).
- Decision: release now for a sure hit, or keep charging and risk the enemy's release landing first. Two- and
  three-turn plans are the core.

### S5 Gear Train
- Your wheel meshes with each enemy wheel like gears: turning yours N ticks turns each enemy by N × its ratio in the
  opposite direction (Adjuster 1:2, add 1:1). Ratios are printed on the gear teeth.
- No respins at all; enemies add their own printed drift each turn. The only randomness is your hand.
- Decision: a sequence of turns that aligns your OVERFLOW with their NULL across several enemies with different ratios;
  cards that disengage a gear (clutch) or change a ratio.

### S6 Build the Wheel (slots are filled by cards)
- Your wheel has 6 empty slots. Each turn you place up to 3 hand cards into slots (they stay until they fire). The wheel
  then turns by a known, printed amount (this turn: 2 slots; next turn's amount is shown), so you know where the needle
  will land when you place.
- The enemy wheel works the same with telegraphed contents (you see what it slotted).
- Decision: placement (Backpack Hero) against a known turn: set up a slot that the needle reaches in 2 turns, sacrifice
  tempo now, etc.

## Hacking set (H): no spinner, cyberpunk intrusion

### H1 Subnet Grid (Into the Breach)
- A 5×5 grid of a Solace subnet. ICE programs (Adjuster = a big ICE; adds = sentries) show red attack arrows for next
  turn. Your programs (cards) are deployed onto nodes or push / reroute ICE (move an ICE into another's arrow).
- A TRACE meter rises each turn; it is the fight clock and the persistent consequence (trace at fight end → Heat).
- Win: delete the ICE or reach the core node and extract.

### H2 Packet Lanes (Monster Train / Wildfrost)
- Three data lanes between your rig (left) and the Solace server (right). Enemy packets advance down lanes on
  countdown timers printed on each packet (3, 2, 1, hit).
- You deploy firewall / daemon cards into lanes; daemons fire every turn at the front packet in their lane; packets
  that reach your rig hit HP. Resolution order: lane 1 → 3, front to back, printed.
- Decision: where to commit limited RAM; letting a weak packet through to stop a big one.

### H3 Exploit Chain (Balatro)
- You build a payload by playing cards in sequence into a CHAIN (max 5). Each card transforms the payload: +bits,
  ×multiplier, ENCRYPT (protect), FORK (copy last), with order mattering.
- The enemy firewall shows a THRESHOLD and a RULE that changes on a printed schedule (e.g. "blocks the first ×",
  "halves ENCRYPT"). A chain that beats the threshold deals the excess as damage; under it, the firewall counter-traces.
- Enemy intent hits you each turn; DEFENSE cards in the chain spend payload to block.
- Decision: hand order and what to hold, playing around next turn's rule.

### H4 Trace Race (Invisible Inc)
- A small facility map: rooms with data caches; patrolling sentries on printed loops; an alarm dial that ticks up each
  turn and on noise.
- You have 2 operatives (or 1 plus a drone); cards are actions (move, hack door, ghost, smash). Combat is optional:
  you steal data (the fight's reward and damage to Solace) and must exit before the alarm hits 5.
- Decision: greed versus escape; spend actions to stay hidden or to move fast.

### H5 Signal Routing (circuit)
- A circuit board between your rig and the target core. Cards are gates you place on board cells: WIRE, AMP (×2),
  SPLIT, NOT (reverses a countermeasure), DELAY (fires next turn).
- Your signal travels from rig to core through what you built; its strength at the core is the damage.
- The enemy cuts wires and plants resistors on a printed schedule (next 2 turns visible); its own signal attacks your
  rig through its half of the board.
- Decision: build for this turn or for the next; route around the cut you know is coming.

### H6 Bit Register (binary duel)
- The fight state is two 8-bit registers: yours and the enemy's. Cards are operations: FLIP bit, SHIFT, ROTATE, XOR a
  mask, AND, COPY from enemy.
- The enemy's attack is a printed bitmask for next turn (and the turn after): every 1-bit that matches a 0 in your
  register is a hit. Your attack: your register XOR their shield mask, count of 1s = damage.
- Decision: shape the register to block both upcoming masks while keeping attack bits; shifts help one and hurt the other.

## What each concept build delivers (tools/combat_concepts/<id>/)
1. `rules.md`: the rules on one page with every number.
2. `sim.py`: the rules as code; a scripted 4-turn sample of the common fight (seeded); and the census below.
3. Frames (PNG, 1280×720, flat low-fi, labeled): `f1_start` (telegraphs visible), `f2_decide` (mid-turn with a preview
   of the chosen line and one alternative), `f3_resolve`, `f4_next` (the consequence and the next telegraph), plus
   `f2_nowords` (f2 with every word and digit removed: icons, shapes, colors only).
4. `census.json` and a 6-line `census.md`, same metrics for all 12 (definitions in the build brief).
