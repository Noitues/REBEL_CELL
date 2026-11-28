class_name FxFamilyData
extends Resource
## FX2 (ART-FX2): an effect family's config (content/config/fx/families/<family>.tres): its options as FxEventData,
## one per event and option (id fx_<family>_<event>_<variant>), and the option in use. Data only (no kit code), so
## content tools load it without the motion kit. Read-only at runtime.

## The option in use (a, b, c).
@export var variant: StringName = &"a"
@export var options: Array[FxEventData] = []


## Option `v` (empty: `variant`) of `event` in family `family`, or null.
func option(family: String, event: StringName, v: StringName = &"") -> FxEventData:
	var want: StringName = StringName("fx_%s_%s_%s" % [family, event, v if v != &"" else variant])
	for e in options:
		if e.id == want:
			return e
	return null
