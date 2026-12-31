class_name CityAnswer
extends RefCounted
## What the city answers when a run is over, told by the campaign that is played (`BCampaignSession`): it keeps the city as it stood when somebody went,
## and makes the `CityTurn` once the campaign shows the city again. It works out no rule and changes nothing; what a player picks goes out in the rules'
## own move words from the page that is opened (`asks`).

## The pages a waiting choice opens, both the game's own: a person's talents, and `/root` at our HQ.
const TALENTS := &"talents"
const ROOT := &"root"
const BOSSES := "res://content/fourwedge/fw_boss.tres"
const BOSS := "autoclave"

## The run: its campaign site and its operative (their id in the rules).
var id := ""
var op := 0
var before: CityCampaign
## The safety net was still there when they went.
var net := false
var _rules: BCampaignSession


## Somebody goes to campaign site `p_id`: asked before the rules are told, so that the way's own Heat is news too. Without a site it is the run that is open
## already (a resumed game): then the Heat since the save is what is told.
static func leaving(rules: BCampaignSession, places: Dictionary, way: Callable = Callable(), p_id: String = "", p_op: int = 0) -> CityAnswer:
	var out := CityAnswer.new()
	out._rules = rules
	out.id = p_id if p_id != "" else String(rules.c.district.get("site", ""))
	out.op = p_op if p_id != "" else (rules.c.street.op if rules.c.street != null else 0)
	out.before = city(rules, places, way)
	out.net = rules.c.safety_net
	return out


## The city as the rules stand now, with what only the answers need: the tier that is open, the boss's abilities, what waits at our HQ, a raid that is
## drawn but waits for the question where the runner stays.
static func city(rules: BCampaignSession, places: Dictionary, way: Callable = Callable()) -> CityCampaign:
	var out := CityCampaign.of(rules, places, way)
	var c := rules.c
	for s in c.sites:
		if String(s["id"]) != BCampaignState.HQ and rules.site_state(s) != "locked":
			out.model.tier = maxi(out.model.tier, int(s["tier"]))
	out.model.choices = c.doc_q + c.mend_q + (0 if c.doc_offer.is_empty() else 1)
	out.model.powers.clear()
	for a in abilities():
		out.model.powers.append(String(c.site(a["site"]).get("state", "")) != "claimed")
	if out.model.raid.is_empty() and not c.raid_q.is_empty() and c.street == null:
		var hit: Variant = rules.raid.route_for(c.raid_q[0]).get("sr")
		out.model.raid = out._line(CityCampaign.post_of(String(hit["target"])) if hit is Dictionary else CityViewModel.HOME, way)
	return out


## The boss's abilities in the rules' own order (the lowest length of the Core first): [{name, site: whose fall switches it off}].
static func abilities() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var boss: Dictionary = (load(BOSSES) as FwBossData).bosses[BOSS]
	for key in boss["abilities"]:
		out.append({"name": String(boss["names"][key]), "site": String((boss["sites"] as Dictionary).find_key(key))})
	return out


## Whether the campaign shows the city again, so that it can be told. The reward of the run comes first; a lost campaign has its own end.
func ready() -> bool:
	return _rules.c.street == null and _rules.c.screen in [BCampaignState.SCREEN_MAP, BCampaignState.SCREEN_BRIEF]


## The run as the city tells it. A run that took nothing and lost nobody has no place: only its news are told.
func turn(places: Dictionary, way: Callable = Callable()) -> CityTurn:
	var c := _rules.c
	var after := city(_rules, places, way)
	var was := before.model
	var runner := before.people.find(op)
	var lost := c.op(op) == null and c.lost_ops.has(_name_of(runner))
	var won := not lost and id != BCampaignState.HQ and String(c.site(id).get("state", "")) == "claimed"
	var caught := net and not c.safety_net and not lost and not won  # they lost and came home alive
	var site := CityCampaign.place_of(id).x if won or lost or caught else CityViewModel.NOWHERE
	_line_up(after, runner, lost)
	if won:
		if int(c.adv.get("op", 0)) == op:  # they stand at the place until it is said where they stay
			after.model.crew[after.people.find(op)]["site"] = site
			after.model.crew[after.people.find(op)]["asked"] = true
	return CityTurn.of(site, before.people.find(op), lost, was, after.model, caught)


## What a press on `place` asks for, in the order it waits: [{page, op (TALENTS only), why: the rules' refusal, {} when it can be picked now}]. Our HQ is
## `/root`; at any place it is the talents of who stands there.
static func asks(rules: BCampaignSession, place: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var c := rules.c
	if place == CityViewModel.HOME and (not c.doc_offer.is_empty() or c.mend_q > 0):
		out.append({"page": ROOT, "op": 0, "why": _refused(rules, BCampaignSession.DOC_SCREENS)})
	for o in c.crew:
		if not o.offers.is_empty() and CityCampaign.post_of(c.station_of(o.id)) == place:
			out.append({"page": TALENTS, "op": o.id, "why": _refused(rules, [BCampaignState.SCREEN_AFTER])})
	return out


static func _refused(rules: BCampaignSession, screens: Array[String]) -> Dictionary:
	return {} if rules.c.screen in screens else {"ok": false, "why": BCampaignSession.WHY_SCREEN, "screen": rules.c.screen}


func _name_of(runner: int) -> String:
	for cs in _rules.c.lost_ops:
		if runner >= 0 and cs.to_upper() == String(before.model.crew[runner]["sign"]):
			return cs
	return ""


## The view knows people by their place in the crew: whoever went stays at theirs in both pictures, and who was sold at the run's reward is in neither.
func _line_up(after: CityCampaign, runner: int, lost: bool) -> void:
	for i in range(before.people.size() - 1, -1, -1):
		if i != runner and not before.people[i] in after.people:
			before.model.crew.remove_at(i)
			before.people.remove_at(i)
	var at := before.people.find(op)
	if at >= 0 and not op in after.people:
		var gone: Dictionary = before.model.crew[at].duplicate()
		gone["lost"] = lost
		after.model.crew.insert(at, gone)
		after.people.insert(at, op)


## Whether this is a run of campaign `rules`.
func of_campaign(rules: BCampaignSession) -> bool:
	return _rules == rules
