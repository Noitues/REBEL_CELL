class_name RaidAssist
extends RefCounted
## SY30 (prototype G3, ENGINE_ORDER AG 1, 2, 4, 5; raid lever assist2, set by the campaign): the class bench assists of a raid. `d.asB` =
## [{oid, cs, cls, rid}] (BenchAssist.raid_bench: the crew that is not in the raid and not away on a netrun), `d.asU` = {oid: 1} (once per
## raid state = one stop of a route; a rewind restores it), `d.asq` = the orders of this round (the resolver reads them; cleared when the
## round ends), `d.asOff` = BANKER's credits off the next buy. An assist is used only while planning a round, free (no credits, no
## action). SAPPER: a MINE device on a road node (the bought mine's own checks and burst); HACKER: every unit on the node is jammed in
## ticks 1 to asJam of the next round; GUNNER: one shot of asShot at tick 0 of the next round at a unit in sight (KINETIC, armor and
## shield apply); FIXER: a barricade device to its full hp. Riders (the holder's bench major): MENDER +asMend hp on the weakest barricade,
## BANKER asBank off the next buy, FAST LEARNER one more tick-1 action for the first fielded operative with a shooting weapon.
## Page names: asBR, asInfoR, asWhyNoR, asMineWhy, asSees, asTargetsR, asRaid.

const WHY_NONE := ""
const WHY_NO_SUCH := "no_such_assist"
const WHY_OVER := "raid_over"
const WHY_PHASE := "only_planning"
const WHY_USED := "already_used"
const WHY_NO_TARGET := "no_legal_target"
const DEV_MINE := "MINE"
const DEV_BARRICADE := "BARRICADE"
const SRC_ASSIST := "assist"
const ORDER_JAM := "jam"
const ORDER_SHOT := "shot"
const ORDER_ACT := "act"


## Page `asBR`: the bench of this raid (empty while the lever is off).
static func bench(s: BRaidState) -> Array:
	return s.d.get("asB", []) if s.lv.assist2 != 0 else []


## Page `asInfoR`: the bench row of operative `oid`, {} when it is not on this raid's bench.
static func info(s: BRaidState, oid: int) -> Dictionary:
	for a in bench(s):
		if int((a as Dictionary)["oid"]) == oid:
			return a
	return {}


## True once this bench operative used its assist in this raid state.
static func used(s: BRaidState, oid: int) -> bool:
	return int((s.d.get("asU", {}) as Dictionary).get(str(oid), 0)) >= 1


## Page `asWhyNoR`: why this assist cannot be used now (WHY_*), "" = it can (a target may still be missing: why).
static func why_no(s: BRaidState, a: Dictionary) -> String:
	if a.is_empty():
		return WHY_NO_SUCH
	if s.d.get("result") != null:
		return WHY_OVER
	if String(s.d.get("phase", "")) != RaidSetup.PHASE_PLAN:
		return WHY_PHASE
	if used(s, int(a["oid"])):
		return WHY_USED
	return WHY_NONE


## Page `asRaidWhy`: the reason this bench operative cannot help now, "" = it can (a refusal, or no legal target).
static func why(s: BRaidState, k: RaidContent, a: Dictionary) -> String:
	var w: String = why_no(s, a)
	if w != "":
		return w
	return WHY_NONE if not targets(s, k, int(a["oid"])).is_empty() else WHY_NO_TARGET


## Page `asBarMax`: the full hp of a barricade device.
static func bar_max(s: BRaidState, k: RaidContent) -> int:
	return RaidPlacement.dev_hp0(s, k, DEV_BARRICADE)


## Page `asMineWhy`: why a mine cannot go on cell `c` (null = it can), asked with a throwaway inventory entry.
static func mine_why(s: BRaidState, k: RaidContent, c: int) -> Variant:
	var id: int = int(s.d["did"])
	var inv: Array = s.d["dinv"]
	inv.append({"id": id, "k": DEV_MINE})
	var w: Variant = RaidPlacement.why_dev(s, k, id, c)
	inv.pop_back()
	return w


## Page `reachOfOp`: the longest reach of an operative's shooting or jamming acts (a wall act: wallReach).
static func reach_of_op(s: BRaidState, A: RaidActs, F: Array, T: Dictionary, o: Dictionary) -> int:
	var r: int = 0
	for x in A.op_calc(o, F, T)["list"]:
		if int(x.get("shots", 0)) > 0 or int(x.get("jam", 0)) > 0:
			r = maxi(r, int(x["rng"]))
		elif int(x.get("wall", 0)) > 0:
			r = maxi(r, s.lv.wall_reach)
	return r


## Page `reachShape`: the shape of the longest-ranged shooting or jamming act ("" = none / the grid's own).
static func reach_shape(A: RaidActs, F: Array, T: Dictionary, o: Dictionary) -> String:
	var r: int = -1
	var sh: String = ""
	for x in A.op_calc(o, F, T)["list"]:
		if (int(x.get("shots", 0)) > 0 or int(x.get("jam", 0)) > 0) and int(x["rng"]) > r:
			r = int(x["rng"])
			sh = RaidRoundResolver._shape(x)
	return sh


## The reach of every fielded operative, [{cells, r, sh}] (cells = its beacon and, with the dock rule, its sockets): what `sees` reads.
static func sight(s: BRaidState, k: RaidContent) -> Array:
	var A := RaidActs.make(s, k)
	var F: Array = A.fielded()
	var T: Dictionary = A.team_of(F)
	var out: Array = []
	for o in F:
		var cs: Array = [int(o["spot"])]
		if RaidDock.on(s):
			cs.append_array(RaidDock.sockets_of(s, o))
		out.append({"cells": cs, "r": reach_of_op(s, A, F, T, o), "sh": reach_shape(A, F, T, o)})
	return out


## Page `asSees`: unit `u` stands within reach of a fielded operative (`sg` = `sight(s, k)`); a STEALTH unit is never in sight while the
## behavior rules are on.
static func sees(s: BRaidState, k: RaidContent, u: Dictionary, sg: Array = []) -> bool:
	var g: RaidGrid = s.grid
	if s.lv.r_behavior != 0 and (k.units[String(u["k"])] as BUnitData).stealth != 0:
		return false
	var uc: int = g.paths[int(u["lane"]) - 1].cells[int(u["pos"])]
	for e in (sg if not sg.is_empty() else sight(s, k)):
		for c in e["cells"]:
			if g.in_shape(int(c), uc, int(e["r"]), String(e["sh"])):
				return true
	return false


## Page `asTargetsR`: the targets of this assist now, [{t, tx}] (t = a node, a unit id or a device id, as in the move assist:OID@t).
static func targets(s: BRaidState, k: RaidContent, oid: int) -> Array:
	var out: Array = []
	var a: Dictionary = info(s, oid)
	if a.is_empty() or why_no(s, a) != WHY_NONE:
		return out
	var g: RaidGrid = s.grid
	match String(a["cls"]):
		BenchAssist.CLS_SAPPER:
			for cl in g.cells:
				if cl.road and mine_why(s, k, cl.id) == null:
					out.append({"t": cl.id, "tx": RaidLayout.cell_name(cl.id, g.w)})
		BenchAssist.CLS_HACKER:
			var seen: Dictionary = {}
			for p in g.np:
				var c: int = int(g.paths[p].cells[int(s.d["lf"][p])])
				if not seen.has(c):
					seen[c] = true
					out.append({"t": c, "tx": RaidLayout.cell_name(c, g.w)})
			out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return int(x["t"]) < int(y["t"]))
		BenchAssist.CLS_GUNNER:
			var corp: Array = (s.d["corp"] as Array).duplicate()
			corp.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return int(x["id"]) < int(y["id"]))
			var sg: Array = sight(s, k)
			for u in corp:
				if sees(s, k, u, sg):
					var uc: int = g.paths[int(u["lane"]) - 1].cells[int(u["pos"])]
					out.append({"t": int(u["id"]), "tx": "%s #%d at %s" % [(k.units[String(u["k"])] as BUnitData).display_name, int(u["id"]), RaidLayout.cell_name(uc, g.w)]})
		_:
			var dv: Array = (s.d["dev"] as Array).duplicate()
			dv.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return int(x["id"]) < int(y["id"]))
			var mx: int = bar_max(s, k)
			for d in dv:
				if String(d["k"]) == DEV_BARRICADE and int(d["hp"]) > 0 and int(d["hp"]) < mx:
					out.append({"t": int(d["id"]), "tx": "Barricade at %s (%d/%d hp)" % [RaidLayout.cell_name(int(d["cell"]), g.w), int(d["hp"]), mx]})
	return out


## Page `asRaid(s, oid, t)`: uses the assist of bench operative `oid` on target `t`. {"ok": true}, or the refusal.
static func apply(s: BRaidState, k: RaidContent, oid: int, t: int) -> Dictionary:
	var a: Dictionary = info(s, oid)
	var w: String = why_no(s, a)
	if w == "":
		var legal: bool = false
		for x in targets(s, k, oid):
			if int(x["t"]) == t:
				legal = true
		if not legal:
			w = WHY_NO_TARGET
	if w != "":
		return {"ok": false, "why": w}
	var lv: BRaidConfigData = s.lv
	var au: Dictionary = s.d.get("asU", {})
	au[str(oid)] = 1
	s.d["asU"] = au
	var q: Array = s.d.get("asq", [])
	s.d["asq"] = q
	match String(a["cls"]):
		BenchAssist.CLS_SAPPER:
			var id: int = int(s.d["did"])
			s.d["did"] = id + 1
			(s.d["dinv"] as Array).append({"id": id, "k": DEV_MINE, "src": SRC_ASSIST})
			RaidPlacement.place_dev(s, k, id, t)
		BenchAssist.CLS_HACKER:
			q.append({"k": ORDER_JAM, "cell": t, "cs": a["cs"]})
		BenchAssist.CLS_GUNNER:
			q.append({"k": ORDER_SHOT, "uid": t, "cs": a["cs"]})
		_:
			for d in s.d["dev"]:
				if int(d["id"]) == t:
					d["hp"] = bar_max(s, k)
	var riders: Array = a.get("rid", [])
	if riders.has(BenchAssist.RIDER_MENDER):
		var mx: int = bar_max(s, k)
		var best: Variant = null
		for d in s.d["dev"]:
			if String(d["k"]) == DEV_BARRICADE and int(d["hp"]) > 0 and int(d["hp"]) < mx:
				if best == null or int(d["hp"]) < int(best["hp"]) or (int(d["hp"]) == int(best["hp"]) and int(d["id"]) < int(best["id"])):
					best = d
		if best != null:
			best["hp"] = mini(mx, int(best["hp"]) + lv.as_mend)
	if riders.has(BenchAssist.RIDER_BANK):
		s.d["asOff"] = lv.as_bank
	if riders.has(BenchAssist.RIDER_LEARN):
		q.append({"k": ORDER_ACT, "n": lv.as_act})
	return {"ok": true}


## The credits BANKER's rider takes off the next weapon, device or mod buy (0 = none).
static func price_off(s: BRaidState) -> int:
	return int(s.d.get("asOff", 0))


## A buy used the rider up (page `s.asOff=0` in buy, buyDev, buyMod).
static func spend_off(s: BRaidState) -> void:
	if s.d.has("asOff"):  # a raid that never had the rider keeps its record as it was
		s.d["asOff"] = 0
