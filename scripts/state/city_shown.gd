class_name CityShown
extends RefCounted
## What the city view shows of a campaign, as plain values: the state it showed last is compared with the one that is true now
## (`CityNews`). It is saved with the campaign, so that no news is told twice and none is lost. No rule reads it.

## Sites that are ours.
var ours: Array[StringName] = []
## Sites that can be taken, and the highest tier that is open; whether their HQ can be stormed.
var free: Array[StringName] = []
var tier: int = 1
var hq_open: bool = false
## Everybody who is alive, and the site each one is locked at (person -> site; nobody who is free).
var crew: Array[StringName] = []
var locked: Dictionary[StringName, StringName] = {}
## People with a level still to be chosen; things to be chosen at our HQ (an upgrade, a sticker).
var levels: Array[StringName] = []
var choices: int = 0
## The boss's abilities that are gone, by their number.
var powers_lost: Array[int] = []
var heat: int = 0
## A raid has been drawn and has not been played.
var raid_due: bool = false
## It is not to be told yet: something is to be answered first. Of this moment only, and never kept.
var raid_waits := false


func copy() -> CityShown:
	return from_dict(to_dict())


## For the saved game: ids as text.
func to_dict() -> Dictionary:
	var at := {}
	for id in locked:
		at[String(id)] = String(locked[id])
	return {"ours": _texts(ours), "free": _texts(free), "tier": tier, "hq_open": hq_open, "crew": _texts(crew), "locked": at,
		"levels": _texts(levels), "choices": choices, "powers_lost": Array(powers_lost), "heat": heat, "raid_due": raid_due}


## Reads what `to_dict` wrote, also after a trip through JSON (where every number is a float).
static func from_dict(d: Dictionary) -> CityShown:
	var s := CityShown.new()
	s.ours = _ids(d.get("ours", []))
	s.free = _ids(d.get("free", []))
	s.tier = int(d.get("tier", 1))
	s.hq_open = bool(d.get("hq_open", false))
	s.crew = _ids(d.get("crew", []))
	var at: Dictionary = d.get("locked", {})
	for id: String in at:
		s.locked[StringName(id)] = StringName(String(at[id]))
	s.levels = _ids(d.get("levels", []))
	s.choices = int(d.get("choices", 0))
	for n: Variant in d.get("powers_lost", []):
		s.powers_lost.append(int(n))
	s.heat = int(d.get("heat", 0))
	s.raid_due = bool(d.get("raid_due", false))
	return s


static func _texts(ids: Array[StringName]) -> Array:
	return ids.map(func(id: StringName) -> String: return String(id))


static func _ids(list: Array) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: Variant in list:
		out.append(StringName(String(id)))
	return out
