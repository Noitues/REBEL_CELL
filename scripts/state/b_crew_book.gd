class_name BCrewBook
extends RefCounted
## Everybody who was ever in the cell, who won which site and who fell where: the campaign itself keeps only the callsign of a lost one. Derived, as
## `BArchiveLog` is: the session sweeps it after every move, so a save that replays its moves rebuilds it. It changes no rule and is not in the digest.

## Everybody, in the order they came: {id, cs, cls, lv, runs (streets started), fate, at (the site they fell at; "" = caught in a raid)}.
var people: Array[Dictionary] = []
## Site id -> the id of the one who won it last.
var won_by: Dictionary[String, int] = {}
## The tier 3 sites that were ours at the start of each run to their HQ, in order.
var tries: Array[PackedStringArray] = []

const HERE := &"here"
const LOST := &"lost"
## Sold: gone, but not dead.
const LEFT := &"left"

var _street: StreetState
var _runner := 0
var _place := ""
var _claims := 0
var _lost := 0
var _raids := 0


## Reads what the last move changed.
func sweep(gs: BCampaignSession) -> void:
	var c := gs.c
	for o in c.crew:
		var p := person(o.id)
		if p.is_empty():
			p = {"id": o.id, "cs": o.cs, "cls": o.cls, "lv": o.lv, "runs": 0, "fate": HERE, "at": ""}
			people.append(p)
		p["lv"] = o.lv
	if c.street != null and c.street != _street:
		_runner = c.street.op
		_place = c.street.site_id
		var p := person(_runner)
		if not p.is_empty():
			p["runs"] += 1
		if _place == BCampaignState.HQ:
			tries.append(PackedStringArray(TakeoverBoss1.held_ids(c.sites, gs.K, BCampaignSession.TIERS)))
	_street = c.street
	var in_raid := c.raids.size() > _raids
	_raids = c.raids.size()
	while _lost < c.lost_ops.size():
		var p := _gone(c, c.lost_ops[_lost])
		_lost += 1
		if not p.is_empty():
			p["fate"] = LOST
			p["at"] = "" if in_raid else _place
	for p in people:
		if p["fate"] == HERE and c.op(p["id"]) == null:
			p["fate"] = LEFT
	if c.claim_seq > _claims:
		_claims = c.claim_seq
		for s in c.sites:
			if int(s["claimedAt"]) == _claims:
				won_by[String(s["id"])] = _runner


## Who of those still here in the book is the lost `cs` ({}: nobody). A raid catches others than the one who was on the last run.
func _gone(c: BCampaignState, cs: String) -> Dictionary:
	for p in people:
		if p["cs"] == cs and p["fate"] == HERE and c.op(p["id"]) == null:
			return p
	return {}


## The one with this id ({}: nobody).
func person(id: int) -> Dictionary:
	for p in people:
		if p["id"] == id:
			return p
	return {}


## The site of the run under way or of the last one ("": no run yet).
func last_site() -> String:
	return _place


## The one who is on a run or was on the last one ({}: no run yet).
func runner() -> Dictionary:
	return person(_runner)
