class_name WavesRules
extends RefCounted
## The read-only content one Waves fight runs on: the config, the operative's class and lookups by kind.
## Every core call takes one. Never modifies the Resources it holds (rule 3).

const CONFIG_PATH := "res://content/config/waves_config.tres"
const DEFAULT_CLASS_PATH := "res://content/classes/breaker_v2.tres"
## The boss's unit kind (its unit data lives in the config like every unit).
const ADJUSTER_KIND := &"adjuster"

## The combat tier the fight runs at (GDD 11.5; WavesTierData.TIER_IDS) and its row.
const DEFAULT_TIER := &"t1"

var config: WavesConfigData
var class_data: WavesClassData
var tier_id: StringName = DEFAULT_TIER
var tier_data: WavesTierData
## The operative's build hooks (GDD 6); the empty build plays the printed rules.
var build: WavesBuild = WavesBuild.new()
var _units: Dictionary = {}
var _slices: Dictionary = {}
var _cards: Dictionary = {}


## Rules over `p_config` and `p_class` at combat tier `p_tier` (WavesTierData.TIER_IDS; lookups built once). The class's
## own slices and cards win over the config's reward slices and extra cards of the same kind.
static func make(p_config: WavesConfigData, p_class: WavesClassData, p_tier: StringName = DEFAULT_TIER) -> WavesRules:
	var r := WavesRules.new()
	r.config = p_config
	r.class_data = p_class
	r.tier_id = p_tier
	r.tier_data = p_config.tier(p_tier)
	for u in p_config.units:
		r._units[u.kind] = u
	for s in p_config.reward_slices:
		r._slices[s.kind] = s
	for c in p_config.extra_cards:
		r._cards[c.kind] = c
	for s in p_class.tower:
		r._slices[s.kind] = s
	for c in p_class.starting_deck:
		r._cards[c.kind] = c
	return r


## The shipped config with the class at `class_path` (the Breaker by default) at combat tier `p_tier`.
static func load_default(class_path: String = DEFAULT_CLASS_PATH, p_tier: StringName = DEFAULT_TIER) -> WavesRules:
	return make(load(CONFIG_PATH) as WavesConfigData, load(class_path) as WavesClassData, p_tier)


## The lineup row for `node` at this tier: the config's row (WavesConfigData.node_row) with the tier's Adjuster HP,
## and for the Router its climax units and width. Empty for an unknown node.
func node_row(node: StringName) -> PackedInt32Array:
	var row := config.node_row(node).duplicate()
	if row.is_empty() or tier_data == null:
		return row
	if tier_data.adjuster_hp > 0:
		row[WavesConfigData.NODE_ADJUSTER_HP] = tier_data.adjuster_hp
	if node == &"router":
		if tier_data.router_climax_units > 0:
			row[WavesConfigData.NODE_CLIMAX_UNITS] = tier_data.router_climax_units
		if tier_data.router_climax_width > 0:
			row[WavesConfigData.NODE_CLIMAX_WIDTH] = tier_data.router_climax_width
	return row


## Units per normal wave at this tier.
func wave_units() -> int:
	return tier_data.wave_units if tier_data != null and tier_data.wave_units > 0 else config.wave_units


## Total width cap of a normal wave at this tier.
func wave_width_cap() -> int:
	return tier_data.wave_width_cap if tier_data != null and tier_data.wave_width_cap > 0 else config.wave_width_cap


## Unit data by kind (null when unknown).
func unit(kind: StringName) -> WavesUnitData:
	return _units.get(kind, null)


## Slice data by kind (null when unknown).
func slice(kind: StringName) -> WavesSliceData:
	return _slices.get(kind, null)


## Card data by kind (null when unknown).
func card(kind: StringName) -> WavesCardData:
	return _cards.get(kind, null)
