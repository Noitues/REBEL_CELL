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
  (Ruled 2026-12-01: this is not a special core rule. You win by taking every wedge, and you can only damage or take the
  wedges that are not sealed. The quarantine may seal your own wedges too.)
- Abilities: a second barrier from the start | seals last one turn longer | a cleansed corp wedge regains half its
  integrity | sealed corp wedges repair twice as fast | the barrier defuses delayed charges.

**Prototype (browser page v61-1, BOSS1, 2026-11-30).** Built and playable in `tools/proto_web/campaign_auto.html` as a dev scenario group "HQ boss: AUTOCLAVE" (not in the campaign, whose HQ fight stays the stub): real fight engine, real cards, the reference decks (`boss1-<build>-<ok|strong>-h<0|3|5>`). Order of resolution: `tools/proto_web/export/ENGINE_ORDER.md` section W; data: `export/data/boss_autoclave.json`, `boss_abilities.json`; every number is a lever `boss1*` (master `bossProto`). It is on the BLOCK SERVER's wheel, enrage and spins; the stub's own phase effects (PURGE integrity, 4th pointer, FINAL PROTOCOL) are off and the plan has no WALL or SEAL step.
- Numbers: barrier boundaries after screen slot 2 / 8 / 11 (3, 9, 12 o'clock); phase 2 at 4 owned, phase 3 at 8; quarantine 2 / 2 / 4 then 6 wedges per END TURN; seal life 1 / 2 / 1 turns (+1 with LONG SEALS); a sealed corp wedge mends 1 a turn from phase 2 (x2 with FAST MENDING); REGROWTH = 50 % of its starting integrity; the 12 o'clock barrier and the six-wedge quarantine arrive 3 turns into phase 3; the order steps 5 wedges around the ring (0 5 10 3 8 1 6 11 4 9 2 7); no integrity added to the boss (`boss1Hp` 0).
- Readings (page v67-1, lever `boss1Ruled`; the rulings are the designer's of 2026-12-01, the rest are marked "mine"): (1) the barrier is a boundary of the wheel on the screen, between the 2 and the 3 o'clock wedge (ruled: stands), 9 o'clock after slot 8, 12 o'clock after slot 11; (2) "crosses" = the END TURN spin carries it over, in either direction, so a spin of 3 sends three wedges over (mine); (3) the cleanse takes virus, every wedge status, the mark, guard and the countermeasure; it does not take wheel-wide statuses (HARDEN, ENRAGE), plating of the runner, integrity, or the FIREWALL shield (structure); a SEALED wedge is skipped; it happens at the spin, before the pointers fire (mine); (4) the quarantine is announced at the END TURN before and picks from ALL wedges, yours too (RULED: "#2 can quarantine yours, and does not need to leave two open. Players should plan on quarantining their own so the corp ones are open"); the order is fixed (step 5 around the ring), a wedge that is already sealed is skipped, so taking a wedge changes the later outlines; the next three outlines are shown in phases 2 and 3 (phase at 4 and 8 owned: ruled); (5) a sealed wedge, either side, is the engine's SEALED: it does nothing (a sealed corp wedge's protocol and counterattack do not run, a sealed wedge of yours does not fire), nobody can target or hurt it (RULED), its statuses hold (no tick, no decay, none lands); the quarantine is part of the wheel, not a plan step, so JAM / STUN do not stop it (mine); (6) phase 3 seal life is 1 (with 4 to 6 wedges a turn a longer seal would close the wheel; phase 3 seal 1 turn: ruled); (7) there is NO core rule: "for autoclave its just a take over the wheel wins", so the win is owning every wedge, only a wedge that is not sealed can be damaged or taken, the CORE is an ordinary wedge (RULED; the old "every second outline starts with the CORE" is gone); when every corp wedge is sealed there is nothing to damage or take that turn: the player ends the turn and waits, the seals fall on their own and the fixed order never holds one corp wedge under seal for more than a few turns (proved in `boss1_fixture.js`: 180 random-play fights, longest run of fully sealed turns 2, every fight ends); (8) the defaults hold A3, B3, C3: SECOND BARRIER, LONG SEALS, REGROWTH off, FAST MENDING and DEFUSING BARRIER on (mine); (9) ability 5 removes the charges on a wedge that crosses (TIME BOMB, TIME LOCK, ...), it is a state removal on the CHARGED state, not a detonation (mine); (10) BLOCK stays hard-countered: the barrier strips the guard of the runner's wedges (RULED: change nothing); (11) bench assists and the retry raid are not built. Lever `boss1Ruled` 0 = the v66-1 page exactly (the corp-only quarantine that keeps two corp wedges open, never seals the last one and starts every second phase 3 outline with the CORE).
- Measured under the v61-1 rules (lever `boss1Ruled` 0; not re-measured, no win-rate benches in FX1) (30 seeds per cell, fight search; table in the BOSS1 report): OK decks 7 % / 87 % / 93 % at 0 / 3 / 5 sites held, STRONG decks 48 % / 96 % / 100 %. BLOCK is far below the others at 3 held (OK 40 %, STRONG 57 %, 66 turns on average: the cause is not investigated), POINTER and VIRUS OK decks 63 % and 67 %; no number was tuned.
- **Campaign (page v74-1, lever `boss1Camp`; BOSS1b, 2026-12-02).** The campaign's Corp HQ fight is AUTOCLAVE (lever 0: the stub). Held sites: the tier 3 sites A3 to E3 whose `state` is `claimed` when the fight starts, read again at the start of every attempt (a site the corp retook is `taken` and does not count); each held site switches one ability off (A3 SECOND BARRIER, B3 LONG SEALS, C3 REGROWTH, D3 FAST MENDING, E3 DEFUSING BARRIER). The HQ site brief and the boss node say which abilities are OFF before the fight. Bench assists (G3 / G4: one per class, once per fight, everyone but the runner) work against the boss's own pieces: a sealed wedge (quarantine) and the barrier's cleanse are the only boss rules they meet (see ENGINE_ORDER section AK). Losing the fight (ruling B5, P3): no campaign end. The runner is lost for good (the safety net saves once, as in any lost netrun), the boss is restored to full (the next attempt is a fresh fight) and a **retry raid** starts at once: the Heat 100 raid on our HQ, one more wave (`retryWaveAdd` 1) and every wave at 125 % of its units, rounded up (`retryWavePct`); no raid slot is added. Raid held (HQ above 0): another boss attempt with another operative (shops between, as ever); raid lost (HQ 0) or no operative left: campaign lost. A further boss loss repeats this and the retry raid does not grow again (`retryStack` 0). The loss screen says one line: "AUTOCLAVE HOLDS. SOLACE STRIKES BACK: defend the HQ." Winning the boss fight wins the campaign exactly as the stub does. The pool of bosses is data (`boss_pool.json`, one entry today, no RNG draw).

## 2. THE BLOOM
The boss is one mass that fills the wheel; the player starts with one small wedge. Turn pattern: divide -> consume ->
rest -> repeat.
- Divide: the mass splits off a bud (a normal wedge). Kill it and the wedge becomes the player's.
- Consume: the mass reaches for the player wedge next to it with a number shown a turn ahead. Integrity plus guard at
  least that number: it holds. Less: it is absorbed and the mass gains its integrity. No heart.
- Rest: the mass does nothing and takes extra damage.
- Phase 2: two buds per divide, two reaches per consume; every absorbed wedge also heals the mass.
- Phase 3 (call 2: "Buds act like our delayed timebombs"; confirmed: "Bud is exactly like a timebomb, does a set
  value damage and if it overcomes our wedge, then take it over. Defense and Wedge HP is the counter"): each bud
  carries a visible countdown and a damage value. At zero it hits the player wedge beside it for that value; if the
  hit is more than the wedge's defense plus integrity, the bloom takes the wedge over. Counter: kill the bud first,
  or stack defense and integrity on the wedge. Seeds on the player's far side (second front) stay as proposed.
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
- Abilities: one more patient per wave | virus spreads two wedges | one triage card fewer in the deck (confirmed) | patients arrive with a shield | a discharged patient is readmitted once.

## 4. INFORMED CONSENT
Punishment first. The fight opens with conditions applied to the player; each tier 3 site held removes one before the
fight. The boss makes three offers during the fight; each lifts one condition and makes the final phase stronger.
- The three liftable conditions are drawn at fight start from those still live after the sites pruned the list (call
  4B), and each is revealed only when it is offered. Fewer than three live: that many offers (confirmed).
- Phase 1 Diagnosis, offer 1 at its end. Phase 2 Treatment, offers 2 and 3 at fixed turns. Phase 3 The bill: each
  accepted help adds one wedge that must die last and brings the enrage one turn sooner.
- Conditions (six, so at least one is always live): SHORT HAND (one card fewer) | COPAY (first card each turn costs 1
  more) | SEDATION (one player wedge sleeps each turn, fixed order) | RINSE (player statuses wiped every rotation) |
  RESTRAINT (spin and pointer cards move one step less) | PAPERWORK (a FORM card that does nothing joins the hand
  each turn).

## 5. HELIX (round 3 ruled)
The wheel is the double helix seen from above: twelve wedges are six base pairs, each wedge bonded to the wedge
straight across. Letters A, T, C, G; A pairs with T, C with G. Sheet: `docs/handoff/vs1/sheets/hq_boss_helix_r3.html`.
- The letter is the action: A attacks, T spreads toxin (virus), C cures (repairs), G guards (shields).
- Every wedge acts each round. A wedge in a correct pair (letters fit, one side owns both ends) acts stronger; a wedge
  under a pointer acts twice; both stack. C-G holds three bonds and A-T two, so the C-G bonus is the larger.
- Pairs the PLAYER owns get the same bonus. A wedge keeps its letter when captured.
- Phase 1: the boss opens with all six pairs correct and three pointers; taking one wedge of a pair breaks the bond.
- Phase 2: pointers are added on a fixed schedule; the player gets mutations. A mutation changes one wedge's letter
  for the rest of the fight (on a corp wedge it breaks the pair and changes its action; on the player's it can
  complete a pair). Mutation cards are added to the player's discard pile at each phase transition.
- Phase 3: more pointers, more mutations; the corp rewrites one letter a turn, shown a turn ahead, to restore its
  pairs. The core takes double damage on a turn the corp has no correct pair (mine, from the sheet text; not a call).
- Abilities (mine, not yet reviewed): C-G pairs bond harder | more pointers sooner | the corp rewrites two letters a
  turn | the pair bonus is larger | one fewer mutation card per phase transition.

## Dropped
THE CAREGIVER is not a boss (call 6B). Its nurse marker (a marker that walks the wheel and repairs the wedge it stands
on) is kept as an idea for a regular tier 3 wheel; it is not built.
