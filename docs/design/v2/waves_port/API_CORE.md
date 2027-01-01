# Waves core API (S1a + S1b; frozen for S2 / S3 / S5)

S2 (lab scene), S3 (bots) and S5 (netrun on Waves) build on these signatures. Changing one needs a DECISIONS line;
adding is fine. All core classes are `RefCounted` with no Node / autoload use; RNG only from a passed-in
`RandomNumberGenerator` (the `combat` stream). Every number comes from `WavesConfigData` or unit / slice / card data.
Parity: `tests/unit/test_waves_golden.gd`, 300 / 300 (fixtures and schema: `FIXTURES.md`).
UIs and bots should use `WavesSession`; the static layers below it are for tests, previews and planners.

## Data (`scripts/data/`, read-only)
- `WavesConfigData` (`content/config/waves_config.tres`): board (`sectors`, `rings`, `strike_range`, `hit_cap`,
  `growth_per_ring`, `armor_reduction`, `gun_shot_damage`, `repair_heal`, `strike_damage`, `collide_damage`,
  `scorch_damage`, `scorch_units`, `turn_rider`, `glitch_turns`), turn (`hand_size`, `steps`, `set_steps`,
  `step_schedule_length`, `adjuster_schedule_length`, `refund_ram`, `refund_cap`, `soak_subset_max`), cards (S1b:
  `trigger_ring` 2, `trigger_adjuster_ring` 1, `shove_max_ring` 1, `shove_step` 1, `twist_step` 1), stars (S1b:
  `star_challenges` [broken_slices, trigger_hits, adjuster, clean], `star_draws` 3, `star_adjuster_challenge`,
  `star_max_broken` 2, `star_max_pips_lost` 1, `star_trigger_hits` 4, `star_adjuster_damage` 5, `star_reward_types`
  [dose, defense_card, other], `star_reward_weights` [2, 2, 4]), Adjuster (`adjuster_cycle`, `adjuster_phase_offset`,
  `adjuster_depth_by_phase`, `adjuster_range`, `adjuster_lash_phase`, `adjuster_armor_phase`, `adjuster_lash_hits`,
  `ward`), lineup (`normal_waves`, `wave_units`, `wave_width_cap`, `lineup_place_tries`, `climax_kind`, `halo_kind`,
  `node_router` / `node_elite` / `node_rack` / `node_rack_l4` read through `node_row(node)` with the `NODE_*`
  indexes, `units`). `unit(kind)`, `validate()`. `NODE_IDS`, `PERCENT`.
- `WavesUnitData`: `kind`, `hp`, `barrier`, `hit` (per sector of width), `defense` (`Defense.PLAIN / BARRIER / ARMOR`),
  `widths`, `wear`, `glitches`, `grows`, `trigger_target`, `wave_weight`, `counts_kill`.
- `WavesSliceData`: `kind`, `role` (`Role.GUN / SHIELD / REPAIR`), `hp`, `shots`, `block`, `thorn`.
- `WavesCardData`: `kind`, `ram`, `amount` (the tower turn of a TURN card), `effect` (S1b: `Effect.TURN / STRIKE /
  SHOVE / PULL / TWIST / SCORCH / TRIGGER / BRACE`; the core resolves a card by its effect, so a new card is data).
- `WavesClassData` (`content/classes/breaker_v2.tres`): `id`, `tower`, `starting_deck`, `ram_per_turn`, `run_hp`,
  `validate_for(config)`.

## Rules context (`scripts/core/waves_rules.gd`)
- `WavesRules.make(config, class) -> WavesRules`, `WavesRules.load_default(class_path = breaker_v2) -> WavesRules`.
- `.config`, `.class_data`, `.build` (S1b: a `WavesBuild`, the empty build by default), `unit(kind)`, `slice(kind)`,
  `card(kind)`. `ADJUSTER_KIND`.

## Build hooks (`WavesBuild`, S1b; no chips ship)
The empty build: every hook is a no-op, so the printed rules play. A Firmware / Daemon slice subclasses it and sets
`rules.build`. Hooks must be deterministic, take no RNG and keep per-fight counters in `WavesState`.
- `extra_shots(state, slice_index) -> int` (END TURN guns), `extra_block(state, slice_index) -> int` (each landing
  hit), `soak_cost(state, slice_index, pips) -> int` (slice pips a soak costs), `on_turn_start(state)` (after the
  draw), `on_card_played(state, action)` (after a card's effect).

## State (`scripts/state/`)
- `WavesState`: fields named as the FIXTURES.md dict keys (`adjuster` is a `WavesUnitState` with id 0; card piles are
  `Array[StringName]` kept sorted; `steps` / `adjuster_sectors` / `brace` / `scorch` / `twisted_ids` are
  `PackedInt32Array`; `lineup` is an Array of waves, each an Array of `{kind: StringName, width, sector}`).
  `events: Array[Dictionary]` = the last action's log (a play's Trigger log or the END TURN log; not in the dict or
  hash). `duplicate_state()`, `to_dict()`, `static from_dict(d)`, `state_hash()` (sha256 of the key-sorted JSON),
  `static insert_sorted(pile, card)`, `static sort_pile(pile)`.
- `WavesUnitState` (`id kind width sector hp max_hp barrier barrier_max growth was_hit`), `WavesSliceState`
  (`kind hp max_hp glitched`), `WavesRingState` (`wave`, `units`, `find(uid)`, `remove(uid)`); each has
  `duplicate_*()`, `to_dict()`, `from_dict()`.

## Action (`WavesAction`, S1b)
`enum Type { PLAY, END_TURN }`; fields `type`, `card`, `target`, `direction`, `soak`, `set_step`.
`static play(card, target, direction = 0)`, `static end(soak = [], set = -1)`, `is_end()`, `key()` (stable identity),
`equals(other)`, `to_dict()` / `static from_dict(d)` (the FIXTURES.md action JSON). Targets: a TURN card the turn
(+ / -), Strike / Trigger / Pull a unit id (0 = the Adjuster), Shove a unit id with `direction` +1 / -1, Twist a ring
with `direction` +1 / -1, Scorch a sector, Brace a slice index.

## Geometry (`WavesGeometry`)
`covers(u, rules)`, `covers_sector(u, sector, rules)`, `cells(ring, rules)`, `fits(ring, u, sector, ignore_id, rules)`,
`slice_at(state, sector, rules)`, `sector_of(state, i, rules)`, `step(state, k, ring)` (ring -1 = no Twist),
`arrival_sector(state, ring, sector, rules)`, `adj_phase(turn, rules)`, `adj_depth(state, rules)`, `adj_sector(state)`,
`adj_alive(state)`, `adj_down(state)`, `adj_in_range(state, rules)`, `adj_lashes(state, rules)`,
`warded(state, u, rules)`, `board_units(state)` ([ring, unit] pairs).

## Damage (`WavesDamage`)
`enum Source { GUN, STRIKE, TRIGGER, SCORCH, BUMP }` (the ward cuts GUN and STRIKE).
`defense(state, u, rules)`, `absorb(df, barrier, n, ward, rules) -> Vector2i(barrier lost, HP budget)`,
`hurt(state, u, n, src, rules) -> pips`, `dmg_unit(state, ring, u, n, src, rules) -> pips` (removes the dead, counts
kills), `unit_hit(u, rules)`, `hit_value(state, u, rules)`, `active(slice)`,
`hit_slice(slice, dmg, rules, extra_block = 0)` (S1b: the build's extra block),
`land_on_slice(state, u, sector, v, rider, soak, rules) -> land event` (a Trigger's tower hit passes no soak, rider 0).

## Resolver (`WavesResolver`)
- `enum Status { ONGOING, WIN, LOSE }`; `status(state)`, `lineup_spent(state)`, `waves_left(state)`.
- `create_fight(rules, node, has_adjuster, run_hp, stream) -> WavesState` (draws the lineup, Adjuster sectors and steps
  from `stream`, in that order; `challenges` is left empty: `WavesStars.draw` fills it from the same stream next).
- `enter_wave(state, i, rules) -> WavesRingState`, `make_unit(uid, kind, width, sector, rules)`.
- `begin_turn(state, rules, stream)` (the draw: the turn's checkpoint), `begin_turn_drawn(state, rules, stream) ->
  Array[StringName]` (S1b: the same, returning the cards in draw order), `begin_turn_with_draws(state, rules, draws)`.
- Cards (S1b): `legal_plays(state, rules) -> Array[WavesAction]` (hand order, one entry per distinct affordable card,
  each card's targets in the sim's order; empty once done or over), `is_legal(state, rules, action)`,
  `apply(state, rules, action) -> Array[Dictionary]` (pays via `pay_card`, resolves the effect; returns the play's log:
  `trigger_unit` / `refund` / `trigger_tower` events; an illegal action changes nothing and returns []),
  `trigger_rings(state, rules) -> PackedInt32Array` (ring +2, plus ring +1 while the Adjuster lives),
  `find_unit(state, uid, rules) -> [ring, unit]` ([] when absent; 0 = the Adjuster at its depth).
- `pay_card(state, rules, card) -> bool`: the non-card part of a play (hand -> discard, RAM paid).
- `end_turn(state, rules, soak: PackedInt32Array, set_step: int) -> Array[Dictionary]` (GDD 2.2: guns, REPAIR, landing
  and lash, Glitch tick, step and turn, growth, Scorch, next wave; then SET, resets, discard; `done = true`).
- `set_choices(state, rules)`, `soak_slices(state, rules)`, `end_options(state, rules) -> [{soak, set}]` (plain soak
  options first, then each with every SET value; the sim's order).

## Forecast (`WavesForecast`, S1b; every preview runs the resolver on a copy, the input is never changed)
- `preview(state, rules, action) -> Dictionary` (dispatches to the two below).
- `preview_play(...) -> {legal, state, events, ram, run_hp_lost, dealt, refund}`.
- `preview_end(...) -> {state, events, run_hp_lost, dealt, kills, raw, slice_pips_lost, adjuster_hp, status}`.
- `end_previews(state, rules) -> [{action, preview}]` (every END TURN option, end_options order).
- `unit_fates(state, rules, turns = rings) -> {uid: {fate: Fate.LANDS / SHOT_DEAD / WAITS, turns_ahead, run_hp, hits:
  [{sector, slice, hit, to_hp}]}}` (the unit print, "lands T+k for N" / "shot dead", if nothing more is played).
- `tower_pips(state)`.

## Stars (`WavesStars`, S1b; GDD 2.11)
`enum Progress { OPEN, MET, FAILED }`; ids `BROKEN_SLICES`, `TRIGGER_HITS`, `ADJUSTER`, `CLEAN`.
`draw(state, rules, stream) -> Array[StringName]` (fills `state.challenges` in config order, returns each one's reward
type; the Adjuster challenge only with the Adjuster), `reward_type(rules, stream)`, `progress(state, rules, id,
final = false)`, `stars(state, rules) -> int` (0 unless won; 1 + challenges met), `broken_slices(state)`.

## Session (`WavesSession`, S1b; the fight as played)
- `static start(rules, node, has_adjuster, run_hp, stream)`: `create_fight`, `WavesStars.draw`, turn 1's draw, all from
  `stream` in that order. `static replay(rules, node, has_adjuster, run_hp, stream, record)`: the same fight with each
  turn's recorded draws (no RNG after the fight start) and actions.
- Fields: `rules`, `state`, `checkpoint` (the state right after this turn's draw), `rewards` (parallel to
  `state.challenges`), `record` ([{turn, draws, actions}]), `last_events`.
- `status()`, `is_over()`, `legal_plays()`, `end_options() -> Array[WavesAction]`, `legal_actions()`, `is_legal(a)`,
  `act(a) -> bool` (a play, or END TURN followed by the next draw and a new checkpoint unless the fight ended).
- `preview(a)`, `end_previews()`, `unit_fates()`.
- `can_rewind()`, `rewind()` (back to the draw), `undo()` (the last play), `turn_actions()`. Never across the draw.
- `challenges() -> [{id, reward, progress}]`, `stars()`.
- `to_dict()` / `static from_dict(d, rules, stream)`: the checkpoint + this turn's actions + rewards + record; a reload
  replays the actions on the checkpoint, so it never redraws. The stream's state is the caller's (RngService) to save.

## Lineup (`WavesLineup`)
`generate(node, rules, stream) -> {lineup, adjuster_sectors, steps}`, `pick_kind(rules, stream)`.

## Tiers, reward slices, Bug, bots (S3 + S4; additive)
- **Tier** (GDD 11.5): `WavesRules.make(config, class, tier = &"t1")` / `load_default(class_path, tier)`; `rules.tier_id`, `rules.tier_data`.
  Tier ids: `WavesTierData.TIER_IDS` = t1, t2, t3, t4, breach. Rows are `WavesTierData` in `config.tiers` (`config.tier(id)`, files `content/waves/tiers/*.tres`),
  as overrides of the T1 config numbers, 0 = keep: `wave_units`, `wave_width_cap` (every node), `router_climax_units`, `router_climax_width`, `adjuster_hp` (every node).
  A session for a tier is created from rules made for that tier: `WavesSession.start(WavesRules.load_default(path, &"t3"), ...)`. `rules.node_row(node)`,
  `rules.wave_units()`, `rules.wave_width_cap()` give the effective numbers; the lineup and `create_fight` read them. The lab lists `config.tiers`.
- **Reward slices**: `config.reward_slices` (bulwark: shield block 3; thorn: shield block 2, 1 back; railgun: gun 3 shots), registered in `rules.slice(kind)`; a refit puts one in a class tower.
- **Bug card** (`config.extra_cards`, `config.bug_kind`; `WavesCardData.Effect.BUG`, ram 0, `amount` = RAM drained): `create_fight(..., bugs)` / `WavesSession.start(..., bugs)` / `replay(..., bugs)` add `bugs` Bugs to the draw pile.
  A drawn Bug takes its draw slot, is not replaced, drains `amount` RAM that turn and is gone for the fight.
- **Session planning helpers**: `fork(stream = null)`, `apply_planned(action)` (no legality check, no draw), `draw_next(stream)`, `next_landings()` (`WavesForecast.next_landings`).
- **Bots** (`WavesBot`): `make(rules, Policy.GREEDY | LOOKAHEAD | NOVICE, stream)`, `play_turn(session)`, `play_fight(session)`, and
  `best_line(session, hidden = true) -> {plan: Array[WavesAction], taken, dealt, kills, slost}` for the lab BEST LINE (empty for NOVICE or a finished fight).
  Numbers: `config.bot_*`. GREEDY is about 1 s per turn, LOOKAHEAD about 30 s per turn: call it off the UI thread or on demand.
