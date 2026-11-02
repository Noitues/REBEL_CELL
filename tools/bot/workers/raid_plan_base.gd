class_name RaidPlanWorker
extends BotWorker
## RB1 raid bots: the PLAN beat of the tide raid (and its FORECAST page). Once per raid the profile picks a target placement among
## SolaceTideRules.placements (`pick`, the subclass); then each call returns the ONE listed move that steers the screen towards it
## (put a picked card back, take a wrong sentry back, pick the target's card, stand it on its district, name a wild card, the
## ghost), FORECAST when the placement is the target, then LAUNCH (again when it asks twice). Sentries compare by their
## (type, verb, wild) signature, so the screen's normalization of card ids never loops the steering. The decision is recorded with
## every placement's shallow value (RaidSearch.hold_value: what the PLAN preview shows), the same yardstick for every profile.

## Moves one raid's PLAN may take before the worker gives up (a "loop" finding).
const MAX_STEER := 60

var _flow_id: int = 0
var _target: Dictionary = {}
var _target_key: String = ""
var _steps: int = 0


func screens() -> PackedStringArray:
	return PackedStringArray(["raid_tide"])


## The index of the placement this profile plays. `shallow[i]` is placement i's RaidSearch.hold_value; `keys[i]` its id.
## Returns [index, extra record fields].
func pick(_flow: TideRaidFlow, _ctx: BotContext, _placements: Array, _keys: Array, _shallow: Array) -> Array:
	return [0, {}]


func choose(listing: Dictionary, ctx: BotContext) -> Dictionary:
	var flow := RaidSearch.flow_of(ctx.root)
	if flow == null or (flow.phase != TideRaidFlow.Phase.PLAN and flow.phase != TideRaidFlow.Phase.FORECAST):
		return {}
	if flow.get_instance_id() != _flow_id:
		_flow_id = flow.get_instance_id()
		_target = {}
		_steps = 0
	if _target.is_empty():
		_decide(flow, ctx)
	_steps += 1
	if _steps > MAX_STEER:
		ctx.note("loop", {"beat": "plan", "target": _target_key, "steps": _steps})
		return {}
	var id := ""
	if flow.phase == TideRaidFlow.Phase.FORECAST:
		id = "launch" if _matches(flow) else "back"
	else:
		id = _steer(flow)
	if not listed(listing, id):
		ctx.note("steer_unlisted", {"beat": "plan", "want": id, "target": _target_key, "listed": ids_of(listing)})
		return {}
	return {"id": id}


func _decide(flow: TideRaidFlow, ctx: BotContext) -> void:
	var raid := flow.raid
	var ps := raid.placements()
	var keys: Array = []
	var shallow: Array = []
	for p: Dictionary in ps:
		keys.append(RaidSearch.place_key(p))
		shallow.append(float(RaidSearch.hold_value(raid.ctx, raid.st, p)[0]))
	var got := pick(flow, ctx, ps, keys, shallow)
	var i := int(got[0])
	_target = ps[i]
	_target_key = String(keys[i])
	var rec := {"beat": "plan", "chosen": _target_key, "chosen_value": float(shallow[i]), "options": ps.size(),
		"best_key": String(keys[RaidSearch.best_index(shallow, keys)]), "offered": RaidSearch.offered(keys, shallow)}
	rec.merge(RaidSearch.spread(shallow))
	rec.merge(got[1] as Dictionary, true)
	ctx.record("decision", rec)


## The current placement is the target (by signature per Site, names, ghost).
func _matches(flow: TideRaidFlow) -> bool:
	var cur: Dictionary = flow.raid.place
	if StringName(cur["ghost"]) != StringName(_target["ghost"]):
		return false
	var cs: Dictionary = cur["sentries"]
	var ts: Dictionary = _target["sentries"]
	if cs.size() != ts.size():
		return false
	for s in ts:
		if not _site_ok(flow, s):
			return false
	return true


## The sentry on Site `s` now is the target's (same signature and the same named type).
func _site_ok(flow: TideRaidFlow, s: Variant) -> bool:
	var ctx := flow.raid.ctx
	var cs: Dictionary = flow.raid.place["sentries"]
	var ts: Dictionary = _target["sentries"]
	if not cs.has(s) or not ts.has(s):
		return false
	if RaidSearch.card_sig(ctx, String(cs[s])) != RaidSearch.card_sig(ctx, String(ts[s])):
		return false
	var cn: Dictionary = flow.raid.place.get("names", {})
	var tn: Dictionary = _target.get("names", {})
	return String(cn.get(cs[s], "")) == String(tn.get(ts[s], ""))


## The next move towards the target on PLAN.
func _steer(flow: TideRaidFlow) -> String:
	var ctx := flow.raid.ctx
	var sel := flow.sel_card
	var ts: Dictionary = _target["sentries"]
	if flow.is_naming():
		var tn: Dictionary = _target.get("names", {})
		var want := String(tn.get(ts.get(flow.naming_site, ""), ""))
		if want == "":
			var ch := flow.name_choices()
			want = ch[0] if not ch.is_empty() else ""
		return "name:%s" % want
	var cur_sites: Array = (flow.raid.place["sentries"] as Dictionary).keys()
	IdSort.sort_ids(cur_sites)
	for s in cur_sites:
		if not _site_ok(flow, s):
			return "card:%s" % sel if sel != "" else "unplace:%s" % s
	var want_sites: Array = ts.keys()
	IdSort.sort_ids(want_sites)
	for s in want_sites:
		if (flow.raid.place["sentries"] as Dictionary).has(s):
			continue
		var sig := RaidSearch.card_sig(ctx, String(ts[s]))
		if sel != "":
			return "place:%s" % s if RaidSearch.card_sig(ctx, sel) == sig else "card:%s" % sel
		var free: Array = []
		for c: Dictionary in flow.hand_cards():
			if String(c["site"]) == "" and RaidSearch.card_sig(ctx, String(c["id"])) == sig:
				free.append(String(c["id"]))
		IdSort.sort_ids(free)
		return "card:%s" % free[0] if not free.is_empty() else "card:?"
	if sel != "":
		return "card:%s" % sel
	if StringName(flow.raid.place["ghost"]) != StringName(_target["ghost"]):
		return "ghost"
	return "forecast"
