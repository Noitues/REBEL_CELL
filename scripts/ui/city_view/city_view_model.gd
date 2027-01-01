class_name CityViewModel
extends RefCounted
## What the city view is told of the campaign: facts only, worked out by the rules before they come here. The view reads it and
## never writes it; after every deed it is given a new one.
##   sites   id -> {name, kind, at: Vector2 in metres}
##   ours, gone   ids; gone: lost to a raid and not won back; scars: those of them that the last raid took
##   free    id -> {tier, heat, gives: Array of "place" | "level" | "upgrade" | "boss", raid: {} or {from, to, way: PackedVector2Array}};
##           heat is what a run there adds, raid the one it would bring; with "boss" also power: which of the boss's five it takes
##   far     id -> why nobody can go there now, in the player's words: open ground without a lamp; beyond: the same ids -> {tier, via}: the place of ours
##           somebody would have to start from (NOWHERE: none)
##   crew    [{sign, cls, site (NOWHERE: free), lost, level (one waits to be chosen), pull_out (Heat)}]; from: the place they are posted at and start
##           from (HOME: none), far: id -> why this one cannot go there, asked: it is still to be said where they stay
##   raid    {} or {to, way, told, waits, all}: the one that is at hand now. Until it is over no place can be taken. told: another draws its way and ring;
##           waits: something is to be answered first, so it is not shown yet; all: [{to, way}] when they want more than one place, `to` last
##   goods   [{do: "repair" | "recruit", price}]

## No place: 0 is a place's number too (the rules count from 0).
const NOWHERE := -1
## No Heat line: see `raid_line`.
const NO_LINE := -1
## Our HQ, by the rules' own number. Theirs is no district there: it has a number no district has.
const HOME := 0
const THEIRS := 30

var sites: Dictionary = {}
var ours: Array[int] = []
var free: Dictionary = {}
var far: Dictionary = {}
var beyond: Dictionary = {}
var gone: Array[int] = []
var scars: Array[int] = []
## The place won last, while nothing has been lost since (NOWHERE: none).
var fresh := NOWHERE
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
## The highest tier that can be fought for; 0: not said, then ground of a new tier is told as new places.
var tier := 0
## Things to be chosen at our HQ (an upgrade, a sticker).
var choices := 0
var raid: Dictionary = {}
## Who waits in their HQ, one of five by the campaign's number; the powers they still have, as bars of light on the tower, from the foot up.
var boss := ""
var powers: Array[bool] = [true, true, true, true, true]
var power_names: Array[String] = Opening.POWERS.duplicate()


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
	if raid.is_empty():
		out.assign(free.keys())
	IdSort.sort_ids(out)
	return out


## Their HQ can be taken now: all leads there.
func finale() -> bool:
	return raid.is_empty() and free.has(THEIRS)


## The place that is shown as won just now: none while a raid is at hand or their HQ waits, for then one other thing counts.
func newest() -> int:
	return fresh if raid.is_empty() and not finale() else NOWHERE


## The open places nobody can go to from where they stand, by id: none while a raid is at hand.
func out_of_reach() -> Array[int]:
	var out: Array[int] = []
	if raid.is_empty():
		out.assign(far.keys().filter(func(id: int) -> bool: return not free.has(id)))
	IdSort.sort_ids(out)
	return out


## It was ours, and can be won back now.
func was_ours(id: int) -> bool:
	return id in gone and can_take(id)


## The raid at hand is to be shown: nothing has to be answered before it.
func raid_shows() -> bool:
	return not raid.is_empty() and not raid.get("waits", false)


## What raid `r` (as in `raid`) wants: [{to, way}], the last one what it is about.
static func wanted(r: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if r.has("all"):
		out.assign(r["all"])
	elif not r.is_empty():
		out.append(r)
	return out


## Whether a run can go to place `id` now.
func can_take(id: int) -> bool:
	return raid.is_empty() and free.has(id)


## Why person `i` cannot go to place `id`, which can be taken ("": they can).
func too_far(i: int, id: int) -> String:
	return String((crew[i].get("far", {}) as Dictionary).get(id, ""))


## Where person `i` is posted (NOWHERE: at our HQ).
func post_of(i: int) -> int:
	var at := int(crew[i].get("from", HOME))
	return NOWHERE if at == HOME else at


## The next Heat at which they come.
func next_line(now: int = -1) -> int:
	for l in lines:
		if l > (heat if now < 0 else now):
			return l
	return lines.back() if not lines.is_empty() else 100


## The Heat line that brings the next raid; NO_LINE: all are passed, and Heat brings none any more.
func raid_line() -> int:
	var l := next_line()
	return l if heat < l else NO_LINE


## The Heat line passed last (the first one when none is).
func last_line() -> int:
	var out := next_line(0)
	for l in lines:
		if l <= heat:
			out = l
	return out


## The raid a run at `site` brings (empty: none).
func raid_of(site: int) -> Dictionary:
	return (free.get(site, {}) as Dictionary).get("raid", {})


## All that must be on the screen at rest.
func in_sight() -> Array[int]:
	var out := ours.duplicate()
	out.append_array(places())
	for id in gone + out_of_reach() + wanted(raid).map(func(r: Dictionary) -> int: return int(r["to"])):
		if not id in out:
			out.append(id)
	if not THEIRS in out:
		out.append(THEIRS)
	return out


## The same facts as the city's memory keeps them, to be compared with the next ones (`CityNews`).
func shown() -> CityShown:
	var out := CityShown.new()
	out.ours.assign(ours.map(_name))
	out.free.assign(free.keys().map(_name))
	for p in crew:
		if p.get("lost", false):
			continue
		var who := StringName(p["sign"])
		out.crew.append(who)
		if int(p.get("site", NOWHERE)) != NOWHERE:
			out.locked[who] = _name(p["site"])
		if p.get("level", false):
			out.levels.append(who)
	for i in powers.size():
		if not powers[i]:
			out.powers_lost.append(i)
	out.hq_open = open
	out.tier = tier
	out.choices = choices
	out.heat = heat
	out.raid_due = not raid.is_empty()
	out.raid_waits = raid.get("waits", false)
	return out


static func _name(id: int) -> StringName:
	return StringName(str(id))
