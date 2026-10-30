class_name WavesTierData
extends Resource
## One combat tier's lineup levers (GDD 11.5 combat tier table), as overrides of WavesConfigData's T1 numbers: 0 = keep
## the config's. Read-only at runtime (rule 3). `t1` overrides nothing; `breach` is the Genome Core breach's waves.

## Tier ids in table order (the shipped rows live in content/waves/tiers/).
const TIER_IDS: Array[StringName] = [&"t1", &"t2", &"t3", &"t4", &"breach"]

@export var id: StringName
## Units per normal wave and that wave's total width cap (every node; the climax keeps its node row).
@export var wave_units: int = 0
@export var wave_width_cap: int = 0
## The Router's climax units and width cap (T2 on: 3 units, width 6).
@export var router_climax_units: int = 0
@export var router_climax_width: int = 0
## Adjuster HP at every node (T3 / T4 / breach: 12).
@export var adjuster_hp: int = 0


## Problems with this tier (empty = valid).
func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if not TIER_IDS.has(id):
		errors.append("waves_tier %s: unknown_id" % id)
	if wave_units < 0 or wave_width_cap < 0 or router_climax_units < 0 or router_climax_width < 0 or adjuster_hp < 0:
		errors.append("waves_tier %s: negative" % id)
	return errors
