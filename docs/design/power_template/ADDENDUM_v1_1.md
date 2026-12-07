# Tag template v1.1 addendum (2026-11-30)

Answers the prototype's TS-A gaps (game-v2 247427d14: `tags.json` `legacy_map.op_no_word`, `trigger_approx`,
`status_to_state_id`; `docs/design/v2/TAG_CENSUS.md`). Machine-readable copy: `data/tag_template_v1_1.json`.
Rule used: add a word only when a family needs it as a **reader or maker** or both modes share it; otherwise map to an
existing word with an argument. All choices below are vocabulary calls, not design (no designer sheet needed;
logged in DECISIONS).

## 1. Verbs

| prototype op(s) | v1.1 word | new? | note |
|---|---|---|---|
| clear_virus, clear_debuffs, unmark, purge_marks, scrub, wheel_status_reset | **CLEAR(state, holder, n \| all)** | new | the inverse of APPLY; both modes (raid: cleanse a jam, put out a burn); readers: ON_STATE_CLEARED is not added (ON_STATE_EXPIRES covers it, with `cause: CLEARED`) |
| defuse | CLEAR(CHARGED, holder) | map | the FUSE answer; also how the Bloom's buds are countered |
| cancel, immune | **PREVENT(what: damage \| state \| play \| move, holder, n)** | new | "the next X does not happen"; SHROUD, SEALED immunity, ANTIBODY |
| play_lock | PREVENT(play, filter) | map | HANDSHAKE junk = "PREVENT(play of others) while held" |
| take, retake | **CAPTURE(target, new_owner)** | new | the takeover verb; both sides (netrun take / corp retake; raid site claimed / lost; Bloom bud takes a wedge). ON_TAKE stays the trigger |
| junk_exhaust, shuffle_discard | **MOVE_CARD(card filter, from_zone, to_zone)** | new | fires ON_EXHAUST / ON_DISCARD / ON_SHUFFLE / ON_CARD_ENTERS; the deck-zone archetype needs it |
| charges_advance | **ADVANCE(countdown, ±n)** | new | moves any countdown (CHARGED, REBOOT, a delayed strike, a corp ability "shown a turn ahead"); a FUSE reader and maker |
| stack_mul | APPLY(state, n = PER_STACK(state) × k) | map | no verb: MULTIPLY is the scaler |
| spend_hp | GAIN(HP, −n) with tag COST | map | add the tag `COST` to the hook record so "pay health" cards can be found |
| power | MODIFY_RULE with lifetime FIGHT | map | the POWER card kind already marks it; RIG reads "powers in play" |
| turn_flag, fight_flag | MODIFY_RULE with lifetime TURN / FIGHT | map | |
| health_mod | MODIFY_RULE | map | |
| r_wave_append | CREATE(unit, body / behaviors) | map | corp side uses the same CREATE |
| r_wave | CONVERT(unit A → unit B) | map, widened | CONVERT now means "count or turn x into y"; corp doctrines are CONVERTs of the wave |

Verbs v1.1: DAMAGE, APPLY, **CLEAR**, **PREVENT**, GAIN, DRAW, CREATE, MOVE, **MOVE_CARD**, BLOCK, PLACE, REPEAT,
CONVERT, **CAPTURE**, **ADVANCE**, MODIFY_RULE, SPREAD (17).

## 2. Triggers

| prototype trigger | v1.1 word | new? | note |
|---|---|---|---|
| hit.after, area_hit (netrun) | **ON_HIT** in both modes | widened | ON_HIT(damage type \| tag \| AREA) was raid-only; a netrun payload or area hit now uses it |
| hit.overkill | ON_TAKE + EQUAL_TO(overkill) | map | netrun "kill" = take; raid: ON_KILL + EQUAL_TO(overkill) |
| hit.taken, hit.protocol_on_ours | ON_DAMAGE_TAKEN | as before | |
| proto.run (a corp protocol runs), raid unit shoots / smashes | **ON_ENEMY_ACTS(kind)** | new | both modes; THORNS, counter-protocol, decoys, boss abilities |
| r.tick_start, r.tick_end | **ON_TICK(start \| end)** | new | the raid's sub-round step; many raid effects are per tick |
| r.aftermath | **ON_RAID_END** | new | pairs ON_RAID_START; add **ON_FIGHT_END** for the netrun (StS combat end, 11 objects) |
| end.energy_left, end.marks, end.hand, turn.energy | ON_TURN_END + PER_COUNT(LEFT: energy \| marks \| hand) | map | the "leftover" is a count argument `LEFT`, not a trigger |

## 3. States (the 12 statuses with no state word)

Every state now carries a **holder**: YOU (the runner / the cell), YOURS (your segment / operative / device), CORP
(the wheel / the corp side), UNIT (a raid enemy), THEIRS (a corp segment). The same word serves both sides.

| status | holder | v1.1 state word | new? | family |
|---|---|---|---|---|
| FOCUS | YOU | **EMPOWERED** (+damage per stack) | new | SURGE (raid face: an operative's damage buff, BEACON, dug-in) |
| TEMPO | YOU | **HASTED** (acts sooner / costs less) | new | MOMENTUM (raid face: extra action, QUICK DRAW, OVERCLOCK) |
| THROTTLED | YOU | **DRAINED** (less energy / credits) | new | FLOW (negative) |
| STATIC | YOU | WEAKENED (deals less) | map | JAM |
| FRAGILE | YOU | EXPOSED (yours take more / enter weaker) | map | CORRODE |
| REBOOT | YOURS | CHARGED(holder CORP, resolves by CAPTURE) | map | FUSE (corp side: a countdown that takes your segment back) |
| REBOOTW | CORP | a corp ability that APPLYs CHARGED on your key takes | map | FUSE |
| ADAPT | CORP | **RESISTANT(damage type \| source)** | new | none (a defense state); boss abilities and units use it too |
| ANTIVIRUS | CORP | RESISTANT(VIRUS) | map | |
| ENRAGE | CORP | EMPOWERED(holder CORP), trigger ON_PLAY(POWER) | map | SURGE (corp side) |
| HARDEN | CORP | GUARDED(holder CORP) | map | GUARD (corp side) |
| PWALL | YOURS | GUARDED | map | GUARD |

State words v1.1: the TS-A 22 + EMPOWERED, HASTED, DRAINED, RESISTANT (26), each with a `holder`.

## 4. A reader for each family that has none

The census counts a reader when a hook's filter, scaler or trigger names the family or its state. Two of the three
gaps are partly mapping misses; each family also gets reader *shapes* for the depth pass (shapes, not content).

| family, mode | why it reads as empty | v1.1 fix (mapping) | reader shapes for the depth pass |
|---|---|---|---|
| FUSE, netrun | charges are read through `seg_no_charge`, `has_charges` (mapped to IF_CHARGED but not counted as FUSE) | IF_CHARGED, ON_CHARGE_SET, ON_DETONATE, ADVANCE and PER_COUNT(CHARGED) count as FUSE readers; REBOOT now maps to CHARGED (corp) | "+n per charge armed on the wheel" (PER_COUNT CHARGED); "when a charge goes off, draw 1" (ON_DETONATE); "your charges go off 1 sooner" (ADVANCE); "a payload on a CHARGED segment ..." (IF_CHARGED) |
| FUSE, raid | traps and delayed strikes have no reader word | ON_DETONATE fires when a TRAP or DELAYED hit lands; PER_COUNT(armed traps in reach) | "a trap going off jams the unit" (ON_DETONATE → APPLY JAMMED); "+1 damage per armed trap within 2" (PER_COUNT); "units HELD on a trap take x2" (IF_TARGET_STATE) |
| MOMENTUM, netrun | the take counts (`taken_this_turn` ×21, `takes_in_turn`, `takes_in_fight`, `chain_active`) map to PER_COUNT / IF_COUNT without a family | count `takes` and `chain_active` as MOMENTUM readers; TEMPO → HASTED (MOMENTUM state) | already present once mapped (CHAIN payoffs scale on takes this turn) |
| MOMENTUM, raid | no maker and no reader | makers: ON_KILL chains (`chain`, `chain_any`, `kill_pay`, `knock`) count as MOMENTUM; new count **kills (this round \| this tick)** | "+1 damage per kill this round" (PER_COUNT kills); "a kill makes it HASTED" (ON_KILL → APPLY HASTED); DEADEYE-style extra shot on kill |
| SURGE, raid | RATE makers exist; RAMP, AUTO-count and shot scalers are not mapped to SURGE | `r_auto_ops_near` (SWARM TACTICS, VOLLEY), RAMP, `vol_shots`, `hose` count as SURGE readers; FOCUS → EMPOWERED (SURGE state) | "+1 damage per shot it fired this tick" (PER_COUNT shots); "every 3rd shot is free / x2" (ON_EVERY_NTH); "EMPOWERED operatives fire +1 shot" |

New count ids for PER_COUNT: `kills` (round / tick), `shots` (tick / round), `armed_traps` (reach), `charges`
(wheel / ours / theirs), `LEFT` (energy / marks / hand at END TURN).

## 4b. Field name in the export

The template's talent `tier` (SIGNATURE / MAJOR / MINOR / SEAM) is exported as **`grower_tier`** (prototype TS-A): the
old `tier` field is already read by the port. Read the template's `tier` as `grower_tier` wherever it meets data.
Status (prototype, 2026-11-30): v1.1 is queued as data drop A2 in game-v2 `docs/design/v2/TAG_SCHEMA_PLAN.md`, after
drop B; target `op_no_word` and `trigger_approx` empty, all 12 statuses with a state_id, FUSE / MOMENTUM / SURGE
readers counted.

## 5. Census rule change (for TAG_CENSUS.md)

A hook counts as a reader of family F when it names: F's family tag, F's state words (TS-A `state_to_family` plus the
four new states), F's verbs (ADVANCE and CLEAR CHARGED → FUSE; CAPTURE → MOMENTUM maker; REPEAT → SURGE), or F's
counts (takes → MOMENTUM, charges / armed traps → FUSE, shots / AUTO operators near → SURGE, kills → MOMENTUM).

## 6. v1.2: designer rulings on the Power Growth Audit v2 (2026-12-02)

DECISIONS 2f80e6784 (port-campaign-b). Q1 (majors vs the signature) and Q2 (opening-bonus minors) are **open**: the
designer reviews them first, so their defaults are withdrawn and the template does not change for them.

| ruling | template change |
|---|---|
| Q3 A: opening-bonus implants become triggers | implants are NETRUN only and act in fights, on the bench and on the street. **ON_ASSIST_USED** moves from Campaign to Netrun triggers (the bench). New netrun street triggers: **ON_NODE_ENTER(node kind)** and **ON_STREET_REWARD(take \| skip)**. Campaign ON_REWARD now means campaign rewards only. |
| Q4 B: no signature for every class build | none: signatures stay class flavor; cards and assists carry builds (W_WRECK, W_GHOST and the GUNNER assist changes stand) |
| Q5 A: name reads become tag reads | new card keyword **AREA** on area payloads; combos read tags or keywords, never card names |
| Q6 A: raid lures, spotting, kit stay with devices | none |
| Q7 A: scaffolding removed | implant `applies_to` drops RAID (C4 `implantRaid`); no talent netrun faces from `talentBoth`, no doctrine openings from `gapC1` |

Assists are NETRUN (designer 2026-12-01), so their `scope` row in TAG_TEMPLATE section 9 now says so.

## 7. v1.3: one vocabulary, and the states of the tag and status sheet (designer 2026-12-06)

Ruled with the tag and status sheet and four-wedge's phases plan ("1A 2A 3A 4A 5A 6A 7A", port DECISIONS 2026-12-06).

**Family words, both modes (raids included).**

| template v1.2 | v1.3 | note |
|---|---|---|
| GUARD | REFLECT | |
| JAM | JAM | |
| CORRODE | VIRUS | |
| BLAST | BLAST | |
| HUNT | MARK | |
| FUSE | DELAY | |
| STEER | AIM | the POINTER family; its signature is AIM (ruled 12-04) |
| SURGE | HOT | |
| MOMENTUM | FOLLOW-UP | |
| RIG | REWIRE | |
| FLOW | ENERGY | a pool, not a build family |
| INTEL | DRAW | a pool, not a build family |
| - | HAYWIRE | new (HACKER) |
| - | DRAIN | new (FIXER) |

Each family keeps its raid face (raid roles unchanged); `data/tag_template.json` carries `was` on every renamed family.

**States.** The state list is the sheet's (`data/tag_status_sheet.json`, `states_v1_3` in `tag_template.json`): one count
per wedge, each with how it goes down, both sides unless marked. Ruled changes to the sheet:
- STUNNED cut (on a THREAT it is JAM 1).
- GUARD sits on the guard card: "takes the hits aimed at its neighbors", no link between wedges.
- CORRODE is one effect: "gains no block".
- PRIMED folded into THORNS (TRAP's netrun form is THORNS).
- Cut with them: TRACED, CORRUPTED, SEALED.

New statuses come in four-wedge's order: WEAKENED, TOXIN, EXPOSED (phase 1); THORNS, CORRODE, CHARGED (phase 2); BURN,
REGEN, PLATING, MIRRORED (phase 3). One color per family; a sub-family's status gets its own glyph in that color.

The prototype's `tags.json` still carries the v1.2 words; a tag drop renames them (routed by the port coordinator).
