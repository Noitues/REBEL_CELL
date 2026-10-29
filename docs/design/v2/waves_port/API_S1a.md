# Waves core API after S1a (frozen for S1b)

S1b (cards, Trigger, session, forecast, stars) builds on these signatures. Changing one needs a DECISIONS line.
All core classes are `RefCounted`, static functions only, no Node / autoload use; RNG only from a passed-in
`RandomNumberGenerator` (the `combat` stream). Every number comes from `WavesConfigData` or unit / slice / card data.
Parity: `tests/unit/test_waves_golden.gd` (fixtures and schema: `FIXTURES.md`).

## Data (`scripts/data/`, read-only)
- `WavesConfigData` (`content/config/waves_config.tres`): board (`sectors`, `rings`, `strike_range`, `hit_cap`,
  `growth_per_ring`, `armor_reduction`, `gun_shot_damage`, `repair_heal`, `strike_damage`, `collide_damage`,
  `scorch_damage`, `scorch_units`, `turn_rider`, `glitch_turns`), turn (`hand_size`, `steps`, `set_steps`,
  `step_schedule_length`, `adjuster_schedule_length`, `refund_ram`, `refund_cap`, `soak_subset_max`), Adjuster
  (`adjuster_cycle`, `adjuster_phase_offset`, `adjuster_depth_by_phase`, `adjuster_range`, `adjuster_lash_phase`,
  `adjuster_armor_phase`, `adjuster_lash_hits`, `ward`), lineup (`normal_waves`, `wave_units`, `wave_width_cap`,
  `lineup_place_tries`, `climax_kind`, `halo_kind`, `node_router` / `node_elite` / `node_rack` / `node_rack_l4` read
  through `node_row(node)` with the `NODE_*` indexes, `units`). `unit(kind)`, `validate()`. `NODE_IDS`, `PERCENT`.
- `WavesUnitData`: `kind`, `hp`, `barrier`, `hit` (per sector of width), `defense` (`Defense.PLAIN / BARRIER / ARMOR`),
  `widths`, `wear`, `glitches`, `grows`, `trigger_target`, `wave_weight`, `counts_kill`.
- `WavesSliceData`: `kind`, `role` (`Role.GUN / SHIELD / REPAIR`), `hp`, `shots`, `block`, `thorn`.
- `WavesCardData`: `kind`, `ram`, `amount` (the tower turn of Nudge / Spin2 / Spin3).
- `WavesClassData` (`content/classes/breaker_v2.tres`): `id`, `tower`, `starting_deck`, `ram_per_turn`, `run_hp`,
  `validate_for(config)`.

## Rules context (`scripts/core/waves_rules.gd`)
- `WavesRules.make(config, class) -> WavesRules`, `WavesRules.load_default(class_path = breaker_v2) -> WavesRules`.
- `.config`, `.class_data`, `unit(kind)`, `slice(kind)`, `card(kind)`. `ADJUSTER_KIND`.

## State (`scripts/state/`)
- `WavesState`: fields named as the FIXTURES.md dict keys (`adjuster` is a `WavesUnitState` with id 0; card piles are
  `Array[StringName]` kept sorted; `steps` / `adjuster_sectors` / `brace` / `scorch` / `twisted_ids` are
  `PackedInt32Array`; `lineup` is an Array of waves, each an Array of `{kind: StringName, width, sector}`).
  `events: Array[Dictionary]` = the last END TURN log (not in the dict or hash). `duplicate_state()`, `to_dict()`,
  `static from_dict(d)`, `state_hash()` (sha256 of the key-sorted JSON), `static insert_sorted(pile, card)`,
  `static sort_pile(pile)`.
- `WavesUnitState` (`id kind width sector hp max_hp barrier barrier_max growth was_hit`), `WavesSliceState`
  (`kind hp max_hp glitched`), `WavesRingState` (`wave`, `units`, `find(uid)`, `remove(uid)`); each has
  `duplicate_*()`, `to_dict()`, `from_dict()`.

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
kills), `unit_hit(u, rules)`, `hit_value(state, u, rules)`, `active(slice)`, `hit_slice(slice, dmg, rules)`,
`land_on_slice(state, u, sector, v, rider, soak, rules) -> land event` (S1b's Trigger tower hit passes
`PackedInt32Array()` as soak and 0 as rider).

## Resolver (`WavesResolver`)
- `enum Status { ONGOING, WIN, LOSE }`; `status(state)`, `lineup_spent(state)`, `waves_left(state)`.
- `create_fight(rules, node, has_adjuster, run_hp, stream) -> WavesState` (draws the lineup, Adjuster sectors and steps
  from `stream`, in that order; `challenges` is left empty: S1b draws them from the same stream after this call).
- `enter_wave(state, i, rules) -> WavesRingState`, `make_unit(uid, kind, width, sector, rules)`.
- `begin_turn(state, rules, stream)` (the draw: the turn's checkpoint), `begin_turn_with_draws(state, rules, draws)`.
- `pay_card(state, rules, card) -> bool`: the non-card part of a play (hand -> discard, RAM paid). S1b's
  `apply` calls it, then resolves the effect.
- `end_turn(state, rules, soak: PackedInt32Array, set_step: int) -> Array[Dictionary]` (GDD 2.2: guns, REPAIR, landing
  and lash, Glitch tick, step and turn, growth, Scorch, next wave; then SET, resets, discard; `done = true`).
- `set_choices(state, rules)`, `soak_slices(state, rules)`, `end_options(state, rules) -> [{soak, set}]` (plain soak
  options first, then each with every SET value; the sim's order).

## Lineup (`WavesLineup`)
`generate(node, rules, stream) -> {lineup, adjuster_sectors, steps}`, `pick_kind(rules, stream)`.

## Left for S1b
Card effects (`apply` per card, using `fits`, `dmg_unit`, `land_on_slice`, `Source.TRIGGER / STRIKE / BUMP`), Trigger
reach (ring +2, plus ring +1 while `adj_alive` and `has_adjuster`; never a unit whose data has `trigger_target` false),
the kill refund (`refund_ram`, `refund_cap`, `refunds`, `refund_kinds`), Pull's Adjuster drag (`adjuster_pulled`),
Twist (`twist_ring`, `twist_amount`; once per turn), Scorch marks (`scorch_units`), the turn rider flag
(`turn_rider` set by a tower turn), the session (draw checkpoint, rewind, previews), forecast and stars (GDD 2.11).
The 110 `play` fixtures are S1b's parity set.
