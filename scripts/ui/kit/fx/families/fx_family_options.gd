class_name FxFamilyOptions
extends Resource
## FX2 (ART-FX2): an effect family's options (content/config/fx/families/<family>.tres): one FxEventData per option, in
## VARIANTS order, and the option in play. Data only: the family's logic lives in scripts/ui/kit/fx/families/<family>.gd,
## which reads this (kept free of the kit's scripts, so loading content never compiles the effects kit).

const VARIANTS: Array[StringName] = [&"A", &"B", &"C"]

## The option in play (A, B or C).
@export var variant: StringName = &"A"
## One event per option, in VARIANTS order.
@export var events: Array[FxEventData] = []


## The event of option `v` (the variant in play when empty), or null.
func event_for(v: StringName = &"") -> FxEventData:
	var k: int = VARIANTS.find(variant if v == &"" else v)
	return events[k] if k >= 0 and k < events.size() else null


## The option `e` is (A, B or C), or empty when it is not one of these events.
func variant_of(e: FxEventData) -> StringName:
	var k: int = events.find(e)
	return VARIANTS[k] if k >= 0 and k < VARIANTS.size() else &""
