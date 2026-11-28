class_name FxFamilyOptions
extends Resource
## FX2 / FX3 (ART-FX2): an effect family's config (content/config/fx/families/<family>.tres): the option the critic
## panel picked (FX3: the only one left; the losers' ids are in docs/handoff/art_fx1/families/<family>.md) and one
## FxEventData per game event of the family (id <family>_<event>; the first is the family's default). Data only: the
## family's logic lives in scripts/ui/kit/fx/families/<family>.gd, which reads this (kept free of the kit's scripts,
## so loading content never compiles the effects kit).

## The family's name (the events' id prefix).
@export var family: StringName = &""
## The final option (A, B or C: VERDICTS.md).
@export var variant: StringName = &"A"
## One event per game event, the family default first.
@export var events: Array[FxEventData] = []


## The event of game event `ev` (id `<family>_<ev>`, or the full id; the default when empty), or null.
func event_for(ev: StringName = &"") -> FxEventData:
	if ev == &"":
		return events[0] if not events.is_empty() else null
	var want: StringName = StringName("%s_%s" % [family, ev])
	for e in events:
		if e.id == want or e.id == ev:
			return e
	return null


## The game events configured, in order (each id less the family prefix).
func event_names() -> Array[StringName]:
	var out: Array[StringName] = []
	for e in events:
		out.append(StringName(String(e.id).trim_prefix(String(family) + "_")))
	return out
