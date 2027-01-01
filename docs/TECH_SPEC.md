# REBEL_CELL — Technical Specification

Godot **4.7** (pinned since M1, was 4.3; schemas verified on 4.3 and 4.7.2). GDScript only. PC, mouse + keyboard.

## 1. Principles
1. **Deterministic core.** All game rules live in pure-logic `RefCounted` classes with no
   Node, scene-tree or rendering dependencies. Same seed + same inputs = same result.
2. **Signal Up, Call Down.** Child nodes emit signals upward; parents call methods
   downward. Visual nodes never change game state; they animate what the core reports.
3. **Data vs state.** Content is `Resource` data (`scripts/data/`, authored as `.tres` in
   `content/`). Runtime values live in state objects. **Never modify a loaded Resource at
   runtime** — Godot shares loaded Resources, so an edit changes every user.
4. **No magic numbers.** Tuning values come from `CampaignConfigData`
   (`content/config/campaign_config.tres`) or content `.tres`, never literals in code.
5. **Every rule has a test.**
6. **Campaign B is data driven (PORT_SPEC 1).** Cards, implants, uniques, statuses, wheels, plans, strength rows, street rules,
   prices and levers are read-only Resources GENERATED from the prototype export (`tools/proto_web/export/data/*.json`) by
   `tools/import_b/import_b.gd`; generated files are never edited by hand. Rule code holds no number, card id or wheel id
   and never branches on a content id; a tuning change is a data change plus a re-import, zero code changes. A new ability
   (operation, status, plan step) is one handler, its data fields, its schema check and its test.

## 2. Project Layout
```
project.godot
CLAUDE.md, README.md
docs/                   GDD (v3), PORT_SPEC (design/campaign_b), TECH_SPEC, MILESTONES, STYLE_GUIDE, DECISIONS
scripts/
  data/                 Resource schemas (the b_* schemas are the Campaign B content kinds)
  core/                 Pure logic. Fight: takeover_* (rules, resolver, session, plan, forecast, setup, effects/).
                        Street: street_generator, street_session, reward_rules, price_rules. Raid: raid_* (layout,
                        validator, round resolver, acts, dock, plan, setup, site builder, session). Campaign:
                        b_campaign_session / _raid / _save / _armory / _merge, b_city_map, b_street_run, heat_rules.
                        Shared: proto_rng, proto_streams, proto_num, id_sort. city/ (real-city geometry).
  state/                Runtime state: takeover_*, street_*, b_raid_state, b_campaign_state, b_operative_state
  autoload/             signal_bus, content_registry, rng_service, save_service, run_manager, settings,
                        audio_director, fx, dialogue
  ui/                   Scene scripts (views only); kit/ widgets, fx/ effects
  city3d/, netrun_art/  The 3D city and the street view (art-owned look)
scenes/                 b/ (menu, HQ / city, game, end), the city and netrun views
content/b/              Generated Campaign B content (never hand-edited); content/config/b_*_config.tres generated levers
shaders/                glow, scanline, zine_paper, distortion
tests/                  GUT tests mirroring scripts/ (unit/, integration/), fixtures/ (golden runs, page probes)
tools/                  import_b/ (importer + check), proto_web/export/ (the export), schema_smoke_test.gd,
                        validate_content.gd, dev/ (check, wait_for, logsum), batch/, run_tests.py, precommit.sh
addons/gut/             GUT 9.x
```

## 3. Autoloads
| Autoload | Role |
|---|---|
| `SignalBus` | Global event bridge only (no state) |
| `ContentRegistry` | Scans `content/`, maps `id → Resource`, validates on load in debug builds |
| `RngService` | Named, seeded RNG streams (4.) |
| `SaveService` | Versioned JSON save/load (8.) |
| `RunManager` | Owns `ProfileState`, `CampaignState`, active `RunState`; scene transitions |
| `Settings` | Accessibility, display, audio, controls and language settings; input binds |
| `AudioDirector` | Music contexts and DJ sets per corporation |
| `Fx` | Screen effects (respecting reduce-effects and the flash limiter) |
| `Dialogue` | Speaker names and corporation / class lines |

### The start
The main scene is `scenes/b/start.tscn` (`GameStart`). It reads `b_game.tscn`, that is the whole game, and gives over to it. With `city_first` in
`title_city_look.tres` (off until it is measured on a real card) or `-- --on-a-thread` it shows the living city from the title's stand first and reads on a thread;
`-- --at-once` is the opposite. The game's content (`ContentRegistry`) is read on a thread after that, or when somebody asks.
- **A class named in code is read together with everything it names.** So what the autoloads, `World`, `TitleCity` and `GameStart` name is read before the first
  picture. They ask for the rest by name: `ScriptKind.is_a(node, &"HudBar")` instead of `is`, `load(PATH)` instead of `Class.new()`, `ExitJobs.add` for what has to
  end before the program does, constants both sides need in a small file of their own (`RaidBoardShaders`, `CityLuck`, `OpenModals`, `BSlotFiles`).
- `World.street`, `.raid` and `.hall` are therefore typed `Node3D`; give a local variable its type by hand (`var plan: WorldStreetPlan = world.street.plan`).
- `tests/unit/test_start_is_small.gd` counts those lines and says by which way a heavy class came in.
- `python tools/start_minute.py` measures both ways by turns on this computer (`StartTimes`).

## 4. Randomness
- One campaign seed. Core code receives the RNG it needs as a parameter; it never calls global `randi()` / `randf()`.
  Stream state is saved with the campaign (the Campaign B streams below).
- **Campaign B (ProtoRng).** The Campaign B core uses `ProtoRng` (`scripts/core/proto_rng.gd`): the prototype's mulberry32
  variant bit for bit (explicit 32-bit masks; shuffle = Fisher-Yates from the end; `pick` = one draw), so golden runs replay
  exactly. `RngService.proto_*` (backed by `ProtoStreams`) hands out the streams, named as in `rng.json` (snake_case):
  `campaign`, `operatives`, `street`, `fight`, `fight_spin`, `fight_escalation_order`, `unique_roll`, `raid_source`,
  `raid_round_state`, `raid_layout`, `raid_doctrine_pick`. `campaign` and `operatives` live for the campaign and are saved
  (int32 states); the others are made on demand from their seed expression (`ProtoRng.*_seed`) and saved by the fight / raid
  state that owns them. The fight state is `(fightSeed*2654435761)|0` as a DOUBLE product then ToInt32 (not 64-bit integer
  math); the doctrine stream's state is the XOR itself. A forecast runs on `copy()` of a stream and never advances the real
  one. JS number semantics (Math.round halves up, floor, `|0`, `%`, imul, total-order sort) are in `ProtoNum`.
- Undo in a fight takes back cards of the current turn only and restores that fight's own streams; it never touches the
  campaign streams, so an undo cannot change a street or a reward.

## 5. Cores (Campaign B)

Sections 5.7 to 5.12 describe the shipped cores. The v2 wheel, state machine, effect interpreter and node layer (old 5.1 to
5.6) are archived in `docs/design/v2/TECH_SPEC_v2_sections_archived.md`. The numbering of 5.7 onward is kept so older
references still resolve.

### 5.7 Takeover core (Campaign B, port slice S3; replaces 5.1-5.6 at the swap)
- **State** (`scripts/state/`): `TakeoverState` (the page's fight `s`: wheel, piles, runner, statuses, marks /
  charges / walls / seals, per-turn counters; `copy()` is the forecast copy), `TakeoverSegmentState`,
  `TakeoverDeckState` + `TakeoverCardState` (draw pops the END), `TakeoverFightConfig` (the page's `cfg`, copied
  from content and levers at fight start), `TakeoverFightRequest` (what the street hands over: node type, tier
  row, wheel, implants, class, deck, seed, run health).
- **Setup** (`takeover_setup.gd`): `fight_config` (tier row and node type only, never the build) and `new_fight`
  (one shuffle of the 11 corp types on the fight stream, intent spins on per-turn streams, escalation order on its
  own stream, implant starts from their `start_mod` / `start_status` / `trigger fight.start` ops, opening draw).
- **Handlers** (`scripts/core/takeover_effects/`): `TakeoverEffects` registers one `TakeoverOpHandler` subclass
  per operation id (`takeover_op_<id>.gd`) and owns the vocabulary's selectors, conditions and counts;
  `TakeoverAmt` evaluates amounts. Rule code never branches on a content id (`test_import_b` greps
  `takeover_*.gd`).
- **Parity**: `TakeoverDigest` is the golden fight digest; `first_diff` names the first differing field.

### 5.8 Takeover END TURN, forecast and trace (Campaign B, port slice S4)
- **Resolver** (`takeover_resolver.gd`): `end_turn` = `resolve` in ENGINE_ORDER A3 order (seals drop, preResolve, the
  `own0` health baseline, escalation counts, unspent energy / junk in hand / mark ticks, virus and CORRODE ticks, charges,
  walls down, spin + pointers + armed protocols, the back spin, brood, the plan step, boss CORE / LOCK ON / FAILOVER,
  counterattack, boss phase + escalation step, clean-up + statusEnd, healthTick A5, win / lose), then the hand discard,
  next turn's energy and the redraw. Content acts only through its ops and hook rows (protocol `proto`, plan step and
  boss variant ops, `end.*` / `pointer.*` / `proto.run` / `turn.energy` rows); the engine owns the order. A corp
  segment's protocol is `TakeoverResolver.proto` (TakeoverHit.fire calls it). `register()` hands card play the armed
  types (`armed_types`: resolve on a copy, disarms cleared).
- **Plan** (`takeover_plan.gd`): the step of a turn as data (`step_at`: step ops, the signature step every 3rd turn,
  the boss variants' ops on their turns) and the board picks (`wall_pick`, `seal_pick`, `crush_pick`, `wave_pick`,
  `wave_path`), ties by index.
- **Forecast** (`takeover_forecast.gd`): `TakeoverForecast.of(s)` runs `end_turn` on `s.copy()` (state and fight
  stream), never a second implementation, so preview == result by construction (thrown-out turns included, PORT_SPEC
  13.1). It returns the trace (`TakeoverEvent.trace`: per change `n` = "A3 step.order", `src` kind, acting segment,
  label, target segment (-1 = the runner's health), kind damage / heal / virus / flip / health, amount) and the HUD
  totals (owned / health before and after, taken, lost, thrown, outcome). `replay_trace` applies a trace to the state
  before END TURN and gives the forecast's board. The fight screen reads only this.
- **Tests**: `test_takeover_golden_fights` (every golden fight to its end: every digest, every END forecast line not
  flagged `known_defect`), `test_takeover_end_turn` (END TURN statuses, plan ops, 300 seeded random turns forecast ==
  real + trace replay, the 13.1 thrown-out case, no turn limit, health-loss sources with their answers, index ties).
  `test_takeover_vocabulary`: the play-phase selectors, conditions, counts, the hit's `nb_sel` / `live_if` and the
  named ops ported in S4 part 2. A designer-played golden fight records the moves the page refused too; the harness
  accepts a refusal only when the page's digest did not move.

### 5.9 Street (Campaign B, port slice S5)
- **State**: `state/street_state.gd` (the generated street: layers of `StreetNodeState`, places; the district: tier,
  seed, visit number, boss / reclaim, banked fights; the run: runner, position, path, run health, unbanked credits and
  fights, the deck of the last bank, racks), `state/street_offer_state.gd` (reward / lost / shop / event offers),
  `state/b_campaign_state.gd` + `b_operative_state.gd` (the campaign fields the street touches; S7 grows them).
- **Generator** (`core/street_generator.gd`): page `streetGen` bit for bit on the "street" stream (draw order of
  ENGINE_ORDER D1 / `street_gen.json`); the run seed is `StreetGenerator.run_seed`.
- **Session** (`core/street_session.gd`): `move(id)` for the street screens (netrun, fight, reward, safe, event);
  every move returns `{ok}` or `{ok: false, why, ...}`. The fight request comes from the node tier / type / wheel and
  the run health only. `finish_fight` (records, over-cap credits, elite Heat, the reward with `RewardRules`), the
  rack bank and heal, `street_death` (safety net once, else the operative is lost for good), the MAINFRAME
  (`PriceRules`), the TERMINAL. The claim, clear Heat and the city after the street are S7's; a raid queued by Heat
  sets screen `brief` (S6).
- **Rolls and prices** (`core/reward_rules.gd`, `core/price_rules.gd`): rollOffer / rollImps / rollPowers / the
  unique roll on the campaign or unique stream, pools in the page's key order (`BTakeoverRulesData.card_order`,
  `implant_order`); rising prices per operative use, flat card prices per rarity, implants by value.
- **Tests**: `test_street_generator` (the generator golden `tests/fixtures/b_street/street_gen.json`, 264 streets, and
  every campaign street), `test_street_golden` (every street of the three campaign goldens from its snapshot, the street
  digest after every street move, the fight digest at each fight's first and last state), `test_street_rules`. The
  fixtures are written from the page by `tools/proto_web/export/street_fixture.js` (read-only: no hook).

### 5.10 Raid core (Campaign B, port slice S6; raids PROVISIONAL)
- **State**: `state/b_raid_state.gd` holds the page's raid record `d` (ops, weapons, devices, waves, front per path,
  HQ integrity, history), `lv` (a typed copy of `BRaidConfigData` with the raid's own lever overrides) and the derived
  `grid` (`core/raid_grid.gd`: cells, paths, crossings, chokes, operative and turret spots, sites).
- **Layouts** (`core/raid_layout.gd`, `raid_layout_validator.gd`): a library layout (`content/b/layouts`), a page dict or
  a generated one; the validator returns `{rule, text}` errors (grid size, path shape, entries, sites, no-build...);
  `raid_city_cut.gd` cuts a layout from `content/city/city_A2.json` roads.
- **Round** (`core/raid_round_resolver.gd`): `resolve(state, content)` plays the 8 ticks in ENGINE_ORDER B order
  (ranged, acts, moves, walls, frames, round end: fronts, pay, XP, level-ups, device overrun, contested slots,
  next round); `forecast` runs it on a clone (preview == result). Acts are summed from data ops (`core/raid_acts.gd`),
  never from content ids; ties break by id. Placement (`raid_placement.gd`) says why a cell is refused.
- **Rolls**: `raid_rolls.gd` on the raid state's own `rng` stream (shop, offers, auction); shop prices with the
  discount rule.
- **Setup** (S6b): `core/raid_setup.gd` `new_state(seed, opt, content)` = the page's newState: levers, assets, the
  layout spec and grid, turrets, doctrine-rewritten waves (`r_wave` ops), flankers, the stateless lane plan, SPAWNER
  strikes (strike rank), the roster's starter / kept weapons, signature devices, FIREWALL barricades, then the shops
  (the only draws). `core/raid_layout_gen.gd` = genLayout / genPaths (seeded per attempt, bit-exact; a spec without a
  library layout builds through it). `core/raid_site_builder.gd` = the raid side of a site raid from a plain campaign
  snapshot (target, route + layout, roster, levers, wave cut, unit health by Heat, auto-place, evacuated end, outcome
  facts, flat HQ damage). Campaign triggering and the aftermath stay S7's.
- **Dock** (SY3, prototype v40, lever `dockRule`; 0 = v39 exactly): `core/raid_dock.gd` (RaidDock). In a site raid or
  the PURGE (the campaign copies its dock levers onto the raid's own: BCampaignRaid.dock_lv) every operative is a fixed
  beacon (`beacons`: its site cell, a supporter's cell on its side, HQ) and each weapon in hand is docked on a socket
  (`w.sock`): the street intersections within dockRadius / dockRadiusHq of the beacon, filled to dockMin with the
  nearest street cells, at most dockMax / dockMaxHq. RaidActs: only docked weapons fire, from their socket (reach,
  the device reach auras, near-crossing conditions, the wall cell); the operative's own conditions stay on the beacon.
  RaidRoundResolver: works reached from the beacon or any own socket (tinker, wall-hp / mend auras); ranged corp
  units do not target a beacon unless `dockHit`; `dockOverrun` 1 moves weapons off ground the corp took instead of
  relocating operatives. Moves `dock:W@CELL` / `undock:W` in RaidPlan with `why_dock` short codes and words.
- **Tests**: test_raid_dock (SY3), test_raid_layout_validator, test_raid_golden (fixtures by `tools/proto_web/export/raid_fixture.js`, read-only;
  also replayed from the built setup), test_raid_ops, test_raid_setup, test_raid_site_builder, test_raid_crafted
  (`raid_crafted.js`).

### 5.11 Campaign (Campaign B, port slice S7; raids PROVISIONAL)
- `core/b_campaign_session.gd` (BCampaignSession) runs a campaign from its seed: the city (genCity2), the crew rolls, the
  class pick, recruits, launches with reach / remote Heat, pins and restation, the advance, the street (StreetSession) with
  the clear Heat and the claim, Heat marks and the raid queue (raidWaitStreet), the HQ workshop, the map shop. State in
  `state/b_campaign_state.gd` / `b_operative_state.gd` with the page's own keys (sites, the raid context `rctx`).
- `core/b_campaign_raid.gd` (BCampaignRaid) is the raid side: a fired mark opens the briefing (page beginRaid: a site
  raid's route from RaidSiteBuilder, else the road from the raid source (the PURGE recall only with `routeRule` 0; at the default Heat 100 is a routed raid); the defense slots and the
  road's emplacements), the brief moves (`slot:`, `evac:`, `deploy[:n]`), the hand-over (raidCfg: tier, doctrine and
  the crew's build counter, assets, kit, levers incl. workshop device stars, roster with stations; RaidSetup.new_state,
  then RaidSiteBuilder), the rounds, the aftermath (grade, Heat vent, flat HQ damage capped by `hq_cap`, credits, the
  crew's carry-over incl. the keep-extra talent, take-back / retake, relics on the operatives stream, stations after the
  raid) and afterDone (HQ integrity 0 = lost). `core/raid_plan.gd` (RaidPlan) holds the raid planning moves with their
  refusals in words; the raid's undo stack is cleared by every round (a checkpoint).
- Kinds, relics, tiers, doctrine pools, build order and device stars are data (campaign.json `raid_side`,
  BCampaignRulesData); no content id in rule code. Every move returns {ok} or {ok: false, why, ...}.
- Parity: `test_campaign_golden` replays the 3 full-campaign goldens from move 0 to the end (432 checkpoints) and proves
  the port's state equals the page's before every bot injection (`tests/fixtures/b_campaign/campaign_raids.json`).

### 5.12 City mode (Campaign B on the real city, slice RC1; design note `design/campaign_b/REAL_CITY.md`)
- Two modes, one rule code. **Golden mode** (every parity test, golden, fixture, page bot): the prototype's corp pick
  and raid layouts (`RaidLayoutGen`, the library). **City mode** (the game; `content/config/b_city_config.tres`,
  `BCityConfigData`): the corp is Solace (`corp`), the city is the campaign's own seed (`CampaignRules.city_seed_for`),
  raid layouts and netrun rooms come from that city. The rules read a city layout like any other page-form layout
  (`gspec.layout`); given a layout and a web they are bit-exact with the prototype.
- `core/b_city_map.gd` (BCityMap) is pure on plain city data: `city3d/b_city_source.gd` (BCitySource) reads the 3D city's
  own lots (`CityA2Builder.lots_for`: street lots, building cells, HQ rects) so the rules core never loads city code. The
  map lays the campaign stations on real buildings (our HQ = the `rebel_cell` HQ, the Corp HQ = the `solace` HQ, sites on
  the nearest free building to their aim point), walks the real streets between them, cuts raid layouts
  (`RaidCityCut.cut_lots`: cells linked only where a real street crosses, validator-checked, fallbacks still real city)
  and puts every netrun room on its own real building along the site's real street (`room_lot`, `street_polyline`).
  Derived data, never saved (the city seed is). Test: `test_b_city_map`.

## 6. Street generation
Section 5.9 (`core/street_generator.gd`, `street_session.gd`) is the street generator and its flow: layers of nodes, node
kinds, rewards, shops and prices, all from the generated street config. The v2 netrun map generator is archived.

## 7. Raid resolver
Section 5.10 (`core/raid_round_resolver.gd`, `raid_session.gd`, `raid_layout*.gd`) is the raid core: the 8-tick round, the
layout validator, docking and the forecast (the same round on a copy). The v2 step resolver and the Infected Tide are
archived. Ties break by content id, then node id, never by dictionary order.

## 8. Saving
- JSON via `FileAccess`, one file per profile plus one per campaign, with a top-level `"version"`. A campaign save of an
  older format is refused, not migrated (below).
- State references content **by id** (`ContentRegistry` resolves ids on load). Never
  serialize Resource paths or objects.
- Autosave: after campaign moves, on "Save & quit", on the Quit button, and when the window is closed
  (`NOTIFICATION_WM_CLOSE_REQUEST`), so a fight or a raid resumes where it was left (the campaign save replays inputs, below).
- Campaign B (port slice S7, `core/b_campaign_save.gd`): a save is `{kind: "rebel_cell.campaign_b", version, seed,
  inputs, moves, digest, log}`: the seed and every input since the new campaign (move ids; a golden's bot injections as
  `{inject, data}`), the campaign digest at the save point and the session log. Load replays the inputs on a new
  campaign (the deterministic core: same seed + inputs = same state, every RNG stream included) and refuses, with the
  reason in words, a save of another kind, an older or a newer format (`version`, now 6; old saves are never migrated)
  or one that no longer replays to its digest (content or rules changed). The checkpoint is the new campaign and the
  actions since it are every input, so a save at any move (mid-street, inside a fight or a raid) continues exactly; the
  cost is the replay time at load (seconds for a whole campaign). Seeded restart replays to the start of the current
  fight or raid.

## 9. Testing
- **GUT 9.x** (Godot 4 compatible). Tests in `tests/unit` and `tests/integration`.
- Run headless: `godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit`
- In parallel shards: `python tools/run_tests.py` (`-j N`, `--tier fast` for the
  iteration tier). Tiers, the manifest, the test-run switches (the city's geometry memo
  and skipped triangles, per-run save folders) and the profile: `docs/TEST_SUITE.md`.
- Schema check: `godot --headless --path . -s tools/schema_smoke_test.gd`
- Content check (M0): `godot --headless --path . -s tools/validate_content.gd` runs every
  Resource's `validate()`.
- Campaign B importer check (port S1): `godot --headless --path . -s tools/import_b/import_b.gd` regenerates
  `content/b` and the three lever configs; `... -s tools/import_b/check_import.gd` re-reads them and compares counts and a
  content hash per kind with the export (and runs every `validate()`). Both run in `tools/precommit.sh` when the export, a
  Campaign B schema or the importer is touched; `tests/unit/test_import_b.gd` (tier `importer`) proves idempotence and that a
  tuning change touches data only.
- Required test types: each rule of the GDD (a Takeover fight turn, a street, a raid round, a campaign move); **preview ==
  actual** (the forecast is the real END TURN or raid round run on a copy); **seeded replay determinism** (same seed and
  inputs, same state hash, every RNG stream included); **golden parity** (below); save round trip and refusal of old or
  foreign saves; the layout validator; content validation.
- **Golden parity (PORT_SPEC section 6; these scripts sit in the `fast` tier).** `tools/proto_web/export/` records the prototype's runs: 63 fights,
  41 raids and 3 full bot-played campaigns, each with a state digest after every move. The port replays every recorded move
  and compares the digest at each step (`test_takeover_golden_fights`, `test_street_golden`, `test_raid_golden`, `test_campaign_golden`, the
  armory and merge page probes under `tests/fixtures/b_*`). `node tools/proto_web/export/replay_golden.js` proves the prototype
  itself still replays its own goldens. A parity fix that changes the prototype is a DECISIONS entry.
- **Flow tier.** One flow test per screen (view glue is not unit tested). **Importer tier.** `test_import_b` (idempotent
  import, tuning changes touch data only, no code change).

## 10. Performance & Platform
Target 60 fps at 1920×1080, 16:9 layout scaled from a 1280×720 design canvas. Resolution
logic must run well under 1 ms per turn. Keep shaders optional so the reduce-effects
setting can disable them.
