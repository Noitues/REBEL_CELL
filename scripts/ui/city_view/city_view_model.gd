class_name CityViewModel
extends RefCounted
## What the city view is told of the campaign: facts only, worked out by the rules before they come here. The view reads it and
## never writes it; after every deed it is given a new one.
##   sites   id -> {name, kind, at: Vector2 in metres}
##   ours, gone   ids; gone: lost in the last raid
##   free    id -> {tier, heat, gives: Array of "place" | "level" | "upgrade" | "boss", raid: {} or {from, to, way: PackedVector2Array}};
##           heat is what a run there adds, raid the one it would bring; with "boss" also power: which of the boss's five it takes
##   crew    [{sign, cls, site (NOWHERE: free), lost, pull_out (Heat)}]
##   goods   [{do: "repair" | "recruit", price}]

## No place: 0 is a place's number too (the rules count from 0).
const NOWHERE := -1
const HOME := 1
const THEIRS := 12

var sites: Dictionary = {}
var ours: Array[int] = []
var free: Dictionary = {}
var gone: Array[int] = []
var fires: Array[int] = []
## Ground that can be fought over this campaign: the rest lies darker still.
var near: Array[int] = []
var crew: Array[Dictionary] = []
var goods: Array[Dictionary] = []
var heat := 0
var lines: Array[int] = []
var money := 0
## Our HQ's health in tenths.
var health := 10
var open := false
## The powers their boss still has, as bars of light on the tower, from the foot up.
var powers: Array[bool] = [true, true, true, true, true]


## Who can be sent, as places in `crew`.
func at_hand() -> Array[int]:
	var out: Array[int] = []
	for i in crew.size():
		if int(crew[i].get("site", NOWHERE)) == NOWHERE and not crew[i].get("lost", false):
			out.append(i)
	return out


## Who is in the hand: those who can be sent, and those just lost.
func in_hand() -> Array[int]:
	var out: Array[int] = []
	for i in crew.size():
		if int(crew[i].get("site", NOWHERE)) == NOWHERE:
			out.append(i)
	return out


## The places that can be taken, by id.
func places() -> Array[int]:
	var out: Array[int] = []
	out.assign(free.keys())
	IdSort.sort_ids(out)
	return out


## The next Heat at which they come.
func next_line(now: int = -1) -> int:
	for l in lines:
		if l > (heat if now < 0 else now):
			return l
	return lines.back() if not lines.is_empty() else 100


## The raid a run at `site` brings (empty: none).
func raid_of(site: int) -> Dictionary:
	return (free.get(site, {}) as Dictionary).get("raid", {})


## All that must be on the screen at rest.
func in_sight() -> Array[int]:
	var out := ours.duplicate()
	out.append_array(places())
	out.append_array(gone)
	out.append(THEIRS)
	return out
