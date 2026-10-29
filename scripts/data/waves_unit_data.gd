class_name WavesUnitData
extends Resource
## One Shifting Waves unit kind (GDD 2.3, Appendix A.2). Counts are per sector of width. Read-only at runtime.

enum Defense { PLAIN, BARRIER, ARMOR }

## The short GDD name used in WavesState (not a ContentRegistry id: v1 content already owns pull, turret and twist).
@export var kind: StringName
## HP segments and barrier pips per sector of width.
@export var hp: int = 3
@export var barrier: int = 0
## Hit chevrons landed on every covered slice (before growth and wounds).
@export var hit: int = 2
@export var defense: Defense = Defense.PLAIN
## Widths a lineup may draw for it.
@export var widths: PackedInt32Array = PackedInt32Array([1])
## Extra slice pips worn off the slice it lands on (the Worm).
@export var wear: int = 0
## Its landing glitches the slice (the Glitch).
@export var glitches: bool = false
## It grows +hit per ring traveled unhit (the Halo does not).
@export var grows: bool = true
## A Trigger may fire it (never the Halo).
@export var trigger_target: bool = true
## Weight in a normal wave's kind draw (0 = never drawn there).
@export var wave_weight: int = 0
## Its kill counts in the fight's `kills` (Payload, Adjuster).
@export var counts_kill: bool = false


## Problems with this unit (empty = valid).
func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if kind == &"":
		errors.append("waves_unit: no_id")
	if hp < 1:
		errors.append("waves_unit %s: hp_lt_1" % kind)
	if widths.is_empty():
		errors.append("waves_unit %s: no_widths" % kind)
	for w in widths:
		if w < 1:
			errors.append("waves_unit %s: width_out_of_range" % kind)
	if barrier > 0 and defense != Defense.BARRIER:
		errors.append("waves_unit %s: barrier_without_barrier_defense" % kind)
	return errors
