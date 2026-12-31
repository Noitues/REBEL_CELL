class_name BArchiveLog
extends RefCounted
## PHB1 (designer 2026-11-28): what the cell has met, for the ARCHIVE. Every entry of the FILES section is UNKNOWN (a "???"
## silhouette), SEEN (shown) or OWNED (full color), and the INCIDENT REPORTS section keeps each netrun-complete stolen document in
## order. Pure and derived: `sweep` reads the campaign (its crew, decks, implants, weapons, the offers and fights now open) and
## only ever adds, so a save that replays its inputs rebuilds it; the save also carries the snapshot (`to_dict`) so a load keeps
## what a replay would not see. It changes no rule and is never part of the campaign digest.

const UNKNOWN := 0
const SEEN := 1
const OWNED := 2

## The entry kinds of the FILES section (the ids the dossier screen uses).
const K_OPERATIVES := "operatives"
const K_TRAITS := "traits"
const K_TALENTS := "talents"
const K_WEAPONS := "weapons"
const K_STICKERS := "stickers"
const K_IMPLANTS := "implants"
const K_ENEMIES := "enemies"
const K_UNITS := "units"

## "kind:id" -> SEEN or OWNED (never lowered).
var marks: Dictionary = {}
## The incident reports in the order the netruns were completed: [{n, site, name}] (n: 1-based, site: the site id, name: its name).
var reports: Array[Dictionary] = []
## Those who did not come back, in order: [{op (BOperativeState.digest), starters, place (the street's name), enemy (the fight's enemy id, "" = none)}].
var lost: Array[Dictionary] = []


static func key(kind: String, id: String) -> String:
	return "%s:%s" % [kind, id]


## SEEN or OWNED for an entry; UNKNOWN when it was never met.
func status(kind: String, id: String) -> int:
	return int(marks.get(key(kind, id), UNKNOWN))


## Raises an entry to at least `level` (SEEN or OWNED).
func mark(kind: String, id: String, level: int) -> void:
	if id == "":
		return
	var k: String = key(kind, id)
	if int(marks.get(k, UNKNOWN)) < level:
		marks[k] = level


## How many entries of `kind` reached `level` or more.
func count(kind: String, level: int) -> int:
	var n: int = 0
	var pre: String = kind + ":"
	for k in marks:
		if String(k).begins_with(pre) and int(marks[k]) >= level:
			n += 1
	return n


## Keeps the netrun-complete document of site `site_id` (named `site_name`); one per site (a second netrun of it adds none).
func add_report(site_id: String, site_name: String) -> void:
	for r in reports:
		if String(r["site"]) == site_id:
			return
	reports.append({"n": reports.size() + 1, "site": site_id, "name": site_name})


## Where whoever is out stands now, for `add_lost`: asked before a move, because a lost street is gone after it.
func whereabouts(gs: BCampaignSession) -> Dictionary:
	if gs.c.street == null:
		return {}
	return {"place": gs.c.street.name, "enemy": gs.ss.fw.enemy_id if gs.ss != null and gs.ss.fw != null else ""}


## Keeps the person `o`, who did not come back from `fell` (`whereabouts`); once each.
func add_lost(o: BOperativeState, fell: Dictionary) -> void:
	_keep_lost({"op": o.digest(), "starters": Array(o.starters), "place": String(fell.get("place", "")), "enemy": String(fell.get("enemy", ""))})


func _keep_lost(e: Dictionary) -> void:
	for l in lost:
		if int((l["op"] as Dictionary)["id"]) == int((e["op"] as Dictionary)["id"]):
			return
	lost.append(e)


## The lost person of entry `e`, to be shown.
static func person_of(e: Dictionary) -> BOperativeState:
	var o := BOperativeState.from_digest(e["op"])
	o.starters = PackedStringArray(e.get("starters", []))
	return o


## Marks what the campaign holds (OWNED) and what it has shown (SEEN): the crew's classes, traits, talents, deck stickers, weapons;
## the implants, the offers open (the street reward, the netrun reward, the recruits), the fight's wedges, the raid's units.
func sweep(gs: BCampaignSession) -> void:
	if gs == null or gs.c == null:
		return
	var c: BCampaignState = gs.c
	for o in c.crew:
		mark(K_OPERATIVES, o.cls, OWNED)
		for t in o.traits:
			mark(K_TRAITS, t, OWNED)
		for t in o.tal:
			mark(K_TALENTS, t, OWNED)
		for cs in FwStreetAdapter.shown_deck(c, o):
			mark(K_STICKERS, String(cs["k"]), OWNED)
		for w in o.starters:
			mark(K_WEAPONS, w, OWNED)
		for e in o.keep:
			if e is Dictionary:
				mark(K_WEAPONS, String((e as Dictionary).get("k", "")), OWNED)
	for e in c.carry:
		if e is Dictionary:
			mark(K_WEAPONS, String((e as Dictionary).get("k", "")), OWNED)
	for k in c.imps:
		mark(K_IMPLANTS, k, OWNED)
	for o in c.cand:
		_seen_op(o)
	for o in c.rcand:
		_seen_op(o)
	if c.offer != null:
		for k in c.offer.cards:
			mark(K_STICKERS, k, SEEN)
		for k in c.offer.imps:
			mark(K_IMPLANTS, k, SEEN)
		for k in c.offer.buy:
			mark(K_STICKERS, k, SEEN)
	for e in c.nr:
		var d: Dictionary = e
		match String(d.get("kind", "")):
			"op":
				mark(K_OPERATIVES, String(d.get("id", "")), SEEN)
			"imp", "impup":
				mark(K_IMPLANTS, String(d.get("id", "")), SEEN)
			"wpn":
				mark(K_WEAPONS, String(d.get("id", "")), SEEN)
	if c.fight != null:
		for seg in c.fight.segs:
			if seg.owner == TakeoverSegmentState.OWNER_CORP:
				mark(K_ENEMIES, seg.type, SEEN)
	if gs.ss != null and gs.ss.fw != null:
		mark(K_ENEMIES, gs.ss.fw.enemy_id, SEEN)
	if c.rs != null:
		var us: Variant = c.rs.d.get("units")
		if us is Array:
			for u in us:
				if u is Dictionary:
					mark(K_UNITS, String((u as Dictionary).get("k", "")), SEEN)


func _seen_op(o: BOperativeState) -> void:
	mark(K_OPERATIVES, o.cls, SEEN)
	for t in o.traits:
		mark(K_TRAITS, t, SEEN)


## The snapshot for the save (a plain JSON-able Dictionary).
func to_dict() -> Dictionary:
	return {"marks": marks.duplicate(), "reports": reports.duplicate(true), "lost": lost.duplicate(true)}


## Merges a saved snapshot (the raise-only rule: nothing a replay found is lost; an old save has none).
func merge_dict(d: Variant) -> void:
	if not d is Dictionary:
		return
	var m: Variant = (d as Dictionary).get("marks")
	if m is Dictionary:
		for k in m:
			var p: PackedStringArray = String(k).split(":", true, 1)
			if p.size() == 2:
				mark(p[0], p[1], int(m[k]))
	var rs: Variant = (d as Dictionary).get("reports")
	if rs is Array:
		for r in rs:
			if r is Dictionary and (r as Dictionary).has("site"):
				add_report(String((r as Dictionary)["site"]), String((r as Dictionary).get("name", "")))
	var ls: Variant = (d as Dictionary).get("lost")
	if ls is Array:
		for e in ls:
			if e is Dictionary and (e as Dictionary).get("op") is Dictionary:
				_keep_lost(e)
