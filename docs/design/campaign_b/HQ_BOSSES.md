# Solace HQ bosses: designs of record (designer 2026-11-30)

Five bosses; one is picked at random (seeded) when the campaign starts. Core rules shared by all: PORT_SPEC section 18
(tier 3 sites switch abilities off, one wheel in three phases, bench assists, retry raid). Designer's words:
`docs/DECISIONS.md`, the two "HQ boss pitches" entries of 2026-11-30. Pitch sheets: `docs/handoff/vs1/sheets/
hq_boss_pitches.html` (round 1), `hq_boss_pitches_r2.html` (round 2). Nothing here is built; AUTOCLAVE is prototyped
first, after the tag template. Numbers are placeholders until a prototype exists. "Mine" marks a reading or default
the designer has not confirmed.

Every boss: phase 1 tests the engine, phase 2 endurance, phase 3 a puzzle. Five abilities, one per tier 3 site; a held
site switches its ability off and the map sticker names it. Exact forecast, fixed script, the boss never reads the
build, no unavoidable health loss.

## 1. AUTOCLAVE (first prototype)
A fixed barrier sits between the two wedges at 3 o'clock. Any wedge that passes it is cleansed: every status, mark and
buff on it is removed, the corp's own buffs included (call 1A), so the barrier is also a tool. Quarantine: a set of
wedges is outlined beforehand and sealed at turn end (no one targets them, they do nothing).
- Phase 1: one barrier; two wedges outlined each turn, sealed for one turn.
- Phase 2: the outline moves in a fixed order readable three turns ahead; seals last two turns; a sealed corp wedge
  repairs a little each turn.
- Phase 3: more barriers (9 o'clock, then 12) and a growing quarantine (four wedges, then six); the core can only be
  hit while it is in the open part of the wheel.
- Abilities: a second barrier from the start | seals last one turn longer | a cleansed corp wedge regains half its
  integrity | sealed corp wedges repair twice as fast | the barrier defuses delayed charges.

## 2. THE BLOOM
The boss is one mass that fills the wheel; the player starts with one small wedge. Turn pattern: divide -> consume ->
rest -> repeat.
- Divide: the mass splits off a bud (a normal wedge). Kill it and the wedge becomes the player's.
- Consume: the mass reaches for the player wedge next to it with a number shown a turn ahead. Integrity plus guard at
  least that number: it holds. Less: it is absorbed and the mass gains its integrity. No heart.
- Rest: the mass does nothing and takes extra damage.
- Phase 2: two buds per divide, two reaches per consume; every absorbed wedge also heals the mass.
- Phase 3 (call 2: "Buds act like our delayed timebombs"): each bud carries a visible countdown, like the player's
  delayed charges. At zero it bursts: it absorbs the wedges beside it and folds back into the mass (mine: the burst
  effect). Kill a bud before its countdown ends. Seeds on the player's far side (second front) stay as proposed.
- Abilities: divide makes one more bud | an absorbed wedge heals the mass to full | rest only every second cycle |
  buds are shielded on the turn they appear | consume reaches two wedges deep.

## 3. THE WARD: TRIAGE
The player runs the ER. The player owns every wedge except a couple (current patients). Incoming patients are shown
outside the rim at the wedge each will take at turn end. Triage cards are shuffled into the deck for this fight (call
3B); played on one of the player's wedges, a triage card blocks the patient heading for it and damages the HQ. The
player's own cards discharge patients on the wheel, returning the wedge.
- Blocking every incoming patient in a turn doubles that turn's HQ damage (replaces the exact-severity match).
- Phase 1: a steady trickle. Phase 2: waves (quiet turns, then a rush shown two turns ahead); a patient on the wheel
  spreads virus to the wedges beside it. Phase 3: mass casualty, more patients than triage cards every turn. The
  card-stepped wheel is dropped ("ditch that").
- Abilities: one more patient per wave | virus spreads two wedges | one triage card fewer in the deck (mine, was
  "per turn") | patients arrive with a shield | a discharged patient is readmitted once.

## 4. INFORMED CONSENT
Punishment first. The fight opens with conditions applied to the player; each tier 3 site held removes one before the
fight. The boss makes three offers during the fight; each lifts one condition and makes the final phase stronger.
- The three liftable conditions are drawn at fight start from those still live after the sites pruned the list (call
  4B), and each is revealed only when it is offered. Fewer than three live: that many offers (mine).
- Phase 1 Diagnosis, offer 1 at its end. Phase 2 Treatment, offers 2 and 3 at fixed turns. Phase 3 The bill: each
  accepted help adds one wedge that must die last and brings the enrage one turn sooner.
- Conditions (six, so at least one is always live): SHORT HAND (one card fewer) | COPAY (first card each turn costs 1
  more) | SEDATION (one player wedge sleeps each turn, fixed order) | RINSE (player statuses wiped every rotation) |
  RESTRAINT (spin and pointer cards move one step less) | PAPERWORK (a FORM card that does nothing joins the hand
  each turn).

## 5. HELIX (round 3 pending)
The wheel is the double helix seen from above: twelve wedges are six base pairs, each wedge bonded to the wedge
straight across. Letters A, T, C, G; A pairs with T, C with G. Designer (call 5C): every wedge acts each round; a
correctly paired wedge is enhanced by the pairing, and enhanced again when a pointer doubles its action. Phase 2 adds
pointers and the player's mutations, which change a wedge's letter permanently. Phase 3 continues: more pointers,
more mutations.
- Open question from the designer: are pairs the PLAYER owns enhanced too? Default (mine): yes. A complementary pair
  the player owns across the wheel gets the same bonus, so a mutation is two-sided: break their pairs, complete your
  own. Round 3 note to follow.
- Abilities (to be redone with round 3): C-G pairs bond harder | more pointers sooner | corp repairs one mutation |
  the pair bonus is larger | a mutated letter can be changed back by the corp.

## Dropped
THE CAREGIVER is not a boss (call 6B). Its nurse marker (a marker that walks the wheel and repairs the wedge it stands
on) is kept as an idea for a regular tier 3 wheel; it is not built.
