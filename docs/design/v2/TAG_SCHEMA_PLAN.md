# Tag template -> export data: implementation plan (prototype session, 2026-11-30)

Source: `docs/design/power_template/TAG_TEMPLATE.md` (branch claude/tag-template-9cb5a5 @ 0308cf96f; section numbers
below are its). Sent to the port BEFORE building so the schema change is mirrored in one sync. Nothing here is built.
Order after V59b: drop A (schema) -> drop B (engine reads tags) -> gap drops C1.. -> Power Growth Audit rework.

## Principles
- Drop A changes DATA ONLY: no rule, no number, no golden moves. The port mirrors the whole schema from drop A.
- Old fields stay beside the new ones until the port says it no longer reads them (one sync at least); every new
  field is derived by a table in the exporter, not typed per row, so it cannot drift from the page.
- Anything that changes a result comes later, each behind its own lever with the old value.
- Vocabulary is closed: a value not in `tags.json` fails the export. A new verb or value needs a ruling.

## Drop A: schema (one sync, behavior-neutral)
New files in `tools/proto_web/export/data/`:
| file | holds |
|---|---|
| `tags.json` | the vocabulary, versioned (`template_sha`): 12 families with netrun face / raid face / scaler, `_colorless`; every axis and its values (sections 2A-2F); `carries` matrix (section 3); bounds per object type (section 4) |
| `hooks.json` | triggers, filters, scalers, verbs (section 5), each with `modes` (netrun / raid / campaign) |
| `enemies.json` | the 10 raid units re-described: `body`, `behaviors` (non-default pairs only), `defense {armor, shield, hp}` |
| `assists.json` | schema + empty `rows` (object type ASSIST, section 9) |
| `boss_abilities.json` | schema + empty `rows` (corp axis `boss_ability`; the five bosses of HQ_BOSSES.md come later) |

New fields on existing rows (all optional-free: every row gets every field its object type carries):
| rows | new fields |
|---|---|
| every power grower (cards, uniques, implants, talent_wheel, cell_doctrine, weapons, mods, devices, traits, chains, relics, site assets, classes) | `object_type`, `scope` (NETRUN / RAID / CAMPAIGN / BOTH), `family` (1-2, or `[]` = colorless), `class`, `rarity5` (COMMON / UNCOMMON / RARE / EPIC / UNIQUE / STARTER) or `tier` for talents (SIGNATURE / MAJOR / MINOR / SEAM) |
| cards, uniques, junk | `card_kind` (ATTACK / POWER / POS), `keywords[]`, `target`, `lifetime` (DECK / FIGHT / TURN), `origin` (REWARD / STARTER / CREATED / CORP), `enters` (DRAW / DISCARD / HAND / EXHAUST) |
| weapons, mods, devices | `fire_pattern`, `damage_type`, `damage_tags[]`, `delivery`, `range_band`, `strong_vs[]`, `applies[]` (states) |
| implants | `applies_to[]` (today always `["NETRUN"]`) |
| statuses | `state_id` in the `target_state` / `segment_state` vocabulary, `side` |
| `raid_counter.json` | `answered_by {family, damage_type, damage_tag}` beside the role names |
| every `ops/*.ops.json` row | `hook {trigger, filters[], verb, scaler}` in template words; `ops/vocabulary.json` entries gain `template_word` |

Derivation tables (in the exporter, listed in `tags.json` under `legacy_map`):
- fight tag -> family: BLOCK GUARD, DISABLE JAM, VIRUS CORRODE, SPLASH BLAST, MARK HUNT, DELAY FUSE, POINTER STEER,
  ENERGY FLOW, DRAW INTEL, FIRE SURGE, CHAIN MOMENTUM, POWER RIG.
- raid role -> family: BLOCK and MEND GUARD, SLOW JAM, SHRED CORRODE, BOMBARD BLAST, SNIPE HUNT, REDIRECT STEER,
  ECON FLOW, SUPPORT INTEL, KIT RIG, DAMAGE colorless. TRAP (FUSE) and RATE (SURGE) are new roles with no rows yet.
- rarity -> rarity5: start STARTER, common COMMON, uncommon UNCOMMON, rare RARE, unique UNIQUE; EPIC has no rows yet.
- weapon types EXPLOSIVE and SILENT become `damage_tags`; AUTO / HEAVY / BUILD / TECH stay `fire_pattern`.
- today's damage is `KINETIC` unless a row already says otherwise (Pulse weapons ENERGY, virus VIRUS).

Checks (new `export/tag_check.js`, run by the export): every value is in the vocabulary; every object type carries
exactly the axes of the `carries` matrix; every ops row has a `hook`; report (not fail) ORPHAN tags, objects with no
build and UNANSWERED enemy behaviors, as the census the gap drops must drive to zero. A port of `our_inventory.py` to
`tools/proto_web/balance/tag_census.js` replaces the V58a census.
Goldens: none re-recorded; all four sets replay unchanged; fingerprint unchanged. Levers: none.
Not in drop A: the K6 offer table, any new content, any mechanic.

## Drop B: the engine reads tags (behavior-neutral where tags equal names)
| lever (default; old) | what it switches |
|---|---|
| `tagHooks` (1; 0 = name lists) | payoffs, partner hints, trait synergies and raid counters read `family` / `damage_tags` / `fire_pattern` from the row instead of card, weapon-type or role names ("combos key on tags, not names") |
| `chargeState` (1; 0 = per-card timers) | every delayed charge is one state `CHARGED(turns, value, owner)` with ON_CHARGE_SET / ON_DETONATE; needed by the Bloom boss, no number changes |
Every case where the tag read gives a different answer than the name list is listed for a ruling before it is switched
on (expected: few; the 37 orphan tags have no reader either way). Goldens re-recorded only for those cases.

## Drop A2: template v1.1 vocabulary (data only; after drop B lands, same files)
Source: `ADDENDUM_v1_1.md` and `data/tag_template_v1_1.json` on claude/tag-template-9cb5a5 @ d1e51e68c (answers the
TS-A gaps). `tags.json` `template_sha` moves to it. Applied by the derivation tables only:
- Verbs CLEAR, PREVENT, CAPTURE, MOVE_CARD, ADVANCE; the mapped ops (stack_mul, spend_hp, power, turn_flag,
  fight_flag, health_mod, r_wave, r_wave_append) take their v1.1 words; `legacy_map.op_no_word` should end empty.
- Triggers: ON_HIT in both modes, ON_ENEMY_ACTS, ON_TICK, ON_RAID_END, ON_FIGHT_END; end-of-turn leftovers as
  ON_TURN_END + PER_COUNT(LEFT ...); `legacy_map.trigger_approx` should end empty.
- States: every state gets a `holder` (YOU, YOURS, CORP, UNIT, THEIRS); new EMPOWERED, HASTED, DRAINED, RESISTANT;
  the 12 statuses with `state_id` null get their v1.1 mapping.
- Census readers: FUSE, MOMENTUM and SURGE readers that exist but were unmapped are counted (addendum section 4).
No rule, number or golden moves. New field: `holder` on statuses rows (told to the port with the sha).

## Gap drops (content; each behind its own master lever, new ids tagged, listed in VS1_NEW_TONIGHT.md)
| drop | fills | mechanics levers it needs |
|---|---|---|
| C1 | the 6 objects with no build (5 doctrines, W_CHAIN) | - |
| C2 | talents in both modes (1 of 48 today), with K5 bounds (active 50-100 %, bench 5-10 %) and T3 signatures | `talentBoth` |
| C3 | cell doctrines in both modes (0 of 7) | `doctrineBoth` |
| C4 | raid halves for about a third of the implants (`applies_to` RAID), T4 prices | `implantRaid` |
| C5 | enemy axes live: SHIELD, STEALTH, SLOW, SWARM units; damage types and tags that matter (PIERCE vs SHIELD, AP vs ARMOR, EXPLOSIVE area) | `dmgTypeRule`, `shieldRule`, `behaviorRule` |
| C6 | the designer's 20 weapon ideas on the axes (section 7), plus a VIRUS weapon; roles TRAP and RATE | uses C5 |
| C7 | assists (one per benched operative, every fight, restock at a shop) | `assistRule` |
| C8 | K6 offer table (fight type x netrun tier -> rarity %), K7 event data, K2 pool sizes | `rarity5Rule` |
Gate after the gap drops (template `gate_after_depth_pass`): no ORPHAN, no UNANSWERED, every grower at verdict OK,
boss mean win rate about equal across reference builds. Balance tables re-run each drop. Then the audit rework.

## Calls I am making unless told otherwise
1. Talent tier framing (T1, left to this session): majors multiply, minors add.
2. `rarity5` EPIC stays empty until C8; nothing is re-priced in drop A.
3. GLITCH dumped by a corp plan is `origin CORP`, `lifetime FIGHT` (it lives in that fight's piles and is gone after
   the fight; the drop A agent verifies this on the page). GLITCH added by a unique's cost (PLAGUE HEART, KINETIC
   WALL) is `origin CREATED`, `lifetime DECK`.
4. Old field names (`kd`, `role`, `r`) are kept through drops A and B and removed in one later drop on the port's word.

## Port answers (2026-11-30, no objection to the plan)
- snake_case, arrays for multi-value, enum values UPPER_CASE strings, `id` is the join key in every new file, no
  nesting deeper than one dict level. Field names are frozen once drop A lands.
- `enemies.json` is a new file keyed by the existing unit ids (unit rows and their goldens stay untouched).
- The talent wheel's sticker colors are a port field keyed by the talent tag (`tag_colors`: BLOCK, BOMBARD, DAMAGE,
  ECON, KIT, MEND, SHRED, SLOW, SNIPE, SUPPORT). Drop A adds `family` beside the tag and renames nothing; any later
  rename lists old -> new in its drop note so art can recolor.
- Each drop's sha is sent as it lands; the port syncs one at a time. C6 weapon art is routed by the port.
