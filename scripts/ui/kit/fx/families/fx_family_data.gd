class_name FxFamilyData
extends Resource
## FX4 (ART-FX1): the one config shape of every 2D effect family (content/config/fx/families/<family>.tres; the 3D
## families keep WorldFxFamilyData): the family's name, the option the critic panel picked (VERDICTS.md; the losers
## are in git history) and one FxEventData per game event, id `<family>_<event>`, the family's default first. Data
## only: the family's code (scripts/ui/kit/fx/families/<family>.gd) reads it and plans it with FxKit.plan_event, so
## loading content never compiles the effects kit (a file whose script carried code and statics stayed alive past exit
## under the content scan). Read-only at runtime: a lab or test tunes a duplicate.

## The family's name (the events' id prefix).
@export var family: StringName = &""
## The final option (A, B or C: VERDICTS.md).
@export var variant: StringName = &"A"
## One event per game event, the family's default first.
@export var events: Array[FxEventData] = []


## The id of game event `ev` in this family: `<family>_<ev>` (a full id is kept as it is).
func id_of(ev: StringName) -> StringName:
	var pre: String = String(family) + "_"
	return ev if String(ev).begins_with(pre) else StringName(pre + String(ev))


## The event of game event `ev` (its name or its full id; empty: the default), or null when the family has no such
## event.
func event_for(ev: StringName = &"") -> FxEventData:
	if ev == &"":
		return events[0] if not events.is_empty() else null
	var want: StringName = id_of(ev)
	for e in events:
		if e.id == want:
			return e
	return null


## The event of `ev`, or the family's default when it has none (a family whose unknown events play the default look).
func event_or_default(ev: StringName = &"") -> FxEventData:
	var e: FxEventData = event_for(ev)
	return e if e != null else event_for()


## The game events configured, in order (each id less the family prefix).
func event_names() -> Array[StringName]:
	var out: Array[StringName] = []
	for e in events:
		out.append(StringName(String(e.id).trim_prefix(String(family) + "_")))
	return out


## Every event id the family configures, in file order.
func event_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for e in events:
		out.append(e.id)
	return out


## The effect of event `o` whose kind is `kind`, or null.
static func part(o: FxEventData, kind: StringName) -> FxEffectData:
	if o == null:
		return null
	for d in o.effects:
		if d.kind == kind:
			return d
	return null
