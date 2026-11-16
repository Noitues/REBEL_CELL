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
docs/                   GDD, TECH_SPEC, MILESTONES, STYLE_GUIDE, DECISIONS
scripts/
  data/                 Resource schemas (41 classes + RC enums)
  core/                 Pure logic: wheel_math, combat_resolver, combat_session (preview
                        and rewind), effect_interpreter + handlers/, map_generator,
                        netrun_session, campaign_rules, heat_rules, raid_resolver,
                        rebel_cell_builder, campaign_code, achievements, campaign_simulator
  state/                Runtime state: combat_state, wheel_state, combatant_state,
                        operative_state, run_state, campaign_state, grid_state, profile_state
  autoload/             signal_bus, content_registry, rng_service, save_service,
                        run_manager, settings, audio_director, fx, dialogue
  ui/                   Scene scripts (views only); kit/ widgets, fx/ effects
scenes/                 menu/, hq/ (HQ, Grid, raids), netrun_map/, combat/
content/                .tres by type: classes/, cards/, slices/, firmware/, daemons/,
                        enemies/, corporations/, nodes/, assets/, threats/, config/
shaders/                glow, scanline, zine_paper, distortion
audio/                  placeholders
tests/                  GUT tests mirroring scripts/ (unit/, integration/)
tools/                  schema_smoke_test.gd (+ its checks, schema_smoke_checks.gd), validate_content.gd
addons/gut/             GUT 9.x (installed in M0)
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

## 4. Randomness
- One campaign seed. `RngService` derives **independent streams**: `map`, `combat`,
  `rewards`, `events`, `raids`, each a `RandomNumberGenerator` seeded from
  `hash([campaign_seed, stream_name])`.
- Stream state (`rng.state`) is saved. Core code receives the RNG it needs as a parameter;
  it never calls global `randi()`/`randf()`.
- **Campaign B (ProtoRng).** The Campaign B core uses `ProtoRng` (`scripts/core/proto_rng.gd`): the prototype's mulberry32
  variant bit for bit (explicit 32-bit masks; shuffle = Fisher-Yates from the end; `pick` = one draw), so golden runs replay
  exactly. `RngService.proto_*` (backed by `ProtoStreams`) hands out the streams, named as in `rng.json` (snake_case):
  `campaign`, `operatives`, `street`, `fight`, `fight_spin`, `fight_escalation_order`, `unique_roll`, `raid_source`,
  `raid_round_state`, `raid_layout`, `raid_doctrine_pick`. `campaign` and `operatives` live for the campaign and are saved
  (int32 states); the others are made on demand from their seed expression (`ProtoRng.*_seed`) and saved by the fight / raid
  state that owns them. The fight state is `(fightSeed*2654435761)|0` as a DOUBLE product then ToInt32 (not 64-bit integer
  math); the doctrine stream's state is the XOR itself. A forecast runs on `copy()` of a stream and never advances the real
  one. JS number semantics (Math.round halves up, floor, `|0`, `%`, imul, total-order sort) are in `ProtoNum`.
  The v2 streams above remain until S10.
- Rewinding combat restores the `combat` stream state; it never touches other streams, so
  rewinds cannot change maps or rewards.

## 5. Combat Core

### 5.1 Wheel math (`wheel_math.gd`, static functions)
```
TICKS = 30
tick_at(rotation, pointer_tick) = posmod(rotation + pointer_tick, 30)
mirror_tick(t, p)             : posmod(2p + 15 − t, 30)   # Flip rearranges slots (i → −i mod n) and sets rotation = −rotation − 15
slice_at(tick, slice_count)   : c = round(tick / (30/slice_count)); return posmod(c, slice_count)
offset_at(tick, slice_count)  : tick − (30/slice_count) × round(tick / (30/slice_count))
tier(offset)                  : 0 → PERFECT, ±1 → GOOD, ±2 → PARTIAL   (6-slice wheels)
ring_segment(tick)            : floor(posmod(tick + 5, 30) / 10)        (3 × 10-tick ring)
```
Satellite wheels (2–3 slices) use the same functions with `slice_count`; their tier is
not used (they resolve at full output) unless a card says otherwise.

### 5.2 State
`CombatState` (duplicable, pure data): turn number, phase, player `CombatantState`,
enemy `CombatantState[]`, draw/hand/discard/exhaust piles (card ids), RAM, free-nudge
flag, per-combat counters (consecutive Perfects, once-per-combat uses).
`CombatantState`: HP, block, shield, statuses per slice, `WheelState`, satellites, hub
breached flag, resistance remaining.
`WheelState`: rotation (int, unbounded; visuals use it for spin direction), inner rotation,
pointer ticks, frozen flag (a Flip rearranges the slot arrays; there is no flipped flag).
All state classes implement `duplicate_state()` (deep copy) and `to_dict()/from_dict()`.

### 5.3 Turn state machine
`START_TURN → PLAYER_PHASE → RESOLVE → (END_COMBAT | START_TURN)`
- `START_TURN`: respin each non-frozen wheel via `combat` RNG → **checkpoint** → draw →
  RAM +regen (cap) → refresh free nudge → expire block → restore passive resistance.
- `PLAYER_PHASE`: accepts `Action` objects (PlayCard, Nudge, Target, EndTurn, Rewind).
- `RESOLVE`: three passes (defensive, offensive, status/effects) over all pointers of all
  wheels, both sides simultaneously, per GDD 2.2.

### 5.4 Actions, preview and rewind
- Every player input is an `Action` (plain data). `CombatResolver.apply(state, action,
  rng) -> Result{state, events}` is **pure**: it returns a new state and a list of events.
- **Preview** = `apply()` on `state.duplicate_state()` (including a full simulated
  `RESOLVE` for the End Turn preview). Preview must equal the real result — enforced by
  tests.
- **Rewind**: the engine keeps `checkpoint_state` plus `actions_since_checkpoint[]`.
  Undo = restore checkpoint, replay all actions except the last. Any action that consumes
  `combat` RNG creates a new checkpoint after resolving. The checkpoint and action list
  are saved.

### 5.5 Effect interpreter
- Content describes behaviour as `TriggeredEffectData → EffectData[]`.
- The interpreter keeps a registry of listeners (slice extras, Firmware, ring segment,
  Hub, Daemons, statuses) keyed by `RC.Trigger`. When the resolver raises a trigger it
  passes a context `{source, owner, pointer, tier, slice_index, target}`; listeners whose
  `min_tier`, `consecutive_required` and `limit_per_combat` conditions pass run their
  effects in a deterministic order: **slice → Firmware → ring segment → Hub → Daemons →
  statuses**, then by content id.
- `EffectType.CUSTOM` and `DaemonData.custom_handler` point to scripts implementing
  `func handle(context: Dictionary, state: CombatState, rng: RandomNumberGenerator) -> Array`
  (returns events). Custom handlers must be pure like the resolver.

### 5.6 Node layer
`CombatScene` (Node) owns a `CombatEngine` (Node) which holds the current `CombatState`,
calls the core, and emits `state_changed(state, events)`. Views (wheel, hand, HUD, log)
subscribe and animate events with Tweens. Views emit intent signals up
(`card_hovered`, `card_played`, `nudge_requested`, `target_selected`, `end_turn_pressed`,
`rewind_pressed`).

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
  raid's route from RaidSiteBuilder, else the road from the raid source, or the PURGE recall; the defense slots and the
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

## 6. Netrun Map Generation (`map_generator.gd`)
Input: tier, Site data, config, `map` RNG. Output: `MapGraph` (layers of nodes + edges).
1. Layer count = `config.map_layers` (7). Each layer gets `randi_range(min, max)` nodes;
   layer 7 has exactly one node (final Server Rack).
2. Assign types: layer 1 all Routers; one Server Rack in layer 4; at least one Mainframe in
   layers 3–5; about one Elite per layer in 3–6; Terminals ≈ 25% of the rest; remainder
   Routers.
3. Edges: each node connects to 1–2 nodes in the next layer; no crossing edges; every
   node reachable from layer 1 and able to reach layer 7.
4. Validate (reachability, guarantees); regenerate with the next RNG value on failure.
Tests: 1,000 seeds produce valid maps; same seed = identical map.

## 7. Raid Resolver (`raid_resolver.gd`)
Pure function: `resolve(grid_state, placements, threats, config) -> RaidResult` with a
per-step event log for the playout. Setup-phase projection calls the same function.
```
for step in 1..config.raid_step_cap:
    move threats (edges_per_step, by routing rule; decoys add pull to routing score)
    apply ICE Lock holds
    assets + built-in defenses fire (range in hops, targeting priority, shots_per_step)
    threats damage the node they occupy
        node integrity ≤ 0 → DISABLED; excess × cascade_ratio → adjacent claimed nodes
        threat at home → home integrity −= damage; if ≤ 0 → CAMPAIGN_LOST
    stop if no threats remain
threats still on nodes at the end → SEIZED
```
Ties are broken by content id, then node id — never by dictionary order.

## 8. Saving
- JSON via `FileAccess`, one file per profile plus one per campaign, with a top-level
  `"version"` and a migrations table.
- State references content **by id** (`ContentRegistry` resolves ids on load). Never
  serialize Resource paths or objects.
- Autosave: entering each map node, after each combat, returning to HQ, and after raids;
  also on "Save & quit", on the Quit button, and when the window is closed
  (`NOTIFICATION_WM_CLOSE_REQUEST`), so a fight resumes on the turn it was left.
  Combat saves include `checkpoint_state`, `actions_since_checkpoint` and RNG stream
  states.
- Campaign B (port slice S7, `core/b_campaign_save.gd`): a save is `{kind: "rebel_cell.campaign_b", version, seed,
  inputs, moves, digest, log}`: the seed and every input since the new campaign (move ids; a golden's bot injections as
  `{inject, data}`), the campaign digest at the save point and the session log. Load replays the inputs on a new
  campaign (the deterministic core: same seed + inputs = same state, every RNG stream included) and refuses, with the
  reason in words, a save of another kind, an older or a newer format (`version`, now 1; old saves are never migrated)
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
- Required test types: wheel math tables; each GDD rule (resistance, flip blocking,
  resolution order, pointer rule, satellites, statuses); **preview == actual**; **rewind
  cannot cross a checkpoint**; **seeded replay determinism** (record inputs, replay, compare
  final state hash); save → load round-trip equality; map generator properties; raid
  resolver golden-file tests.

## 10. Performance & Platform
Target 60 fps at 1920×1080, 16:9 layout scaled from a 1280×720 design canvas. Resolution
logic must run well under 1 ms per turn. Keep shaders optional so the reduce-effects
setting can disable them.
