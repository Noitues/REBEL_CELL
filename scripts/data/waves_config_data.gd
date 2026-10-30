class_name WavesConfigData
extends Resource
## Every Shifting Waves number (GDD 2; the adopted sim is docs/design/v2/waves_tadj/sim.py, its knob named after each
## field). One .tres: content/config/waves_config.tres. Read-only at runtime (rule 3); tier rows are S4's (GDD 11.5).

## Index names for the per-node lineup rows (`node_router` ...): extra waves, entry growth, Adjuster HP,
## climax units, climax width cap, Halo chance in percent.
const NODE_EXTRA_WAVES := 0
const NODE_ENTRY_GROWTH := 1
const NODE_ADJUSTER_HP := 2
const NODE_CLIMAX_UNITS := 3
const NODE_CLIMAX_WIDTH := 4
const NODE_HALO_PCT := 5
const NODE_ROW_SIZE := 6
## Percent rows (the Halo chance) read against a 0-1 draw.
const PERCENT := 100.0
const NODE_IDS: Array[StringName] = [&"router", &"elite", &"rack", &"rack_l4"]

@export_group("Board")
## Sectors around the tower (SECT).
@export var sectors: int = 6
## Wave rings: NOW, +1, +2 (NRING).
@export var rings: int = 3
## Deepest ring a gun or a Strike reaches (RANGE).
@export var strike_range: int = 2
## A unit's hit per slice never exceeds this, growth included (E_HITCAP).
@export var hit_cap: int = 4
## +hit per ring a unit travels unhit (E_GROW).
@export var growth_per_ring: int = 1
## Armor takes this off each incoming hit (ARMOR).
@export var armor_reduction: int = 1
## Every gun shot deals this (SHOT).
@export var gun_shot_damage: int = 1
## REPAIR mends this many pips per turn (E_REPH).
@export var repair_heal: int = 1
## Strike damage (E_STRIKE).
@export var strike_damage: int = 2
## A Shove into an occupied cell hurts both units this much (E_COL).
@export var collide_damage: int = 1
## Scorch: damage per burn (E_FWD) and burns per marked sector (E_FWU).
@export var scorch_damage: int = 1
@export var scorch_units: int = 2
## A tower turn played this turn cuts the biggest landing this much (RIDER; GDD silent, DECISIONS S1a).
@export var turn_rider: int = 1
## A Glitch landing disables the slice for this many ticks (the jam counter).
@export var glitch_turns: int = 2

@export_group("Turn")
@export var hand_size: int = 5
## The printed step pool, drawn per turn (E_STEPS).
@export var steps: PackedInt32Array = PackedInt32Array([0, 0, 1, 1, 1, 2])
## Values END TURN may set for next turn's step (E_SETSTEPS).
@export var set_steps: PackedInt32Array = PackedInt32Array([0, 1, 2])
## Printed steps drawn at fight start (rsched) and Adjuster sectors drawn (sched).
@export var step_schedule_length: int = 60
@export var adjuster_schedule_length: int = 20
## Kill refund: RAM per refund (E_REFUND ram) and refunds per turn (E_REFCAP).
@export var refund_ram: int = 1
@export var refund_cap: int = 1
## END TURN soak options: every subset when at most this many slices could soak, else none / all / each one (E_SOAKMAX).
@export var soak_subset_max: int = 3

@export_group("Cards")
## Trigger reach (GDD 2.7): the ring it always fires, and the ring it also fires while the Adjuster is on the board.
@export var trigger_ring: int = 2
@export var trigger_adjuster_ring: int = 1
## Shove: the deepest ring it reaches (ring NOW = 0) and the sectors it moves a unit.
@export var shove_max_ring: int = 1
@export var shove_step: int = 1
## Twist: the extra turn it adds to its ring's next step (played as + or -).
@export var twist_step: int = 1

@export_group("Stars")
## GDD 2.11: the challenge pool (in display order), how many a fight draws, and the Adjuster-only challenge.
@export var star_challenges: Array[StringName] = [&"broken_slices", &"trigger_hits", &"adjuster", &"clean"]
@export var star_draws: int = 3
@export var star_adjuster_challenge: StringName = &"adjuster"
## Thresholds: at most this many slices broken, at most this many run HP pips lost, this many Trigger hits on units,
## this much damage to the Adjuster (or its kill).
@export var star_max_broken: int = 2
@export var star_max_pips_lost: int = 1
@export var star_trigger_hits: int = 4
@export var star_adjuster_damage: int = 5
## The reward type each challenge names, drawn by weight (M9: DOSE / defense card / other at 2 : 2 : 4).
@export var star_reward_types: Array[StringName] = [&"dose", &"defense_card", &"other"]
@export var star_reward_weights: PackedInt32Array = PackedInt32Array([2, 2, 4])

@export_group("Adjuster")
@export var adjuster_cycle: int = 3
## phase(turn) = (turn + offset) mod cycle (E_AOFF).
@export var adjuster_phase_offset: int = 2
## Ring depth per phase (ADJ_DEPTH); in range at depth <= adjuster_range.
@export var adjuster_depth_by_phase: PackedInt32Array = PackedInt32Array([2, 1, 1])
@export var adjuster_range: int = 1
## The phase it lashes in, and the phase it is armored in (E_AARM).
@export var adjuster_lash_phase: int = 2
@export var adjuster_armor_phase: int = 2
## Lash values in turn (E_AH1, E_AH2).
@export var adjuster_lash_hits: PackedInt32Array = PackedInt32Array([2, 3])
## Units covering its sector take this less from each gun shot and Strike (E_WARD).
@export var ward: int = 1

@export_group("Lineup")
## Waves in a normal fight (E_NW).
@export var normal_waves: int = 4
## Units and total width cap of a normal (non-climax) wave (E_WU, E_WMAX).
@export var wave_units: int = 2
@export var wave_width_cap: int = 4
## Placement retries when a wave's units do not fit the ring.
@export var lineup_place_tries: int = 200
## The kind every non-Halo climax starts with, and the Halo kind.
@export var climax_kind: StringName = &"payload"
@export var halo_kind: StringName = &"halo"
## Per-node rows (see NODE_*): Router normal E_NODEN, Elite E_ELITE, Server Rack E_RACK, layer-4 Rack E_KRACK.
@export var node_router: PackedInt32Array = PackedInt32Array([0, 0, 10, 2, 3, 0])
@export var node_elite: PackedInt32Array = PackedInt32Array([0, 0, 10, 3, 6, 30])
@export var node_rack: PackedInt32Array = PackedInt32Array([1, 0, 10, 3, 6, 30])
@export var node_rack_l4: PackedInt32Array = PackedInt32Array([0, 0, 10, 3, 6, 30])
## Every unit kind (Appendix A.2), the Adjuster included.
@export var units: Array[WavesUnitData] = []

@export_group("Tiers and extras")
## The combat tier rows (GDD 11.5; WavesTierData.TIER_IDS order), overriding the T1 numbers above. `tier(id)`.
@export var tiers: Array[WavesTierData] = []
## Reward slices a WORKSHOP sells (GDD 2.6): BULWARK, THORN, RAILGUN. A refit swaps one into a class's tower.
@export var reward_slices: Array[WavesSliceData] = []
## Cards no class deck holds (the Bug, GDD 6); they join a fight's draw pile by the caller.
@export var extra_cards: Array[WavesCardData] = []
## The Bug card's kind (one of extra_cards).
@export var bug_kind: StringName = &"bug"

@export_group("Bot")
## Planner numbers (WavesBot; the sim's census score, HP first): per HP lost, per slice pip lost, the tie-break weight
## on (damage x dmg_weight + kills x kill_weight), the set-up weight that picks extra lookahead candidates, and the
## set-up term's own weights (RAM and slice HP; shield cover; a gun facing the Adjuster).
@export var bot_hp_weight: float = 1000.0
@export var bot_pip_weight: float = 50.0
@export var bot_tie_weight: float = 0.25
@export var bot_dmg_weight: float = 4.0
@export var bot_kill_weight: float = 25.0
@export var bot_setup_weight: float = 2.0
@export var bot_setup_slice_weight: float = 0.4
@export var bot_setup_cover_weight: float = 0.25
@export var bot_setup_adjuster_gun: float = 1.0
## A gun slice with at least this many shots counts as a BURST for the set-up term.
@export var bot_burst_shots: int = 2
## Most distinct end states one turn's planner keeps.
@export var bot_plan_cap: int = 5000
## Lookahead: top lines taken per ordering, and next-turn draws averaged per candidate.
@export var bot_look_k: int = 6
@export var bot_look_draws: int = 2
## A bot gives a fight up after the lineup length plus this many turns.
@export var bot_turn_cap_extra: int = 8


## The lineup row for `node` (one of NODE_IDS); empty for an unknown node.
func node_row(node: StringName) -> PackedInt32Array:
	match node:
		&"router": return node_router
		&"elite": return node_elite
		&"rack": return node_rack
		&"rack_l4": return node_rack_l4
	return PackedInt32Array()


## The tier row with `id` (WavesTierData.TIER_IDS), or null.
func tier(id: StringName) -> WavesTierData:
	for t in tiers:
		if t != null and t.id == id:
			return t
	return null


## The unit data with `kind`, or null.
func unit(kind: StringName) -> WavesUnitData:
	for u in units:
		if u != null and u.kind == kind:
			return u
	return null


## Problems with this config (empty = valid).
func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if sectors < 1 or rings < 2:
		errors.append("waves_config: board sectors_or_rings_too_small")
	if steps.is_empty() or set_steps.is_empty():
		errors.append("waves_config: steps_empty")
	if adjuster_depth_by_phase.size() != adjuster_cycle:
		errors.append("waves_config: adjuster_depth_by_phase_size")
	if adjuster_lash_hits.is_empty():
		errors.append("waves_config: adjuster_lash_hits_empty")
	if star_reward_types.size() != star_reward_weights.size() or star_reward_types.is_empty():
		errors.append("waves_config: star_reward_weights_size")
	if star_draws > star_challenges.size() or not star_challenges.has(star_adjuster_challenge):
		errors.append("waves_config: star_challenges")
	for n in NODE_IDS:
		if node_row(n).size() != NODE_ROW_SIZE:
			errors.append("waves_config: node_row_size %s" % n)
	for k in [climax_kind, halo_kind, &"adjuster"]:
		if unit(k) == null:
			errors.append("waves_config: missing_unit %s" % k)
	for tid in WavesTierData.TIER_IDS:
		if tier(tid) == null:
			errors.append("waves_config: missing_tier %s" % tid)
	for t in tiers:
		if t == null:
			errors.append("waves_config: null_tier")
		else:
			errors.append_array(t.validate())
	for sl in reward_slices:
		if sl == null:
			errors.append("waves_config: null_reward_slice")
		else:
			errors.append_array(sl.validate())
	for c in extra_cards:
		if c == null:
			errors.append("waves_config: null_extra_card")
		else:
			errors.append_array(c.validate())
	var bug: WavesCardData = null
	for c in extra_cards:
		if c != null and c.kind == bug_kind:
			bug = c
	if bug == null or bug.effect != WavesCardData.Effect.BUG:
		errors.append("waves_config: bug_card")
	if bot_plan_cap < 1 or bot_look_k < 1 or bot_look_draws < 1 or bot_turn_cap_extra < 0:
		errors.append("waves_config: bot_counts")
	for u in units:
		if u == null:
			errors.append("waves_config: null_unit")
			continue
		errors.append_array(u.validate())
		for w in u.widths:
			if w > sectors:
				errors.append("waves_config: unit %s wider_than_ring" % u.kind)
	return errors
