class_name ContentText
extends RefCounted
## The words of a content resource as the screens show them: null-safe, and a field it does not have reads as nothing.

## Screen words that are looked up by an id that content gives.
const UI_TEXT := {
	"B_WEDGE_SEALED": "SEALED",
	# BV1: the AUTOCLAVE boss's abilities and the words of its marks.
	"B_B1_AC_BARRIER2": "SECOND BARRIER",
	"B_B1_AC_LONGSEAL": "LONG SEALS",
	"B_B1_AC_REGROW": "REGROWTH",
	"B_B1_AC_FASTMEND": "FAST MENDING",
	"B_B1_AC_DEFUSE": "DEFUSING BARRIER",
	"B_B1_QUARANTINED": "QUARANTINED",
}


## `field` of `res`.
static func t(res: Resource, field: String) -> String:
	return String(res.get(field)) if res != null and field in res else ""


## Line `index` of voice line set `set`.
static func voice(set: LineSetData, index: int) -> String:
	return set.lines[index].text if set != null and index >= 0 and index < set.lines.size() and set.lines[index] != null else ""


## A screen word from UI_TEXT.
static func ui_text(key: String) -> String:
	return String(UI_TEXT.get(key, key))


## A signed number for the screen ("+3", "-2", "0").
static func signed(n: int) -> String:
	return ("+%d" % n) if n > 0 else str(n)
