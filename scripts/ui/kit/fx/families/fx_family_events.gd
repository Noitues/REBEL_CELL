class_name FxFamilyEvents
extends FxFamilyOptions
## FX3 (ART-FX1): a finalized effect family: its default look (`options[0]`, variant A, the critic panel's winner) and
## one entry per event it plays (`events`: FxEventData by id, each its own tier, timing inside its budget and parts).
## An event the config does not list plays the default. Read-only at runtime.

@export var events: Array[FxEventData] = []


## The entry of event `id` (empty or unknown: the family's default), or null.
func event(id: StringName = &"") -> FxEventData:
	for e in events:
		if id != &"" and e.id == id:
			return e
	return option(&"A")


## Every event id the family configures, in file order.
func event_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for e in events:
		out.append(e.id)
	return out
