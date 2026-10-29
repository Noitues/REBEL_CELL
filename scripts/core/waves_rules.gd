class_name WavesRules
extends RefCounted
## The read-only content one Waves fight runs on: the config, the operative's class and lookups by kind.
## Every core call takes one. Never modifies the Resources it holds (rule 3).

const CONFIG_PATH := "res://content/config/waves_config.tres"
const DEFAULT_CLASS_PATH := "res://content/classes/breaker_v2.tres"
## The boss's unit kind (its unit data lives in the config like every unit).
const ADJUSTER_KIND := &"adjuster"

var config: WavesConfigData
var class_data: WavesClassData
## The operative's build hooks (GDD 6); the empty build plays the printed rules.
var build: WavesBuild = WavesBuild.new()
var _units: Dictionary = {}
var _slices: Dictionary = {}
var _cards: Dictionary = {}


## Rules over `p_config` and `p_class` (lookups built once).
static func make(p_config: WavesConfigData, p_class: WavesClassData) -> WavesRules:
	var r := WavesRules.new()
	r.config = p_config
	r.class_data = p_class
	for u in p_config.units:
		r._units[u.kind] = u
	for s in p_class.tower:
		r._slices[s.kind] = s
	for c in p_class.starting_deck:
		r._cards[c.kind] = c
	return r


## The shipped config with the class at `class_path` (the Breaker by default).
static func load_default(class_path: String = DEFAULT_CLASS_PATH) -> WavesRules:
	return make(load(CONFIG_PATH) as WavesConfigData, load(class_path) as WavesClassData)


## Unit data by kind (null when unknown).
func unit(kind: StringName) -> WavesUnitData:
	return _units.get(kind, null)


## Slice data by kind (null when unknown).
func slice(kind: StringName) -> WavesSliceData:
	return _slices.get(kind, null)


## Card data by kind (null when unknown).
func card(kind: StringName) -> WavesCardData:
	return _cards.get(kind, null)
