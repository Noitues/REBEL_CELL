class_name WorldFxFamilyData
extends Resource
## FX2-D / FX3-D: a world-space effect family's config (content/config/fx/families/<family>.tres): its final option
## (FX3: the critic's winner with its fixes; the losing variants' ids are kept in the family's notes), the ui_motion
## entry whose seconds are its budget (the raid tick: raid_move), and one row per event (WorldFxEventData: tier,
## owner, pen, pieces left out, hit-stop).

@export var id: StringName = &""
## The option in use (an `options` variant).
@export var option: StringName = &"A"
## The ui_motion entry whose seconds (at the current speed) are the most the effect may take; the share of it the
## effect may use (a tick's effect leaves the next tick its own room).
@export var budget_motion: StringName = &"raid_move"
@export var budget_share: float = 1.0
## The most bursts of one event a raid playback tick plays (WorldFxRaidCues; 0 = all): a crowded tick keeps its
## first ones by id, so the city never fills with light.
@export var max_per_tick: int = 0
@export var options: Array[WorldFxOptionData] = []
## One row per event the family plays (ids unique).
@export var rows: Array[WorldFxEventData] = []


## The option `oid` (the option in use when empty), or null.
func option_data(oid: StringName = &"") -> WorldFxOptionData:
	var want: StringName = option if oid == &"" else oid
	for o in options:
		if o.variant == want:
			return o
	return null


## The row of event `ev`, or null.
func row(ev: StringName) -> WorldFxEventData:
	for r in rows:
		if r.event == ev:
			return r
	return null


## The ids of the rows, in order.
func event_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for r in rows:
		out.append(r.event)
	return out


## The scale of event `ev` (1 when the family has no row for it).
func scale_of(ev: StringName) -> float:
	var r: WorldFxEventData = row(ev)
	return r.scale if r != null else 1.0
