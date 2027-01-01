class_name BCampaignMerge
extends RefCounted
## Prototype v46 (designer 2026-11-16, campaign lever mergeAnytime; 0 = v45, merges only in raid setup): weapon merges
## on the city map. The raid-setup rule itself (`RaidPlan.merge_plan`: mergeN copies of one weapon at one star, a starter
## counts and survives, else the lowest-id equipped copy, else the lowest id; the star-4 fee) runs on a stand-in raid
## state of one operative's weapons, ordered as at raid start: equipped locker entries, starters, spare locker entries,
## the shared carry, the bought weapon last (page lkState). A carry copy is never the survivor. Mods: the survivor keeps
## its own, else takes the first consumed one; the rest are lost (the city has no mod bag). Moves: `lmerge:OPID:KEY:STAR`
## and the armory's buy-and-merge `arm:w:STATION:I@OPID:m` (BCampaignArmory). Slice SY6.

const WHY_MERGE := "merge_refused"
const WHY_CREDITS := "not_enough_credits"
## Page stand-in weapon sources (`src.t`): l = a locker entry, s = a starter, c = the shared carry, x = the bought one.
const SRC_LOCKER := "l"
const SRC_STARTER := "s"
const SRC_CARRY := "c"
const SRC_BOUGHT := "x"
## Page lkMoves: the stars a merge can start from (the result is one higher; starMax caps it in why()).
const FROM_STARS: Array[int] = [1, 2, 3]

var _w: WeakRef = null
var g: BCampaignSession:
	get:
		return _w.get_ref() as BCampaignSession


static func make(p_g: BCampaignSession) -> BCampaignMerge:
	var m := BCampaignMerge.new()
	m._w = weakref(p_g)
	return m


## The rule is on (campaign lever mergeAnytime).
func on() -> bool:
	return g.K.lv("mergeAnytime") != 0 and not g.old_raid_out


## Page `wkey(q)`: a weapon key from a key, its upper case, or its key / name without spaces, dashes and case.
func wkey(q: String) -> String:
	var x: String = q.strip_edges()
	var W: Dictionary = g.RK.weapons
	if W.has(x):
		return x
	if W.has(x.to_upper()):
		return x.to_upper()
	var nz := func(v: String) -> String:
		return v.replace(" ", "").replace("_", "").replace("-", "").replace("\t", "").to_lower()
	for k in g.RK.rules.weapon_order:
		if nz.call(String(k)) == nz.call(x) or nz.call((W[k] as BWeaponData).display_name) == nz.call(x):
			return String(k)
	return x


## Page `lkState(C, op, extra)`: the stand-in raid state (levers with the workshop's, the campaign kit) holding the
## operative's weapons in raid-start order, each with its source.
func stand_in(o: BOperativeState, extra: String) -> BRaidState:
	var s: BRaidState = g.armory._stub(0)
	var W: Array = []
	var id: int = 1
	for i in o.keep.size():
		var e: Dictionary = o.keep[i]
		if _lk(e) and int(e.get("eq", 1)) != 0:
			W.append({"id": id, "k": e["k"], "st": e["st"], "mod": _mod(e.get("mod")), "hold": o.id, "src": {"t": SRC_LOCKER, "i": i}})
			id += 1
	var sst: Array = o.sst if o.sst is Array else []
	var smod: Array = o.smod if o.smod is Array else []
	for i in o.starters.size():
		var st0: int = int(sst[i]) if i < sst.size() and sst[i] != null and int(sst[i]) != 0 else 1
		W.append({"id": id, "k": o.starters[i], "st": maxi(1, mini(s.lv.star_max, st0)), "mod": _mod(smod[i] if i < smod.size() else null),
			"hold": o.id, "own": o.id, "src": {"t": SRC_STARTER, "i": i}})
		id += 1
	for i in o.keep.size():
		var e: Dictionary = o.keep[i]
		if _lk(e) and int(e.get("eq", 1)) == 0:
			W.append({"id": id, "k": e["k"], "st": e["st"], "mod": _mod(e.get("mod")), "hold": null, "src": {"t": SRC_LOCKER, "i": i}})
			id += 1
	for i in g.c.carry.size():
		var w: Dictionary = g.c.carry[i]
		W.append({"id": id, "k": w["k"], "st": w["st"], "mod": null, "hold": null, "src": {"t": SRC_CARRY, "i": i}})
		id += 1
	if extra != "":
		W.append({"id": id, "k": extra, "st": 1, "mod": null, "hold": null, "src": {"t": SRC_BOUGHT}})
	s.d["wpns"] = W
	return s


static func _lk(e: Dictionary) -> bool:
	return e.get(BCampaignRaid.F_LK) != null and int(e[BCampaignRaid.F_LK]) != 0


static func _mod(v: Variant) -> Variant:
	return v if v != null and String(v) != "" else null


## Page `lkFee(C, st)`: the star-4 fee (s4Fee with the workshop's levers) when the merge result is star 4.
func fee(st: int) -> int:
	return RaidPlan.merge_fee(g.armory._stub(0), st)


## Page `lkPlan(C, op, k, st, extra)`: the raid-setup merge plan on the stand-in state; null when none or when the
## survivor would be a carry copy.
func plan(o: BOperativeState, k: String, st: int, extra: String) -> Variant:
	var s: BRaidState = stand_in(o, extra)
	var p: Variant = RaidPlan.merge_plan(s, g.RK, k, st)
	if p == null or String(p["keep"]["src"]["t"]) == SRC_CARRY:
		return null
	return p


## Page `lkWhy(C, opId, k, st, extra)`: {} = the locker merge is legal, else the refusal (code, rule and the words).
func why(op_id: int, k: String, st: int, extra: String = "") -> Dictionary:
	var C: BCampaignState = g.c
	if not on():
		return _no("off", "Merging in the city is off (mergeAnytime 0).")
	if C.screen != BCampaignState.SCREEN_MAP or not C.adv.is_empty():
		return _no("closed", "Locker merges are open on the city map, outside a netrun and outside a raid.")
	var o: BOperativeState = C.op(op_id)
	if o == null:
		return _no("no_op", "No operative with that number.")
	if not g.RK.weapons.has(k):
		return _no("no_weapon", "No such weapon.")
	var s: BRaidState = stand_in(o, extra)
	if st < 1 or st >= s.lv.star_max:
		return _no("top_star", "Already at the top star (★%d)." % s.lv.star_max)
	if plan(o, k, st, extra) == null:
		var have: int = 0
		for w in s.d["wpns"]:
			if String(w["k"]) == k and int(w["st"]) == st:
				have += 1
		return _no("no_match", "Not enough copies: %d of %d at ★%d (a starter counts and stays)." % [have, RaidPlan.merge_n(s, g.RK), st],
			{"have": have, "need": RaidPlan.merge_n(s, g.RK)})
	var f: int = fee(st)
	if C.credits < f:
		return {"ok": false, "why": WHY_CREDITS, "need": f, "have": C.credits, "text": "Not enough credits: the merge to ★%d costs %dc." % [st + 1, f]}
	return {}


func _no(rule: String, text: String, extra: Dictionary = {}) -> Dictionary:
	var r: Dictionary = {"ok": false, "why": WHY_MERGE, "rule": rule, "text": text}
	r.merge(extra)
	return r


## Page `lkApply(C, op, k, st, extra)`: applies a legal merge (the fee; the survivor one star up with its mod, else the
## first consumed mod; the consumed locker entries and carry copies removed; the bought extra dropped).
func apply(o: BOperativeState, k: String, st: int, extra: String) -> void:
	var p: Dictionary = plan(o, k, st, extra)
	g.c.credits -= fee(st)
	var kp: Dictionary = p["keep"]
	var gone: Array = (p["gone"] as Array).duplicate()
	gone.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))
	var mod: Variant = kp.get("mod")
	if mod == null:
		for w in gone:
			if w.get("mod") != null:
				mod = w["mod"]
				break
	var src: Dictionary = kp["src"]
	if String(src["t"]) == SRC_STARTER:
		var i: int = int(src["i"])
		var sst: Array = (o.sst as Array).duplicate() if o.sst is Array else []
		if sst.size() <= i:
			sst.resize(i + 1)
		sst[i] = st + 1
		o.sst = sst
		var smod: Array = (o.smod as Array) if o.smod is Array else []
		if mod != null and (i >= smod.size() or _mod(smod[i]) == null):
			smod = smod.duplicate()
			if smod.size() <= i:
				smod.resize(i + 1)
			smod[i] = mod
			o.smod = smod
	else:
		var e: Dictionary = o.keep[int(src["i"])]
		e["st"] = st + 1
		e["mod"] = mod
	var dl: Array[int] = []
	var dc: Array[int] = []
	for w in gone:
		match String(w["src"]["t"]):
			SRC_LOCKER:
				dl.append(int(w["src"]["i"]))
			SRC_CARRY:
				dc.append(int(w["src"]["i"]))
	IdSort.sort_ids(dl)
	dl.reverse()
	for i in dl:
		o.keep.remove_at(i)
	IdSort.sort_ids(dc)
	dc.reverse()
	for i in dc:
		g.c.carry.remove_at(i)


## Parses `OPID:KEY:STAR` (page /^(\d+):([^:]+):(\d)$/); {} = not a locker merge id.
static func parse(b: String) -> Dictionary:
	var m := RegEx.create_from_string("^(\\d+):([^:]+):(\\d)$").search(b)
	if m == null:
		return {}
	return {"op": int(m.get_string(1)), "k": m.get_string(2), "st": int(m.get_string(3))}


## Page `lkMove(C, b)`: the move `lmerge:OPID:KEY:STAR`.
func move(b: String) -> Dictionary:
	var m: Dictionary = parse(b)
	if m.is_empty():
		return _no("not_an_id", "Not a locker merge id: lmerge:OPID:KEY:STAR.")
	var k: String = wkey(String(m["k"]))
	var w: Dictionary = why(int(m["op"]), k, int(m["st"]))
	if not w.is_empty():
		return w
	apply(g.c.op(int(m["op"])), k, int(m["st"]), "")
	return g._ok()


## Page `lkMoves(C)`: every legal locker merge id, by operative id, weapon order, star.
func moves() -> Array[String]:
	var M: Array[String] = []
	var C: BCampaignState = g.c
	if not on() or C.screen != BCampaignState.SCREEN_MAP or not C.adv.is_empty():
		return M
	var ids: Array[int] = []
	for o in C.crew:
		ids.append((o as BOperativeState).id)
	IdSort.sort_ids(ids)
	for id in ids:
		for k in g.RK.rules.weapon_order:
			for st in FROM_STARS:
				if why(id, String(k), st).is_empty():
					M.append("lmerge:%d:%s:%d" % [id, k, st])
	return M
