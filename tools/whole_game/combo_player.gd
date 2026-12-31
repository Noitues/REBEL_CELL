class_name ComboPlayer
extends RefCounted
## A player for the pictures: it lays FOAM where they will walk and CAR FIRE at the next corner, waits until several stick in the FOAM and lights it, which
## has a name (FLASHOVER). Everything else it does like the plain player of the tests. It only reads the board's last frame.

const PLAIN := preload("res://tests/helpers/raid_live_player.gd")
const FIRST := "FOAM"
const SECOND := "FIRE"
## So far from where they come in it begins to look for two corners, and so many are to be caught.
const FROM := 5
const ENOUGH := 2

var refused: Array[Dictionary] = []
## The corners of the two: -1 before they lie.
var _foam := -1
var _fire := -1
var _foamed := false


## The move after the board's last frame, {} when the raid is over.
func next(live: RaidLive) -> Dictionary:
	var f: Dictionary = live.model.frames[-1]
	match f["phase"]:
		"plan":
			var out := _lay(f)
			return out if not out.is_empty() else {"do": "step"}
		"run":
			return _spring(f)
	return PLAIN.next(live, refused)


## True once both have gone off.
func is_done() -> bool:
	return _foamed and _fire < 0


func _lay(f: Dictionary) -> Dictionary:
	if _fire >= 0 or (f["routes"] as Array).is_empty():
		return {}
	var way: Array = f["routes"][0]
	for i in range(FROM, way.size() - 1):
		var pair := [int(way[i]), int(way[i + 1])]
		var foam := {"do": "trap", "corner": pair[0], "kind": FIRST}
		var fire := {"do": "trap", "corner": pair[1], "kind": SECOND}
		if _foam >= 0 and pair[0] != _foam or refused.has(foam) or refused.has(fire):
			continue
		if _foam < 0 and _is_free(f, pair[0]) and _is_free(f, pair[1]):
			_foam = pair[0]
			return foam
		if _foam >= 0 and _is_free(f, pair[1]):
			_fire = pair[1]
			return fire
	return {}


func _is_free(f: Dictionary, corner: int) -> bool:
	return (f["slots"] as Array).any(func(n: float) -> bool: return int(n) == corner)


func _spring(f: Dictionary) -> Dictionary:
	for r: Dictionary in f["reaches"]:
		if not r.has("trap"):
			continue
		if int(r["trap"]) == _foam and not _foamed and (r["us"] as Array).size() >= ENOUGH:
			_foamed = true
			return {"do": "spring", "trap": _foam}
		if int(r["trap"]) == _fire and _foamed and not (r["us"] as Array).is_empty():
			var out := {"do": "spring", "trap": _fire}
			_fire = -1
			return out
	return {"do": "step"}
