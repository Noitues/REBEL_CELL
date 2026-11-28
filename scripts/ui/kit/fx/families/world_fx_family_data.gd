class_name WorldFxFamilyData
extends Resource
## FX2-D: a world-space effect family's config (content/config/fx/families/<family>.tres): its three options and the
## one in use, the ui_motion entry whose seconds are its budget (the raid tick: raid_move), and per-event scales (a
## crew death is a bigger kill burst than a corp unit's).

@export var id: StringName = &""
## The option in use (an `options` variant).
@export var option: StringName = &"A"
## The ui_motion entry whose seconds (at the current speed) are the most the effect may take; the share of it the
## effect may use (a tick's effect leaves the next tick its own room).
@export var budget_motion: StringName = &"raid_move"
@export var budget_share: float = 1.0
@export var options: Array[WorldFxOptionData] = []
## Per-event scales (parallel arrays: the event id and how much bigger / brighter it is than the family's base).
@export var events: Array[StringName] = []
@export var event_scale: Array[float] = []


## The option `oid` (the option in use when empty), or null.
func option_data(oid: StringName = &"") -> WorldFxOptionData:
	var want: StringName = option if oid == &"" else oid
	for o in options:
		if o.variant == want:
			return o
	return null


## The scale of event `ev` (1 when the family does not name it).
func scale_of(ev: StringName) -> float:
	var i: int = events.find(ev)
	return event_scale[i] if i >= 0 and i < event_scale.size() else 1.0
