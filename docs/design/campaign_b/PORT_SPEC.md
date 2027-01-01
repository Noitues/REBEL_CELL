# REBEL_CELL Campaign B: port spec (browser prototype to Godot 4.7 / GDScript)

Written 2026-11-14 by the prototype coordinator session, on the designer's order of the same day:
"Make a port spec for all of it, a prompt for a new session to do the port effort. Ensure this new branch will
rework all effected docs as well as the code. Be sure to review the parallel art passes so the porting session
can find (approve with me) the right version to make the final art vision."

Companions in this folder: `ART_CANDIDATES.md` (the art review and the picks the designer must make) and
`PORT_SESSION_PROMPT.md` (the prompt that starts the port session).

## 0. What is being ported, and what state it is in

**Source.** One browser page, `tools/proto_web/campaign_auto.html` (about 1.26 MB, branch `game-v2`), called
Campaign B. It holds the whole game loop the designer chose between 2026-11-05 and 2026-11-14:

| Layer | Prototype engine | One line |
|---|---|---|
| Fight ("netrun node") | `TK` (Takeover) | A 12-segment wheel. Cards take corp segments; the corp runs a visible plan and retakes. Won at 12 segments. Exact forecast, nothing hidden, no turn limit. |
| Street ("netrun") | `CMA` | An 8-node branching street per site. Run health carries, no refill. Rewards, shop, removal, upgrade, uniques. |
| Raid | `AM` | A grid autobattler on a street layout. Operatives carry weapons; emplacements sit on claimed city sites. Four steps: INCOMING, CREW + SHOP, PLACE, WATCH. |
| Campaign | `CMA` | City sites in tiers; claim sites by netruns; Heat 25 / 50 / 75 / 100 triggers raids; 3 of 5 tier 3 sites, then the corp HQ. HQ integrity 0 = lost. |

**Machine-readable half of this spec.** `tools/proto_web/export/` (written by the v34 export task): content
tables, every lever, layouts, reference decks and crews, golden runs, the RNG description and
`ENGINE_ORDER.md`. The port is written from those files, not by re-reading the page. Section 3 lists them.

**What the designer has and has not approved (do not overstate this in any doc):**
- Fights: played on a phone on 2026-11-13, "fine". Walls and seals "ok, not great but will be alright and needed".
- Raids: **not approved.** He could not read them on a phone on V30; V31 / V32 redid the presentation; he has
  not reviewed since. His verdict is pending. The raid RULES are the best current guess; the raid SCREEN must
  be readable before he will judge the rules.
- Campaign: no human has played a full campaign since V15. No bot campaign was run on V33 / V34. The economy
  ("can a campaign afford an OK deck") was never measured.
- Tuning is unfinished on purpose. The designer: "our combat and raid tuning should largely not affect
  reintegration efforts. New abilities and effect will, but ok."

## 1. The one architectural rule: data driven

Three layers, with a hard line between them:

1. **Data.** Every card, implant, unique, status number, wheel, corp plan, strength row, street rule, price,
   weapon, unit, chain, role, layout and lever is a read-only Resource (or a config field) GENERATED from the
   export JSON by an importer tool. No rule code holds a number, a card id or a wheel id.
2. **Rules.** Pure `RefCounted` classes under `scripts/core/`. They implement a closed vocabulary of effect
   operations, statuses, plan steps, unit rules and chain rules. They read data; they never branch on a
   content id.
3. **Views.** Scenes and UI. They show what the rules report and emit intents upward.

Consequences, which are the acceptance test for "data driven":
- **A tuning change** (any number, a card's cost, a wheel's segments, a strength row, a price, a layout, a
  reference deck) is a change to the export data, a re-run of the importer, and zero code changes. The port
  proves this with a test: change three levers and one card in a copy of the data, re-import, and the golden
  runs for those change while no script changes.
- **A new card built from existing operations** is data only.
- **A new ability** (a new operation, status, plan step, unit rule or chain) is one handler, its data fields,
  its schema check, and its test. This is the only kind of design change that costs code.
- The export lists every card / status / device whose behavior is a hand-written function in the prototype
  ("effects that live only in code"). Each of those becomes a named operation with parameters in the port.
  If two cards differ only by a number, they share an operation.

**Source of truth over time.**
- Until the port reaches rule parity (section 6, gate G2), the PROTOTYPE is the tuning bench: changes are
  made in the page, re-exported, re-imported. Generated `.tres` files are never edited by hand.
- At G2 the designer decides the switch: after it, the Godot data is the source and the prototype is frozen
  (tagged). Until he says so, both stay in step through the importer.
- The importer is idempotent (same input, same bytes out), sorts by id, and fails loudly on an unknown field,
  operation or id.

## 2. Branch, scope and the swap

- **Branch:** a new branch `port-campaign-b`, cut from the head of `game-v2` (which already holds the v2 city,
  HQ, jack-in, save and test tooling, and is 426 commits ahead of `main`). `main` is the old v0.9 game and is
  not touched. Nothing is pushed without the designer's word (push gate).
- **Build beside, then swap** (the decision the v2 port plan already took, kept): the new core sits beside
  the Shifting Waves and Infected Tide code with one seam in the netrun and one in the raid entry, so the
  suite stays green. The old code and content are deleted in their own late slice (S10).
- **Replaced by this port** (delete in S10, not before): `scripts/core/waves_*`, `scripts/state/waves_*`,
  `scripts/ui/waves*`, `content/waves`, `scripts/core/solace_tide_*`, `scripts/state/solace_tide_state`,
  the Tide raid UI, `bloom_rules` where only the Tide used it, firmware / daemons content and schemas (their
  role is taken by implants and uniques), the old map generators where the street replaces them, the old
  wheel (`wheel_math`, `scripts/ui/wheel`, `content/rings`, `content/slices`) if S0 finds nothing else uses it.
- **Kept and reused:** the autoloads (`RngService`, `SaveService`, `ContentRegistry`, `RunManager`,
  `SignalBus`), `id_sort`, the UI kit, the 3D city (`scripts/city3d`, the city data and planner formats), the
  HQ scenes, jack-in and prewarm, the street view (`scripts/netrun_art`, `street_route_*`), the test tooling
  (`tools/run_tests.py`, `precommit.sh`, `run_windowed.py`, the playtest harness), the process docs.
- **S0 confirms this list by reading the code.** It was drawn from file names and the earlier port plan, not
  from a dependency walk.
- Old saves are not migrated: the save version is bumped and an old campaign file is refused with a clear
  message (log it in DECISIONS).

## 3. Inputs: the export (read these first)

`tools/proto_web/export/` (see its `README.md` for the build id and commit it came from):

| File | Holds | Becomes in Godot |
|---|---|---|
| `data/levers.json` | every lever: id, default, group, description | generated typed config resources (section 4.2) |
| `data/cards.json`, `implants.json`, `uniques.json`, `junk.json` | netrun content with upgrade tiers and prices | `content/b/cards`, `implants`, `uniques` |
| `data/statuses.json`, `protocols.json` | statuses and segment types | `content/b/statuses`, `protocols` + handlers |
| `data/builds.json`, `classes.json`, `talents.json`, `traits.json` | the 12 builds, 4 classes, talents, rolled traits | `content/b/builds`, `classes`, `talents`, `traits` |
| `data/wheels.json`, `plans.json`, `strength_table.json` | corp wheels, plans, tier-only strength rows | `content/b/wheels`, `plans`, config |
| `data/street_gen.json`, `campaign.json` | street shape, rewards, prices, sites, Heat, raid schedule | config + `content/b/sites` |
| `data/weapons.json`, `mods.json`, `devices.json`, `emplacements.json` | raid kit | `content/b/raid/...` |
| `data/units.json`, `doctrines.json`, `raid_levels.json` | corp raid forces and scaling by Heat | `content/b/raid/...` + config |
| `data/chains.json`, `roles.json`, `rbuilds.json` | role synergies | `content/b/raid/...` |
| `data/layouts.json`, `site_slots.json` | 16 library layouts in the layout format, validator rules, slot rules | `content/b/raid/layouts` + validator |
| `data/ref_decks.json`, `ref_crews.json`, `scenarios.json` | reference decks per build and band, reference crews, built-in scenarios | test fixtures + a dev scenario menu |
| `golden/fights/*.json`, `golden/raids/*.json` | recorded runs: spec, seeds, moves, a state digest after every move, forecasts | parity tests (section 6) |
| `rng.json` | algorithm, stream derivation, 20 sample values per stream | `ProtoRng` + its test |
| `ENGINE_ORDER.md` | numbered order of resolution, with source function names | the text the rules are written from; folded into GDD and TECH_SPEC |

If the export is missing something a slice needs (S0 checks: a full-campaign golden, undo / reset rules, the
session-log format, the bot), the fix is an addition to `export_proto.js`, never a hand-copied number.

### 3.1 The export as delivered (first cut c22fd517, 9803ca66 at build `v34-1`; regenerated at `v36-1`, ada9363d)

Checked by the coordinator: `node tools/proto_web/export/replay_golden.js` replays 83 files, 3,241 steps, 0
mismatches. Counts: 741 levers, 174 cards, 52 implants, 14 uniques, 25 statuses, 12 builds, 29 wheels, 8
strength rows, 8 protocols, 25 weapons, 11 mods, 11 devices, 6 emplacements, 32 talents, 18 traits, 10 units,
8 doctrines, 7 chains, 16 layouts, 180 reference decks, 60 reference crews, 2,217 scenarios, 51 golden fights,
32 golden raids (109 rounds). Extra files: `data/code_only.json`, `data/export_info.json`,
`golden_sources/designer_logs.json`.

**The prototype is NOT data driven where it matters most. This is the largest job in the port.**
- All 174 card effects are hand-written functions (`TK.CARDS.<id>.fn`), with their numbers inside
  expressions such as `c.up?4:3`. The export gives the card texts per tier (which carry the numbers), the cost
  cut and the ++ rider as data, and the function SOURCE in `code_only.json` (630 functions in all).
- The same is true of every status behavior, the 14 unique effects, segment types and protocols, the plan-step
  runner, raid devices, chains, weapon star riders, traits, talents and the raid round resolver.
- So section 1's "closed vocabulary of operations" does not exist yet. **Slice S1b designs it:** read the 630
  functions, define the smallest set of operations (with typed parameters) that expresses them, and rewrite
  every card, status, unique, device, rider, trait and talent as a list of operations with numbers in data.
  A behavior that fits no shared operation gets its own named operation; it never becomes an id check in
  rule code. S1b's output is reviewed against the card texts (every number in a text must come from a data
  field) and proven by the golden runs in S3 / S4 / S6.
- Until S1b is done, "tuning is data only" holds for levers, wheels, strength rows, prices, layouts and
  reference sets, but not for card numbers. Say so at G1.

**Gaps S0 must close in the export (extend `export_proto.js`; never hand-copy):**
1. Tables the script could not reach inside the page closure, exported only as source text: `TURRET_SITES`,
   `SYS`, `DOCTRINE_PUN`, `DOCTRINE_SYN`, `RB19` (so trait pair synergies, doctrine punish / synergy, `rb19`
   and turret sites are null in the JSON). `genLayout` was not found at all. Add a small export hook to the
   page (no behavior change).
2. Golden coverage holes: unique `U_DEAD`; statuses THROTTLED, STUN, WALL, PWALL; the combined
   SIGNATURE:CRUSH plan step; about 21 of 174 cards never played. Add hand-scripted fights.
3. Raid goldens stop at the round result: `aftermath` (retake, take-back, HQ damage) is not recorded, and
   chain ids are not in the digest. Add both.
4. No full-campaign golden exists. Add at least 3 (seeded, bot-played, digest at every node and raid end).
5. RNG: ten streams are documented, but it is not verified that no eleventh exists (shop rolls,
   `doctrineWave`), and the draw order inside each function was not enumerated. Verify by instrumenting the
   generator and logging stream and call site over a full campaign.
6. `ENGINE_ORDER.md` has a "Not traced" list (node / site entry bookkeeping, shop move legality, recruit flow,
   unique roll pick order, per-type `fire()` and protocol detail, `hit()` modifiers, raid shop rolls, merge
   rules, `genPaths`). Trace each before the slice that implements it.
7. 13 raid levers have no description; lever `group` is null where the description has no colon; status
   `levers` lists are empty. Fill these so the generated config is readable.
8. Golden files do not name their RNG streams and seeds; a lost fight's digest collapses to
   `{screen, last}`. Add both.

**RNG trap, already known:** the generator is a mulberry32 variant; the fight stream's state is
`(seed * 2654435761) | 0`, a DOUBLE product then ToInt32, so the product loses low bits above 2^53. `ProtoRng`
must reproduce that double arithmetic, not 64-bit integer math.

**Health-loss sources in a fight** (for the S4 "no unavoidable damage" test): segments retaken at END TURN
(only those owned at the start of resolution); BURN junk in hand at END TURN; the CRUSH / WAVE penalty when
the locked segment is lost; TRACED doubling; direct protocol trace (dormant: 0 on every row in v34, capped);
holding 0 segments; unique cards with a health cost. SHROUD absorbs any of them. BURN is the nearest thing to
unavoidable (a draw and hand-space problem): flagged for the designer, open item 9.

## 4. Mapping: prototype concept to Godot home

Names are a proposal; S0 fixes the name map with the designer (the GDD words win over prototype words).
All new code is statically typed, one class per file, under the usual folders.

### 4.1 Rules (pure `RefCounted`, `scripts/core/`)

| Prototype | Godot | Notes |
|---|---|---|
| RNG (see `rng.json`) | `core/proto_rng.gd` + `RngService` streams | Section 5.1. |
| TK fight state, card play, END TURN | `core/takeover_rules.gd`, `takeover_resolver.gd`, `takeover_session.gd`; state in `state/takeover_state.gd`, `takeover_segment_state.gd`, `takeover_deck_state.gd` | Written from `ENGINE_ORDER.md`, turn section. |
| Card effects | `core/takeover_effects/` one handler per operation, registered by operation id | Closed vocabulary; data picks operations. |
| Statuses | `core/takeover_statuses.gd` (+ handlers) | Holder, duration rule, tick point come from data. |
| Corp plans (`SEQS`), WALL, SEAL, CRUSH, WAVE, boss phases | `core/takeover_plan.gd` | Plan steps are data; step kinds are handlers. |
| Exact forecast | `core/takeover_forecast.gd` | Must be the resolver run on a copy, not a second implementation. Test: forecast equals real. |
| Strength table (`TK.TIER`) | config + `core/takeover_setup.gd` | Reads tier and node type only. **Never reads the player's build** (ruling 2026-11-12). |
| Street generation, node types, rewards, shop, prices, unique roll | `core/street_generator.gd`, `street_session.gd`, `reward_rules.gd`, `price_rules.gd`; state in `state/street_state.gd` | Rising prices for removal / upgrade / transform; flat card prices per rarity; implants priced one by one. |
| AM raid: layout, validator | `core/raid_layout.gd`, `raid_layout_validator.gd` | Layout format is data. Must accept arbitrary street shapes (section 7). |
| AM raid: tick resolution, targeting, movement | `core/raid_resolver.gd` (replaces the Tide one at the swap), `raid_session.gd`; state in `state/raid_state.gd`, `raid_unit_state.gd` | Written from `ENGINE_ORDER.md`, raid section. Ties by id (rule 7). |
| Roles and chains | `core/raid_chains.gd` | Chain kinds are handlers; numbers are data. |
| Emplacements on claimed sites, supply, retake | `core/raid_sites.gd` | Sites come from the campaign state. |
| Campaign: sites, tiers, claims, Heat, raid triggers, HQ integrity, recruit, operative loss, win / lose | `core/war_campaign_rules.gd`, `heat_rules.gd` (reworked); state in `state/campaign_state.gd` (reworked), `operative_state.gd` (own deck per operative, weapon, traits) | |
| Session log (designer asked for logs, seeded saves, restart) | `core/session_log.gd` + `SaveService` | Same record kinds as the prototype log so tools can read both. |
| Bots (`CMA_BOT`, `AMR_BOT`) | `tools/` only, not in `scripts/` | Used for smoke runs and soak tests. They never steer design. |

### 4.2 Data (`scripts/data/` schemas, `content/b/` resources, config)

- One schema per content kind listed in section 3. Each has `validate()`; each gets a check in
  `tools/schema_smoke_checks.gd`; the set is logged once in `docs/DECISIONS.md` as the Campaign B schema entry
  (CLAUDE.md rule 8 asks for minimal schema change: this port is the exception, and the entry says so).
- Levers: the importer generates typed config resources from `levers.json`, grouped as the prototype groups
  them: `content/config/b_fight_config.tres`, `b_street_config.tres`, `b_raid_config.tres`,
  `b_campaign_config.tres`, with schema scripts generated beside them. Code reads typed fields. No lever is
  read by string in rule code.
- The importer: `tools/import_b/import_b.gd` (headless Godot script) reads `tools/proto_web/export/data/*.json`
  and writes the resources; `tools/import_b/check_import.gd` re-reads them and compares counts and a content
  hash with the export. Both are part of `tools/precommit.sh` when the export or a schema is touched.
- Text: all player-facing strings in US English, through the existing string tables.

### 4.3 Views (`scenes/`, `scripts/ui/`)

| Screen | Reuse | New |
|---|---|---|
| Campaign map | `scripts/city3d` city view; claimed / contested / corp site states as markers | Heat track with the four raid marks, HQ integrity, operative roster |
| Street (netrun) | street view, room kit, jack-in | 8-node branching route, node cards (fight, elite, shop, event, cache, boss), run health |
| Fight | UI kit, card widgets if they fit | The 12-segment wheel with pointers, corp plan strip, exact forecast on END TURN, statuses, walls / seals, hand, energy, health; "unusable card is red and says why" |
| Rewards, shop, removal, upgrade, unique offer | kit | Stat-diff tooltips; prices that show the next price |
| Raid | 3D city or a 2D street map (art decision, see ART_CANDIDATES) | The four steps with a pinned action bar; paths, ranges, wave preview; role colors; chain callouts in playback; outcome facts (no grade) |
| HQ | HQ scenes | Recruit, weapon inventory and manual merges, talents |
| End screens | campaign_end | Per ART_CANDIDATES |

Before art lands, every screen ships with placeholders and theme hooks. Mouse and keyboard at text 1.0 only
(CLAUDE.md scope). The prototype's phone layout is not a port target, but its lessons are requirements:
section 7.

## 5. Parity: how the port is proven equal to the prototype

### 5.1 RNG
- Implement the prototype's generator exactly in `ProtoRng` (pure GDScript, 32-bit integer math with explicit
  masks; `rng.json` gives the algorithm and 20 values per stream for seed 1). `RngService` hands out
  `ProtoRng` streams for the Campaign B core, derived from the campaign seed the way `rng.json` states, with
  the stream names it lists. Stream state is saved.
- Test: the 20 values per stream match bit for bit. With that, golden runs replay exactly, including
  shuffles and rolls. (The v2 port could not do this and fell back to distribution bands. Do not repeat it.)

### 5.2 Golden runs
- `golden/fights` and `golden/raids`: each file is a scenario spec, seeds, the ordered moves and a digest
  after every move. The port's tests load the spec, apply the moves and compare every digest and every
  forecast. A mismatch names the file, the move index and the first differing field.
- The digest format and the order of resolution are in `golden/README.md` and `ENGINE_ORDER.md`.
- A fix for a mismatch goes into the Godot rules. If the prototype is wrong (a real bug), fix the page,
  re-export, and log it in DECISIONS; never bend a golden by hand.
- S0 adds what the first export may lack: at least 3 full-campaign goldens (seeded, bot-played, digests at
  every node and raid end), and coverage rows for anything the export's coverage table lists as uncovered.

### 5.3 JavaScript to GDScript traps (every rules brief repeats these)
- **Numbers.** JS has one number type. Decide per field whether it is an int or a float and say so in the
  schema. `Math.round` rounds halves up (toward +infinity); GDScript `round()` rounds halves away from zero:
  write one `proto_round()` and use it everywhere the prototype rounds. `Math.floor` on negatives, `|0`
  truncation and `%` on negatives differ too: use the helpers, test them against `rng.json`-style tables.
- **Sorting.** JS `Array.sort` is stable; GDScript `sort_custom` is not. Every sort gets a total order
  (key, then content id, then node id), which is also CLAUDE.md rule 7.
- **Iteration order.** Never depend on Dictionary order. Where the prototype iterates an object, the export
  states the order; the port iterates a sorted array.
- **Shared references.** The prototype mutates plain objects freely. In Godot, content Resources are
  read-only: copy numbers into state objects at fight / raid start.
- **Undefined and falsy.** A missing field in the export means the prototype's default; the importer writes
  the default explicitly, so rule code never tests for "missing".

## 6. Slices, in dependency order

One agent at a time (designer rule after the memory crashes). Each slice ends with `tools/precommit.sh`,
its docs updated in the same commits (section 8), and a hand-back against its acceptance list.
Gates: **G1** data in, **G2** rule parity (headless), **G3** playable placeholder game (designer playtest),
**G4** art in, **G5** swap.

| # | Slice | Depends | Acceptance |
|---|---|---|---|
| S0 | Inventory, name map, export gaps, doc skeletons | none | Dependency walk confirms section 2 lists; name map approved by the designer; export extended (campaign goldens, any gap); the GDD v3 outline and the new MILESTONES section are written; DECISIONS entry "Campaign B replaces Shifting Waves and the Infected Tide" with the designer rulings of 11-05 to 11-14 cited. |
| S1 | Schemas, importer, config generation | S0 | All content imported; counts and hash equal the export; `validate_content` and the schema smoke test pass; the "tuning is data only" test (section 1) passes on the importer. **G1.** |
| S1b | Operation vocabulary: every card, status, unique, device, rider, trait and talent rewritten from its prototype function into operations with numbers in data (section 3.1) | S1 | Vocabulary document approved by the coordinator; every number in a card text comes from a data field; no content id in rule code; hand-backs list any behavior that needed its own operation. Proven by goldens in S3, S4, S6. |
| S2 | `ProtoRng`, number helpers | S0 | Bit-identical streams; rounding and sort helper tables pass. |
| S3 | Fight core: state, card play, statuses, effects | S1b, S2 | Every operation and status has a test; golden fights replay up to their first END TURN. |
| S4 | Fight core: END TURN, plans, walls / seals, crush / wave, escalation, boss phases, forecast, fight end | S3 | All golden fights replay exactly; forecast equals real on 300 random turns; no turn limit; no unavoidable damage (a test lists every health-loss source and its answer, from the v34 hand-back). |
| S5 | Street: generation, session, rewards, shop, prices, uniques, run health, operative loss | S4 | Seeded street replays match; price rules tested; unique roll 33 / 66 / 100 % by the rule in the data; fight types can be masked by a config flag (`maskTypes`, default as the designer rules at G3). |
| S6 | Raid core: layouts, validator, resolver, roles, chains, emplacements, site slots | S1b, S2 | All golden raids replay exactly; the validator accepts the 16 library layouts and rejects each rule's counter-example; a layout generated from real city streets passes or is rejected with a reason (section 7). |
| S7 | Campaign: sites, claims, Heat, raid triggers, HQ integrity, recruit, classes, talents, win / lose, session log, save / load | S5, S6 | Full-campaign goldens replay exactly; save, load, replay equals no-save run; old saves refused cleanly. **G2: rule parity.** The designer decides the source-of-truth switch. **Status 2026-11-15 (S7 + S7b): the 3 goldens replay from move 0 to the end (432 / 432 checkpoints; only the bots' choices injected, the port proven equal to the page before each), save / load at 4 points per golden = no-save run, old / newer / foreign / drifted saves refused, session log, seeded restart; raid planning moves 2655 / 2655 page probes. Awaits the G2 gate run.** |
| S8 | Screens with placeholders: campaign map, street, fight, rewards / shop, raid (four steps), HQ, end | S7 | One flow test per screen; a full campaign playable by mouse; the raid screen passes the readability checklist (section 7). **G3: designer playtest in Godot.** His notes are triaged before anything else is built. |
| S9 | Art integration per `ART_CANDIDATES.md`, in the order the designer picks | S8, designer picks | Art-pass session owns the look; build wires data and hooks; one comparison sheet per screen approved by the designer. **G4.** |
| S10 | Swap: delete Waves, Tide, old content and tests; final docs pass; full suite once | S8 (S9 may trail) | Suite green in isolation; smoke and validate pass; no doc mentions Shifting Waves or the Infected Tide as current rules. **G5.** |

Parallel work is possible only between sessions that do not run Godot at the same time; inside the port
session, one agent at a time.

## 7. Raid requirements that the prototype taught (binding)

1. **Any street layout.** Designer 2026-11-11: "we are going to lay our raid paths over the real city streets
   and they will be forced to be different layouts." The resolver takes a layout as data; the validator states
   why a layout is rejected; S6 feeds it layouts cut from the real city data, and S8 shows a raid on one.
2. **Claimed sites are where defenses go.** The original concept, re-confirmed 2026-11-11: netruns gain
   territory; the corp raids to retake sites and assault the HQ. Emplacement slots, levels by site tier,
   supply and retake limits are data.
3. **Readability checklist** (he could not read V30 on a phone; "visuals will help immensely"): paths and
   intersections visible before placing; every range drawn when a piece is picked; the incoming waves
   previewed as pictures, not sentences; one primary action pinned on screen per step; no wall-of-text panel
   anywhere (hard fail, also in the raid visual vision); role colors consistent between shop, map and
   playback; the playback shows why a kill happened (chain callouts); the result is facts (held, leaked,
   sites lost, HQ damage), no letter grade.
4. **HQ damage only when a raid reaches the HQ**, flat. Raids at Heat 25 / 50 / 75 / 100.
5. Operative role synergies first, scale second; cash must be required; no shop padding with the solution;
   no hired guns.
6. Raid rules may still change after his review. Because of section 1, that is data plus, at worst, a
   handler.

## 8. Docs the port branch must rework (same branch, same slices as the code)

No doc is left describing the old game as current. Each slice updates the docs it invalidates; S10 does the
final sweep.

| Doc | Change |
|---|---|
| `docs/GDD.md` | Becomes v3. Section 2 Combat: Takeover fight replaces Shifting Waves. Section 3 Campaign: sites, tiers, 3 of 5 then HQ, Heat marks, HQ integrity, permanent operative loss. Section 4 City / netruns: the 8-node street. Section 5 Operatives: own deck per operative, classes, traits, weapons. Section 6: implants and uniques replace firmware and daemons. Section 7 Raids: the grid autobattler on claimed sites replaces the Infected Tide. Appendix: content lists generated from the data, not typed. Rules text is written from `ENGINE_ORDER.md`. The old text moves to `docs/design/v2/GDD_v2_archived.md`. |
| `docs/TECH_SPEC.md` | Section 1 gains the data-driven rule (this spec, section 1). Section 2 layout. Section 4 RNG: `ProtoRng`, stream list. Section 5: the Takeover core replaces wheel math. Section 6: street generator. Section 7: raid resolver and layouts. Section 8: save version and refusal of old saves. Section 9: golden parity tests, importer checks. |
| `docs/MILESTONES.md` | A new milestone block for S0 to S10 with the gates G1 to G5 as acceptance; the M-series for Waves marked superseded, not deleted. |
| `docs/DECISIONS.md` | Append only: the replacement decision, the schema entry, the save break, the name map, each parity fix that changed the prototype, every open question for the designer. |
| `docs/STYLE_GUIDE.md`, `docs/ART_BIBLE.md` | Updated only from designer-approved picks in `ART_CANDIDATES.md` (S9). Until then they carry a banner: combat and raid sections describe the retired screens. |
| `docs/TEST_SUITE.md`, `tests/test_manifest.json` | New tiers: importer, parity (golden), flow. Old Waves / Tide tests listed for deletion at S10. |
| `docs/CONTENT_SLICES.md`, `docs/GAP_ANALYSIS.md` | Rewritten against the new content kinds, or archived with a pointer if they no longer serve. |
| `docs/ART_REINTEGRATION_PLAN.md` / `_PROMPT.md` | Superseded by `ART_CANDIDATES.md` decisions; mark and point. |
| `docs/design/v2/PORT_PLAN.md` | Marked superseded by this spec (its decisions 1 and 2 are kept here; decision 4 is replaced by section 5.1). |
| `CLAUDE.md` | "Read before working" points at GDD v3 and this spec; the Solver section stays; add the importer and parity commands; rule 5 names the new config files; the one-line game description changes ("spinning 30-tick wheels" is no longer true). |
| `README.md`, `.claude/HANDOFF.md` | README: current game in two paragraphs. HANDOFF.md belongs to the session that owns it: the port session writes its own hand-off, it does not edit the 2026-11-07 one. |
| `docs/handoff/netrun_art/MAILBOX_TO_ART.md` | New B-entries for every art ask; the Running board updated. |
| `docs/process/*` | Unchanged unless a rule here contradicts them; then a CP entry. |
| `tools/proto_web/export/README.md` | The "prototype concept to Godot home" table filled from section 4 and kept current. |

## 9. Constraints: designer rulings the port must not break

Fights: exact forecast, nothing hidden. No turn limit. Escalation soft and capped. Elites start weaker. Won
at 12 segments. No forced health loss of any kind (2026-11-14: the opening trace was removed; damage comes
only from mechanics the player can play around; an overpowered deck losing 0 to 5 % is fine). No base energy
refund. The corp never scales off or aims at the player's build; difficulty is the tier-only strength table
tuned against hand-made reference decks. Randomness is never tailored to the build ("If the randomness
happens to hurt the player then so be it"). In the real game, fight types are masked: only regular versus
elite is shown. Walls (between two of the caster's own segments, one turn) and sealed segments (immune to
everything) exist for both sides; crusher and wave enemies need them. No per-turn take cap.

Street and campaign: run health carries across a street, no refill. Runner loss is permanent. Own deck per
operative. Signature devices on. Fair first hour. Every build viable and every build countered. Prices:
repeatable actions rise per use, cards are flat per rarity, implants are priced by value and never rise,
uniques have costs. No hired guns.

Raids: section 7.

Process: designer feel is the gate; bots and critics never steer. Playtest feedback is triaged before it is
acted on. No tutorial work. US English. Text 1.0, mouse and keyboard. Nothing deferred silently: every
finding gets a slice or a DECISIONS entry.

Shelved, do not build: the second ring (only possible continuation: phased bosses where a new ring flies in,
low priority).

## 10. Open items the port session carries (ask the designer; do not decide alone)

1. Raid verdict on the V32+ presentation (pending). Until then the raid rules are provisional.
2. Should losing a site to a retake bite harder?
3. The economy check: can a campaign afford an OK reference deck by tier 3? Run it on the prototype (bot
   campaign with the reference shopping lists) or in Godot after G2; report, do not tune without him.
4. Known tuning gaps (data only, not port blockers): OK decks lose too much health late; FIRE weak against
   seals; VIRUS and ENERGY weak at the boss; BLOCK boss fights long; the snipe line no better than guns;
   bombard / shred best on 14 of 16 maps; he has never won Heat 100.
5. `maskTypes` default for G3.
6. The name map (prototype words to GDD words).
7. The source-of-truth switch at G2.
8. Every art pick in `ART_CANDIDATES.md`.
9. BURN junk: SETTLED 2026-11-14: "Burn as is"; more junk kinds and answers approved (v35: DEAD CODE, LEAK, TOLL, HANDSHAKE; SWEEP, DEFRAG, TRASH FILTER). Still wanted: choosing which card to exhaust, a discard answer. Was: answered only by junk-exhaust cards or a
   small hand. Does it pass "no forced health loss"?
10. After v34, VIRUS OK still wins 0 % at the boss (data; not a blocker).

## 11. Machine and process rules (repeat in every brief)

- Read `CLAUDE.md`. One agent at a time. Godot runs: tests through `python tools/run_tests.py` (fast tier to
  iterate), windowed only through `tools/run_windowed.py`, solvers only through `tools/run_solver.py`.
- Never start python reading a script from stdin, and never tack a python filler onto a command; write a
  `.py` or `.js` file and run it by path. Never pipe Godot output; log to a file and read the file.
- All temp, logs and scratch on `D:/rc_tmp` (`TEMP` and `TMP` set there for commits and precommit).
- Between gates: `bash tools/precommit.sh --base game-v2`. The full suite once at G2, G3 and G5, on a quiet
  machine, never three times.
- Never push without the designer. Merge finished slice branches into `port-campaign-b` promptly.
- Art asks go through the mailbox files; read the art mailbox at the start of every turn.

## 12. Added after the first cut (2026-11-14, prototype v35 / v36)

- Counts in section 3.1 are from v34. v35 added 2 neutral cards, 1 implant, 4 junk kinds and plan steps that
  dump them; v35 / v36 added six boss variants behind `bossVar` (AUTOCLAVE A / B / C: virus cleanse; DEMINER,
  CAISSON, BAFFLE: delayed-charge and area counters), all off in the campaign roll (`purgeBossPct`,
  `blastBossPct` 0). Take counts from `tools/proto_web/export/data/export_info.json`, not from this text.
- Finding to carry into tuning: the designer's fully built deck is not slowed by any single-mechanic counter
  (5.8 turns normal, at most 6.8 with all six at extremes). The variants are counters for VIRUS and DELAY
  builds. WARDEN with the TOLL junk is too hard for the reference decks (34 / 40 to 25 / 40): data, his call.
- Boss variants and junk are more operations for S1b (cleanse, defuse, scheduled walls, dampers, hand-junk
  rules): port them as data-selected plan steps like every other.

## 13. Known prototype defects: do NOT port (designer 2026-11-14: left for the port)

Found by replaying the designer's logged campaign of 2026-11-14 (build `v36-1`, seed 1, session
`s20261114-134600-5r0`; logs in `D:/rc_tmp/pt1114`, replay script `D:/rc_tmp/pt1114/run/rp.js`). The prototype
keeps both; the Godot rules must not reproduce them, and a golden run that shows either is wrong, not a target.

1. **Forecast says 0, the turn costs 9 health.** Tier 3 PILEDRIVER fight (strength row 6), turn 1, one owned
   segment at 6 integrity. The forecast reads "You take 0, lose 0; owned after 1". The real END TURN breaks the
   segment (TURRET VOLLEY 3 plus counterattack 2 from each corp neighbor), throws the runner out (8 health plus
   the segment), and re-seats them: 25 to 16 health, with nothing played. Cause not traced. Two rulings are
   broken: exact forecast, and no forced health loss (the opening hand had no answer; the deepest bot search
   took the loss too). The port must (a) make the forecast the resolver run on a copy, so this cannot differ,
   with a test that starts from one owned segment next to two corp neighbors; (b) put to the designer whether a
   fight may open with a start segment that the first END TURN breaks before any answer can be drawn.
   Note for S4: the existing "forecast equals real" tests passed over this, so they do not cover the
   thrown-out case; the port's test must.
   **(b) answered (section 16; SY4b, prototype v42):** the opening rule. The fight's fixed sequence is shifted by
   the opening guard, the start table (sequence_check `start_bonus`) gives PILEDRIVER rows 5-6 +7, and this case
   now passes (test_takeover_opening, the validator over every sequence). No golden carries a `known_defect` mark
   (the exporter flags one only when the page's forecast and result differ): none to remove.
2. **Shop buy without an operative is refused silently.** At a MAINFRAME shop the button sent
   `buy:DEATHWARRANT`; the rules need `buy:DEATHWARRANT@<operative>` and refused it three times with no message
   on screen. In Godot a refused intent always shows why (spec 4.3: "unusable card is red and says why" applies
   to every button), and a buy for the only eligible operative needs no extra choice.

The lost fight itself is winnable (search bot at a deeper setting: turn 8, 15 of 25 health, by FORTIFY and JAM
against the CRUSH on turns 2 and 3 before expanding), so it is not a tuning defect.

## 14. Stationed cells and site raids are IN the port scope (designer 2026-11-15)

Designer, after playing v38: "Perfect, this is feeling like the right direction. Ship it over to the porting
session." The port now carries the game as it is at **v38** (game-v2 6dde87e5), not v36.

- Rules and fiction: `STATIONING_SPEC.md` (sections 3, 8 and 9 are what was built; sections 4, 5 and 7 are
  the history of the proposal) and `GAME_DESIGN_NARRATIVE.md` (fiction to mechanics; its section 9 lists
  mismatches the designer has not ruled on: do not act on them, list them as open questions).
- In short: every operative is stationed at HQ or a claimed site (one per site, ruled: never two); netruns
  launch at sites adjacent to the station, or remote from HQ for extra Heat; the winner may advance into the
  site taken; the last runner is pinned until the next raid, others restation for Heat or credits; raids at
  Heat 25 / 50 / 75 hit the traced site as a small fight (its operative plus neighbors), losing costs the
  site and never the operative or HQ; the PURGE at 100 recalls the whole crew to HQ. Crew of 4.
- Export: levers `stationing`, `stationCap`, `pinRule`, `restationHeat/Cost/Step`, `remoteHeat`,
  `raidToTrace`, `evacuate`, `reinforce`, `stnSpread`, `stnHqSpread`, `stnSupSpread`, `siteRaid*`,
  `purgeRecall`, `CREW` 4, `crewPlaces` 4; `campaign.json` stationing block; ENGINE_ORDER.md section E; 85
  goldens (site-raid goldens included; 14 boss goldens re-recorded for crew 4). Replay: 0 mismatches.
- Where it lands in the slices: stations, reach, pins, restation, advance and the trace are campaign rules
  (the campaign slice); the site-raid layout builder, roster and outcome are raid rules (the raid slice);
  the map markers, target ring and roster marks are views. All of it data driven like the rest: the legacy
  levers stay (`stationing` 0, `siteRaid` 0) only if they cost nothing; the default path is what must be
  right.
- Still tuning, expect lever changes: `remoteHeat` (about half of bot runs were remote at 4), site-raid wave
  size (a cliff: small changes swing results), support makes site raids easy, PURGE strength by crew size.
- Not verified in the prototype, check in the port: a site raid that interrupts a street (the runner
  currently sits out, which contradicts the fiction that the pinned runner is at the door: ask the
  designer); multi-lane site raids; a real phone; one console error seen once on the raid screen under
  rapid scripted moves.
- Section 13 still applies: the two v36 defects are still in the page and must not be ported.

## 15. Dock at the site is IN the port scope (designer 2026-11-15)

Designer after playing v40: "I like the design, but the data needs tuning. Lets let port know its a go, and
continue to work balancing data in parallel."

- The port carries v40 (`dockRule` 1): the operative is a fixed beacon on their site, each weapon is docked
  on a street-intersection socket near its operative, same damage math. Rules and levers are described in
  RAID_LOOK_MELD_PLAN.md and in the export at a119566e (moves `dock:` / `undock:`; levers `dockRule`,
  `dockRadius`, `dockRadiusHq`, `dockPerSocket`, `dockMin`, `dockMax`, `dockMaxHq`, `dockOverrun`, `dockHit`).
- `dockRule` 0 stays in the data as the v39 behavior; the port may implement the dock path only if that is
  cheaper, and must say so in DECISIONS.
- **Balance is still moving** (prototype session, in parallel): supporters must not guarantee a hold, the
  PURGE got easier, operatives are no longer suppressed by corp ranged fire. Expect lever value changes and
  re-recorded raid goldens in later game-v2 commits, and possibly one new lever for which sockets a
  supporter may use. Each is announced with its sha. Per section 1, none of it should need more than data
  plus, at worst, one handler.
- The raid look this was built toward: art-pass round 22 raid world and round 40 raid gifs.

**Status (SY3, 2026-11-15):** ported on port-b/sy3 from game-v2 8609e64a (page `v40-2`): `core/raid_dock.gd` (beacons,
sockets, `dock:` / `undock:` with refusals in words, the dockOverrun / dockHit rules), RaidActs / RaidRoundResolver read
the socket; both `dockRule` 0 (v39 exactly, proven on the three v39 site raids) and 1. Goldens re-proven bit-exact:
raids 34 / 34 (incl. the docked site raids and `dock-purge-4`), the three campaigns re-recorded and replayed from move 0.
Raids stay PROVISIONAL; later balance shas are re-synced the same way.

**Status (SY4a, 2026-11-16):** v41 (game-v2 427c6ecd, page `v41-2`) synced on port-b/sy4a: the supporter levers
(`dockSupKeep`, `dockSupPct`, `dockSupSide` / `dockSupReach`, `dockSupMax`) ported in `core/raid_dock.gd`, RaidPlan,
RaidActs and RaidRoundResolver (test_raid_dock_sup); the new defaults and WEAK crews are data; goldens re-proven.
`dockSupPct` and `dockHit` PROVISIONAL. v42 (route slots, opening rule) is SY4b.

**Status (SY4b, 2026-11-16):** v42 (game-v2 9a3ae5af, page `v42-2`) synced on port-b/sy4b: route slots (`slotRule`,
`slotShare` 0 / 1 / 2) in `core/raid_dock.gd`, RaidPlacement and RaidRoundResolver (one piece per slot both ways, BUILD
walls skip a weapon's slot; test_raid_slots); `dockMax` / `dockMaxHq` 0 = no cap. The balance bench
(`tools/proto_web/balance/`) is not port scope. Raids stay PROVISIONAL.

**Real city (RC1, designer 2026-11-16):** "Real city lots. Raid graph should be built from the real city lots between
our HQ and corp HQ." / "No staged streets." In the game (city mode) every raid layout is cut from the campaign's seeded
city (`BCityMap.raid_layout`, `RaidCityCut.cut_lots`) and every netrun room is a real building on the site's real street;
the prototype has no 3D city, so its goldens keep proving the rules on its own layouts (golden mode). Design note:
`REAL_CITY.md`; Solace only ("Always solace.", `b_city_config.tres` `corp`).

## 16. Designer rulings 2026-11-15 (evening) that touch the port

Full list: GAME_DESIGN_NARRATIVE.md section 10. For the port:
- `pinRule` 3 is the rule; variants 0 / 1 / 2 need not be ported.
- Raid weapons persist per operative. Most raid buying moves to before the raid at stations, with a small
  mid-raid resupply. Both are prototype work first (not in the export yet); announced with their sha.
- Section 13 item 1 (b) is answered: every enemy has a set sequence; a sequence must not open with a killing
  blow (opening damage under a threshold, as data); the opening segment survives turn 1 with nothing played.
  Altered sequences are a later difficulty layer. The validator should check each sequence against the
  threshold.
- Recruit offers after held and overrun raids both stay. A site lost to a retake stays as it is.
- Boss variants stay off (`bossVar` data may be carried, never rolled). `maskTypes` default 1 from G3.
- Solace only: other corps' content and narrative are hibernated.
- Names: "dead-man switch"; terminal (remove / upgrade) and fence (cards / implants); site slot names wait.
- Netrun tuning gaps (section 10 item 4) wait until the port has landed.

## 17. Rulings 2026-11-16 touching the port

- `remoteReach` 1 is the default (a cell at HQ runs only the sites next to HQ).
- Fights: every enemy has a fixed setup and a fixed plan in three parts: opening sequence, repeating loop,
  enrage sequence from a turn threshold. No seeded spins on the corp side; the only randomness is which
  enemy is faced. The v42 opening guard (`openGuard`, `openTries`, `openHpCap`) is to be retired once the
  data carries this (prototype v45, announced with its sha). Until then the export is as v44.
  **Port status (SY5, game-v2 2bdedd70 = v45-1):** carried. `fight_plans.json` -> `content/b/fight_plan` (337
  `BFightPlanData`), fight lever `planRule` 1 (0 = the v44 seeded fight, kept with the opening guard and its start
  table), `openLen` 3, `enrageTurn` 0; ENGINE_ORDER section H (the prototype's G). Save format 5.
- The site-raid street is not lengthened and gets no extra slots.

## 18. Corp HQ boss: core rules (designer 2026-11-30)
Binding for every corp HQ boss design (Solace first). Designer's words in `docs/DECISIONS.md` "2026-11-30 Designer
answers: Solace HQ boss vision".
1. **Tier 3 sites weaken the boss (CORE RULE).** "This is the entire idea from the get go." Each tier 3 site the player
   holds switches off one boss ability; the map shows which ability each site switches off. A site lost to a raid
   switches its ability back on. The corp still never scales off the player's build.
2. **One wheel, three phases.** The wheel transforms in place between phases; each phase tests a different thing
   (the engine, endurance, a puzzle) and may carry its own rule or mechanic. The wheel stays the center.
3. **One operative fights; each benched operative gives a one-time assist** the player triggers. Ruled 2026-11-30
   (P2): assists exist in EVERY fight, not only the boss. They work like potions: one use, and a used assist is
   bought back at a shop. This is a new power-grower type; its data shape belongs to the tag template.
4. **Losing the boss fight starts an immediate, extra-tough Heat 100 raid.** Survive it and the player gets another
   attempt at the boss; fail it and the campaign is lost. (The operative who lost the fight is lost, as in any netrun.)
   Ruled 2026-11-30 (P3): the retry raid is the Heat 100 raid with one more wave AND more units in each wave.
5. Solace fantasy: no single choice yet (sterile / smothering care / growth); pitches show a mix.
6. **A set of bosses, one per campaign (P1).** The goal is 3 or more finished HQ bosses per corp; one is picked at
   random (seeded) at campaign start. Ruled 2026-11-30 (round 2): the Solace set is AUTOCLAVE, THE BLOOM, TRIAGE,
   INFORMED CONSENT and HELIX; THE CAREGIVER is dropped. Designs of record: `HQ_BOSSES.md` in this folder.
The HQ boss in the prototype and the port stays the stub until AUTOCLAVE is prototyped (after the tag template). Pitch rounds:
`docs/handoff/vs1/sheets/hq_boss_pitches.html` (round 1), `hq_boss_pitches_r2.html` (round 2). Designer's words:
`docs/DECISIONS.md` "2026-11-30 Designer: HQ boss pitches round 1 feedback (P1-P3)".
