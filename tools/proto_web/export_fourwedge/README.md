# Four-wedge export for the Godot port (plan step B0)

Machine-readable half of the four-wedge netrun combat: a second engine can be written from this folder and checked
against the goldens. Source: the `FW` block of `tools/proto_web/four_wedge.html`, **engine v28** (v28 = the corp changes a wedge of yours for a turn: the NULL wedge type and a forced HEAL, used by the racks `sterile` and `dialysis`; `surgical`, `sterile`, `dialysis` renumbered; a script entry may now name one of your slots with a mode; the digest is unchanged, the wedge field for a changed type also takes 5 = NULL; section N; v27 = the five street-end racks: five more enemies of tier `RACK` and the seeded rack order, `data/rack.json`, section M; no new rule, the digest is unchanged; v26 = the HQ boss AUTOCLAVE and bench assists: one more enemy, the SEALED wedge state, the barrier cleanse, two more wedge fields and two more digest fields, a new golden step kind `assist`, `data/boss.json`, section L; v25 = the guided first fight: one more enemy, a fight that forces its first four moves, one more digest field, `data/guide.json`, section K; v24 = 29 talent and implant lines and one more wedge field, section J; v17 = status phase 1: WEAKENED, TOXIN, EXPOSED, rules in ENGINE_ORDER.md section E; v18 = FIELD MEDIC rework, v19 = every mode card on corp wedges, section F; v20 = talents and implants, section G; v21 = the 14 uniques and three more majors, section H; v22 = status phase 2 (CORRODE, THORNS, CHARGED) and the tag template v1.3 family names, section I; v23 = five more elite enemies, data only, plus one rule: a DEFEND gives THORNS per THORNS card it holds),
page last changed in the commit of this export on `claude/four-wedge-proto-abf076`. `data/export_info.json` holds the sha256 of the
engine block the export was made from; the commit of the export is `git log -1 -- tools/proto_web/export_fourwedge`.

## Regenerate and check
```
node tools/proto_web/export_fourwedge/export_fw.js       # data + goldens (about 1 min; exits 2 if a card, status or state is in no golden)
node tools/proto_web/export_fourwedge/replay_golden.js   # replays every golden; exit 0 = all digests equal, preview = result
node tools/proto_web/four_wedge_check.js                 # the engine's own check (about 5 min)
```
No dependencies, no DOM. Two export runs give identical bytes. The export reads the page; it changes nothing in it.

## Files
| file | content |
|---|---|
| `ENGINE_ORDER.md` | setup, playing a card, SEND IT step by step, the late step, the tick, the wheel turning, enrage |
| `data/cards.json` | 87 cards (v21: + the 14 uniques, rarity `Q`, and the dead card GLITCH, rarity `J`; neither is ever offered by `FW.offer`; v22: + CORRODE and THORNS; `family` is a family name, `ENERGY`, `DRAW` or `BASIC`): cost, rarity, `plays_as` (buff / now / power), sheet ids (`kind`, `target`, `family`, `tags`), `only_on`, `exhaust`, `converts_to`, the page's rule line, the four readings, the card-face text of `docs/handoff/fourwedge/CARD_FACE_TEXT.json` |
| `data/statuses.json` | the nine counts a wedge can hold (reading, leaves, hook, sides; `helps` = a helpful state: THORNS), the cap, the seventeen named wedge states (v22: + CHARGED) with their condition (incl. the guard states REFLECTING, COUNTER, MIRROR, LEECH of tag sheet v3), two flags without a sheet name |
| `data/families.json` | twelve families (class, signature, grow cards, counter enemy), the pool, the starter deck, the uncommon list (powers are rare, the rest common) |
| `data/targets.json` | the eight targets, with the two that are not in the tag sheet yet: `TG_ANY_WEDGE`, `TG_WEAK_CORP_WEDGE` |
| `data/enemies.json` | eleven Solace enemies (v23: six of them elites, listed in `elites`, their own pool): layout, wedge health, walls, signature status, enemy power, spin list, opening and loop script, enrage turn |
| `data/config.json` | lever defaults (`FW.CFG`), needles, type order, fight setup, run structure |
| `data/rng.json` | the generator and shuffle source, seeding, sample hands for four seeds |
| `data/talents.json` | v20: the 12 signatures (each names a family), 17 majors, 18 minors, the CROSS-TRAINED rows; state, numbers, line and hook per row; the fight's inputs and outputs |
| `data/implants.json` | v20: the 54 implants, same fields (ids = `I_` + the Campaign B id) |
| `data/uniques.json` | v21: the 14 uniques as cards: `card` (the id in cards.json), `line`, `cost`, `cost_when` (deck / play), `adds_card` (GLITCH, added by the campaign) |
| `data/rack.json` | the street-end racks: the set and the seeded order a campaign draws at its start (ENGINE_ORDER.md section M), with the order for seeds 1 to 20 as a check |
| `data/boss.json` | the HQ boss AUTOCLAVE (barriers, phases, quarantine, abilities and the site that switches each off) and the four bench assists (ENGINE_ORDER.md section L). Goldens ending in `_boss_h<sites held>` carry `held` and `bench` (pass them to `newFight`) and steps `{"assist":[class, slot]}`; a wedge row has two more fields at its end: turns sealed, SAPPER charge |
| `data/guide.json` | the guided first fight: enemy, fixed deck, the four forced steps and every line shown (ENGINE_ORDER.md section K). `enemies.json` holds its wheel (`training`, `guide: true`); three goldens end in `_guided` |
| `data/export_info.json` | engine label and hash, counts, anything not covered |
| `golden/NN_<family>_<enemy>_<deck>_<policy>_s<seed>[_mode].json` | 77 fights, 1497 steps; 41 won, 36 lost. The last one (`77_virus_warden_grown_greedy_s1_block_elite`) is an elite fight: keys `corp_hp_bonus` and `enrage_shift` (pass them to `newFight` as `corpHpBonus`, `enrageShift`; 0 in every other fight), kept because taking either out alone changes it. All four mode cards are played on corp wedges and FIELD MEDIC on your own (see `covers` in `index.json`). 8 (`_lever`) run with levers off their defaults. 26 (`_perks`) are started with talents and implants: keys `perks`, `holster`, `en_bonus` (pass them to `newFight`), and in `index.json` `perks_proven` = the perks whose removal changes that fight. Every one of the 76 FIGHT perks is proven by a fight; EXTRA MAG once per family, LONG ARM once per family that has a reach. Some perk fights also set the lever `amp`. The last 14 (`_unique_<card>`) hold one unique in the deck and the opening hand (SECOND HOLSTER); each is kept only when the card was played and the fight differs from the same fight with the card's line switched off (`unique_proven` in `index.json`) |
| `golden/index.json` | per fight: outcome, turns, steps and what it covers; `not_covered` is empty |
| `golden/offers.json` | the reward offers of 36 runs (12 families x 3 seeds) |

## Goldens
A fight file: `enemy`, `seed`, `family`, `mode`, `cfg`, `deck` (set the levers in `cfg` on the config, `{}` = all defaults, then start with
`newFight(enemy, seed, family, deck, {mode})`; reset the levers after the fight),
`start` (digest), `steps`, `end` (outcome, turn, the full state object). A step is either
- `{"play":[hand index, wedge slot or -1], "card": id, "digest": ...}`, or
- `{"end":1, "events": [[kind, slot, owner, late]...], "board": ..., "digest": ...}`: SEND IT, then the wheel turns.
  `board` is the wheel right after SEND IT and before the wheel turns; the forecast made before SEND IT must give the
  same board. `events`: `act`, `skip` (a jammed or TIME BOMB action) and `tick` (slot -1), in order.

Digest layout (`FW.digest`, the board unpacked):
`[turn, rot, energy, enrage, rng, hand, draw, discard, powers (sorted), spoils, draw bonus, next spin shown, recycle card,
anchor, belt used, integrity, integrity shields, down, (unused), perks held (sorted), credits earned, discounts left, turn counters, fight counters, guided steps done (v25; 0 outside the guided fight), bench assists left (v26, `class:count` pairs), boss state (v26, `phase/p3/cursor/outlined slots/abilities off`, "" outside a boss fight), board]`
(v20 added the five fields before the board; the two counter fields are `key:value` pairs sorted by key and joined by ",", see ENGINE_ORDER.md section G), and
`board = [outcome, [wedge x 12]]`, `wedge = [owner P/C, health, block, kept block, VIRUS, JAM, MARK, buffs joined by ",",
just taken, reflect guard, counter guard, mirror, hardwire, HAYWIRE, corp mode (0 none, 1 WALL MODE = acts as DEFEND, 2 FIELD MEDIC = HEAL, 3 TURRET MODE = ATTACK, 4 SIGNAL MODE = STATUS; v18 added 2, v19 added 3 and 4), (unused), drain guard, first letter of its type, WEAKENED, TOXIN, EXPOSED, CORRODE, THORNS, refit turns]` (24 fields; v17 appended three counts, v22 two more, v24 one (`sr`: turns a changed corp wedge stays changed, FIELD REFIT), so fields 0..22 are where they were; the three new counts of v17 are
appended, so fields 0..17 are where they were).

Lever fights (v17): `hot 2`, `probe 2`, `cascade 2`, `firestorm 2`, `sterile 2`, `weakened 2`, and `exposed 2 + exploit 2 +
sideEffect 2`; v22: `thorns 2`. Each was kept only because its lever card was played and the fight ends in a different state than with the
defaults, so a port that reads a lever wrongly fails it.

Coverage: every card is played at least once; every status lands on a corp wedge; every named state occurs; all six
enemies and the three integrity modes; wins and losses; wedges taken both ways; late actions, skips, ticks, enrage.
Two players wrote the moves: `greedy` (the move with the best forecast) and `cover` (seeded random, prefers cards it has
not played yet). Neither is a balance statement.

## Lever defaults
`data/config.json` `cfg`. The ones a port will meet first: energy 3, hand 5, your wedge health 8, a taken wedge arrives
with 4, status cap 9, MARK +2, enrage up to 3 (then +1 per turn after 8 more turns), FORTIFY 3, SPIKE 2, FOLLOW-UP at
most 6 extra actions, BLAST at most +3, EXECUTE below 3 health, TRIAGE 3, OVERDRAW 2, PAINT 2, BOOTSTRAP 2, OVERDRIVE +2, BATTERY +1, HAYWIRE 1 (2 under a needle), and the single-card numbers of FIRESTORM, BLACKOUT, COUNTERMEASURE, SHORT CIRCUIT, FEEDBACK, DEADLINE, AMPLIFIER, SPOILS, LIFELINE, FOCUS, FOLLOW-UP / MOMENTUM, HOT, PROBE, CASCADE, STERILE and the turn-1 jam; integrity 16 (core) or 5 (block)
with 2 free shields, reward rarity 60 / 37 / 3.

## NOT in this export
- The phase 2 and 3 statuses (THORNS, CORRODE, CHARGED, BURN, REGEN, PLATING, MIRRORED). Phase 1 is IN since v17.
  EXPLOIT and SIDE EFFECT are draft cards that carry the count and the trigger; the designer has not played them.
- Data-driven decay: `leaves` / `hook` in `statuses.json` describe each status; the rule is hand-written in the
  resolver (ENGINE_ORDER C3.3, C4, C7).
- Card rules as data: each card's effect is code in `info`, `doAct` and `play`. `cards.json` carries ids, numbers that
  are levers, and text.
- Signature "+" forms (design draft only: `docs/design/v2/FOUR_WEDGE_SIGNATURES.md`), other corps, the street /
  campaign around the fight.
- Talents and implants whose state is not FIGHT: DEAD MAN'S SWITCH (not built) and the campaign-only rows. The page
  has no picker for perks and never offers a unique: they are fight inputs only (a perk list, a deck).
- The campaign side of a unique: when it is offered, that taking it adds GLITCH (`adds_card`), which implant is
  "first" for DEAD AIR (the engine drops the first implant in the list it is given).
- Sheet differences: `TG_ANY_WEDGE` and `TG_WEAK_CORP_WEDGE` (v14) are not in the tag sheet; SOLDERED is no wedge state
  (SOLDER changes the type for good). MIRROR IMAGE's paper state is COPYING (not built).
- Dead in the engine, do not port: `info.scramble` / the buff-steal path (`steal`, `w.sto`), `s.life`, `w.fu`, `s.fuI`.
- The page's UI (wheel drawing, forecast marks, card faces): the art pass owns the look.
