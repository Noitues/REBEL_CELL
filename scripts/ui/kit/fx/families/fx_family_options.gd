class_name FxFamilyOptions
extends Resource
## FX2 (ART-FX1, designer 2026-11-28 "Per family"): one effect family's three options (A, B, C) and the one in use.
## Each option is an FxEventData (its budget entry, its tier, its phase lengths and easings, its shake and its
## pieces as FxEffectData: the family's own drawing reads them, so `kind` names a family part, not an FxDrawKit
## kind). The family script (scripts/ui/kit/fx/families/<family>.gd) plays the option `variant` names. Read-only
## at runtime: a lab tunes a duplicate.

const VARIANTS: Array[StringName] = [&"A", &"B", &"C"]

@export var family: StringName = &""
## The option in use: A, B or C (the critic panel's pick goes here).
@export var variant: StringName = &"A"
## One FxEventData per variant, in VARIANTS order.
@export var options: Array[FxEventData] = []


## The option of variant `v` (empty: `variant`), or null.
func option(v: StringName = &"") -> FxEventData:
	var i: int = VARIANTS.find(variant if v == &"" else v)
	return options[i] if i >= 0 and i < options.size() else null


## The effect of option `o` whose kind is `kind`, or null.
static func part(o: FxEventData, kind: StringName) -> FxEffectData:
	if o == null:
		return null
	for d in o.effects:
		if d.kind == kind:
			return d
	return null
