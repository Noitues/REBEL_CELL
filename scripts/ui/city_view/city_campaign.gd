class_name CityCampaign
extends RefCounted
## The campaign as it is played (`BCampaignSession`), told to the city view: the one place that knows both the rules and the city's places. It asks the
## rules and works out nothing they do not say, and changes nothing; what the player wants goes out as the rules' own move words (`run_move` ...).
##
## The drawn city is the same in every campaign. Each of the rules' chains A to E goes outward from a district beside our HQ (`PLACES`); two of the five
## have no district in the middle, so their second and third site share the outer one, one stretch of its street each. The second opens the third, so
## never are two of them open for the first time together; a lost one comes first, then the lower tier.

## Chain -> for each tier [the city's place, which stretch of its street].
const PLACES := "res://content/city/port_places.json"
const HQ := BCampaignState.HQ
## Who waits in their HQ, and which of our sites takes which ability from them.
const BOSSES := "res://content/fourwedge/fw_boss.tres"
const BOSS := "autoclave"
## The words under the sign of a picked place.
const LESS_HEAT := "LESS HEAT"
const HACK := "HACK"
## What a hack is for, until the first one is ours.
const HACK_SAYS := "%d hacks open their HQ"
## What a place brings to every raid, by its kind: under its sign, and in a line as long as none of the kind was ever ours. The rules are in the raid's book.
const BRINGS := {
	"FREIGHT": ["CONTAINER", "Once a raid, drop a container"],
	"HARBOR": ["BOAT", "A boat takes evidence away"],
	"MARKET": ["ROADBLOCK", "A free roadblock every round"],
	"POWER": ["LONG TRAPS", "Every trap lasts 1 step longer"],
	"GARAGE": ["ROADBLOCK", "1 more roadblock every round"],
	"RADIO": ["MORE TRAPS", "2 more traps every round"]}
## Why a run cannot start: the rules' reach, told by the names of the posts.
const TOO_FAR := "TOO FAR FROM %s"
const TAKEN_POST := "NOBODY STARTS FROM %s: IT IS TAKEN"
const AND := " AND "
## Where somebody would have to stand to go to an open place nobody reaches.
const FROM := "FROM %s"
const OURS_NAME := "HQ"
const HEALTH_STEPS := 10

var model := CityViewModel.new()
## Which campaign site a run at a place goes to: place -> site id. Only places somebody can go to.
var runs: Dictionary[int, String] = {}
## All the campaign sites that lie at a place, by id: place -> Array[String].
var lies: Dictionary[int, Array] = {}
## The operatives in the order of `model.crew`.
var people: Array[int] = []
var _rules: BCampaignSession


## `places`: id -> {name, kind, at} of the city's places (`TitleCity.places`). `way`: how a raid would come, `func(from: Vector2, to: Vector2) ->
## PackedVector2Array` (none: straight).
static func of(rules: BCampaignSession, places: Dictionary, way: Callable = Callable()) -> CityCampaign:
	var out := CityCampaign.new()
	out._rules = rules
	out._read(places, way)
	return out


## Where campaign site `id` lies: (the city's place, which stretch of its street, from 0); the place is NOWHERE when there is no such site. "HQ" is theirs.
static func place_of(id: String) -> Vector2i:
	if id == HQ:
		return Vector2i(CityViewModel.THEIRS, 0)
	if _places.is_empty():
		_places = JSON.parse_string(FileAccess.get_file_as_string(PLACES))
	var chain: Array = _places.get(id.left(1), [])
	var tier := id.substr(1).to_int()
	if tier < 1 or tier > chain.size():
		return Vector2i(CityViewModel.NOWHERE, 0)
	return Vector2i(int(chain[tier - 1][0]), int(chain[tier - 1][1]))


static var _places: Dictionary = {}


## The place of station `id`: "HQ" is ours there.
static func post_of(id: String) -> int:
	return CityViewModel.HOME if id == HQ else place_of(id).x


## The move that sends `person` (in `model.crew`) to `place`.
func run_move(place: int, person: int) -> String:
	return "site:%s@%d" % [runs.get(place, ""), people[person]]


## What the way to their HQ tells of this campaign when the operative `op` goes there. Who won which site and who fell there is not known here: those
## photos stay away.
func their_hq(op: int) -> HqFacts:
	var out := HqFacts.new()
	out.corp_name = _rules.c.corp
	out.boss = BOSS.to_upper()
	for a in CityAnswer.abilities():
		out.powers.append({"name": a["name"], "out": String(_rules.c.site(a["site"]).get("state", "")) == "claimed",
			"place": model.sites[place_of(a["site"]).x]["name"]})
	out.ours.assign(model.ours)
	out.tries = int(_rules.c.boss_retry.get("n", 0))
	var o := _rules.c.op(op)
	out.who = {"name": o.cs, "class_id": BHqLook.CLASS_BUST.get(o.cls, &""), "id": StringName(o.cs)}
	return out


## Why `person` cannot go to `place` now, as the rules answer a move ({}: they can).
func why_not(place: int, person: int) -> Dictionary:
	return _rules.site_why(runs.get(place, ""), people[person])


## The Heat that `person`'s run at `place` adds when it is won, the way there included. Fights on the way can add more.
func heat_of(place: int, person: int) -> int:
	var s := _rules.c.site(runs.get(place, ""))
	return _rules.clear_heat(s) + int(_rules.reach_info(_rules.c.op(people[person]), s).get("heat", 0))


## The place the raid would go to that `person`'s won run at `place` brings (NOWHERE: it brings none).
func raid_to(place: int, person: int) -> int:
	var c := _rules.c
	var next := _rules.raid.next_thr()
	if next.is_empty() or c.heat + heat_of(place, person) < int(next["mark"]):
		return CityViewModel.NOWHERE
	var then := _rules.raid.snapshot()
	var from := c.station_of(people[person])
	if from != HQ:
		then["launches"][from] = int(then["launches"].get(from, 0)) + 1
	for s: Dictionary in then["city"]["sites"]:
		if s["id"] == runs[place] and s["id"] != HQ:
			s["state"] = "claimed"
			s["claimedAt"] = c.claim_seq + 1
	return post_of(String(RaidSiteBuilder.target(then)["id"]))


## The question that a won run leaves: does its runner move into the site just won, or go back to their post? {} : none is open;
## else {person, place, from, can} (`can`: the site has room for them).
func asks() -> Dictionary:
	var c := _rules.c
	if c.adv.is_empty():
		return {}
	var id := String(c.adv["site"])
	var room := String(c.site(id).get("state", "")) == "claimed" and _rules.occupants(id).size() < _rules.K.lv("stationCap")
	return {"person": people.find(int(c.adv["op"])), "place": place_of(id).x, "from": post_of(c.station_of(int(c.adv["op"]))), "can": room}


## The places a run could go to if the last runner went back, and not if they move into the site just won. Nothing is changed by asking.
func lost_by_moving() -> Array[int]:
	var out: Array[int] = []
	var c := _rules.c
	if c.adv.is_empty():
		return out
	var op := int(c.adv["op"])
	var then := c.stn_at.duplicate()
	c.stn_at[op] = String(c.adv["site"])
	for place in runs:
		if not people.any(func(p: int) -> bool: return _rules.site_why(runs[place], p).is_empty()):
			out.append(place)
	c.stn_at = then
	IdSort.sort_ids(out)
	return out


## The name of place `place`, as it is said in a sentence.
func name_of(place: int) -> String:
	return OURS_NAME if place == CityViewModel.HOME else String(model.sites[place]["name"]).to_upper()


## The answer to it.
static func answer_move(moves_in: bool) -> String:
	return "advance:yes" if moves_in else "advance:no"


func _read(places: Dictionary, way: Callable) -> void:
	var c := _rules.c
	model.sites = places.duplicate(true)
	model.heat = c.heat
	model.money = c.credits
	model.health = ceili(c.hq_hp * float(HEALTH_STEPS) / maxi(1, c.hq_max))
	for l in _rules.cr.heat_mark_levers:
		model.lines.append(_rules.K.lv(l))
	IdSort.sort_ids(model.lines)
	model.choices = c.doc_q + c.mend_q + (0 if c.doc_offer.is_empty() else 1)
	_boss()
	_ground()
	_crew()
	_free()
	if not c.rctx.is_empty():
		var sr: Variant = c.rctx.get("sr")
		model.raid = _line(post_of(String(sr["target"])) if sr is Dictionary else CityViewModel.HOME, way)
	elif not c.raid_q.is_empty() and c.street == null:  # due, and waits only for the answer where the runner stays
		var hit: Variant = _rules.raid.route_for(c.raid_q[0]).get("sr")
		model.raid = _line(post_of(String(hit["target"])) if hit is Dictionary else CityViewModel.HOME, way)
		model.raid["waits"] = true
	model.goods = [{"do": "repair", "price": _rules.ws_cost("repair"), "can": c.hq_hp < c.hq_max}]


## The boss's five abilities as bars on their tower, in the order of their data, from the foot up: each is off while its site is ours.
func _boss() -> void:
	var boss: Dictionary = (load(BOSSES) as FwBossData).bosses[BOSS]
	model.powers.clear()
	for key in boss["abilities"]:
		var id := String((boss["sites"] as Dictionary).find_key(key))
		model.powers.append(String(_rules.c.site(id).get("state", "")) != "claimed")


func _ground() -> void:
	model.ours.append(CityViewModel.HOME)
	var won_at := 0
	for s in _rules.c.sites:
		var id := String(s["id"])
		var place := place_of(id).x
		if not lies.has(place):
			lies[place] = []
		lies[place].append(id)
		if String(s["state"]) == "taken" and not place in model.gone:
			model.gone.append(place)
		if String(s["state"]) == "claimed" and not place in model.ours:
			model.ours.append(place)
		if String(s["state"]) == "claimed" and int(s.get("claimedAt", 0)) > won_at:
			won_at = int(s["claimedAt"])
			model.fresh = place
		if place != CityViewModel.THEIRS and not place in model.near:
			model.near.append(place)
	for place in lies:
		IdSort.sort_ids(lies[place])
	if not _rules.c.raids.is_empty():
		for id: String in _rules.c.raids.back().get("sitesLost", []):
			var place := place_of(id).x
			if place in model.gone and not place in model.scars:
				model.scars.append(place)
	IdSort.sort_ids(model.scars)
	if not model.scars.is_empty() or model.fresh in model.gone:
		model.fresh = CityViewModel.NOWHERE
	for place in model.gone:  # one of its sites is lost: the place is
		model.ours.erase(place)
	IdSort.sort_ids(model.ours)
	IdSort.sort_ids(model.gone)
	IdSort.sort_ids(model.near)


## Everybody can be sent, from where they are stationed (`from`): in these rules a post is a place to start from, not one to stay at.
func _crew() -> void:
	for o in _rules.c.crew:
		people.append(o.id)
		model.crew.append({"sign": o.cs.to_upper(), "cls": o.cls, "site": CityViewModel.NOWHERE, "from": post_of(_rules.c.station_of(o.id)),
			"lost": false, "far": {}, "level": not o.offers.is_empty(), "pull_out": 0})


func _free() -> void:
	var c := _rules.c
	model.open = _rules.site_state(c.site(HQ)) == "open"
	var ids: Array = c.sites.map(func(s: Dictionary) -> String: return s["id"])
	IdSort.sort_ids(ids)
	var lost := ids.filter(func(id: String) -> bool: return String(c.site(id)["state"]) == "taken")
	for id: String in lost + ids:
		var place := place_of(id).x
		if place == CityViewModel.NOWHERE or runs.has(place):
			continue
		var whys: Array[Dictionary] = []
		for p in people:
			whys.append(_rules.site_why(id, p))
		var who := whys.find_custom(func(w: Dictionary) -> bool: return w.is_empty())
		if who < 0:
			if not whys.is_empty() and String(whys[0]["why"]) == BCampaignSession.WHY_REACH and not model.far.has(place):
				var via := _via(id)
				model.far[place] = _why_far(whys) if via == CityViewModel.NOWHERE else FROM % name_of(via)
				model.beyond[place] = {"tier": int(c.site(id)["tier"]), "via": via}
			continue
		model.far.erase(place)
		model.beyond.erase(place)
		runs[place] = id
		for i in people.size():
			if not whys[i].is_empty():
				model.crew[i]["far"][place] = _why_far([whys[i]])
		var s := c.site(id)
		var gives: Array[String] = []
		if id != HQ:
			gives.assign(["place", "level"])
			var brings: Array = BRINGS.get(String(model.sites[place]["kind"]), []) if _rules.old_raid_out else []  # else what it gave the old raid
			model.sites[place]["gives"] = LESS_HEAT if bool(s["heatObj"]) and String(s["state"]) == "open" else HACK if s["hack"] != null else String(s["kind"]) if brings.is_empty() else String(brings[0])
			model.sites[place]["note"] = "" if brings.is_empty() or model.sites[place]["gives"] != brings[0] or _had(String(model.sites[place]["kind"])) else String(brings[1])
			if model.sites[place]["gives"] == HACK and c.hacks.is_empty():
				model.sites[place]["note"] = HACK_SAYS % _rules.K.lv("hacksNeeded")
		var hit := raid_to(place, who)
		model.free[place] = {"tier": int(s["tier"]), "heat": heat_of(place, who), "gives": gives, "raid": {} if hit == CityViewModel.NOWHERE else {"to": hit, "way": PackedVector2Array()}}  # by which way is not known before the rules have found it
		var power := CityAnswer.abilities().find_custom(func(a: Dictionary) -> bool: return a["site"] == id)
		if power >= 0:
			gives.append("boss")
			model.free[place]["power"] = power


## The place somebody has to stand at to go to campaign site `id` (the rules' own neighbours; of several the first by id): one of ours, else one that was ours
## and has to be won back first. NOWHERE: none.
func _via(id: String) -> int:
	var lost: Array = _rules.c.sites.filter(func(s: Dictionary) -> bool: return String(s["state"]) == "taken").map(func(s: Dictionary) -> String: return String(s["id"]))
	IdSort.sort_ids(lost)
	for from: String in _rules.claimed_ids() + [HQ] + lost:
		if _rules.nbr_ids(from).has(id):
			return post_of(from)
	return CityViewModel.NOWHERE


## A place of this kind is ours, or was.
func _had(kind: String) -> bool:
	return _rules.c.sites.any(func(s: Dictionary) -> bool:
		var at := place_of(String(s["id"])).x
		return at != CityViewModel.THEIRS and model.sites.has(at) and String(model.sites[at]["kind"]) == kind and int(s["claimedAt"] if s.get("claimedAt") != null else 0) > 0)


## The rules' refusals `whys` in few words: from where it is too far.
func _why_far(whys: Array[Dictionary]) -> String:
	var posts: Array[int] = []
	for w in whys:
		var at := post_of(String(w.get("from", HQ)))
		if String(w.get("rule", "")) == "disabled_site":
			return TAKEN_POST % name_of(at)
		if not at in posts:
			posts.append(at)
	IdSort.sort_ids(posts)
	return TOO_FAR % AND.join(posts.map(name_of))


func _line(to: int, way: Callable) -> Dictionary:
	var from: Vector2 = model.sites[CityViewModel.THEIRS]["at"]
	var at: Vector2 = model.sites[to]["at"]
	return {"to": to, "way": way.call(from, at) if way.is_valid() else PackedVector2Array([from, at])}
