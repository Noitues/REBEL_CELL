class_name TalentWheel2
extends RefCounted
## SY28 (prototype G1 + G1b, campaign lever wheel2 1; ENGINE_ORDER sections AC and AD): the talent wheel as ruled. A wheel2 wheel is
## {core, seg[9], w2: 1}: the core is the SIGNATURE, cells 0-2 are MAJOR slots (the thick ring), 3-8 MINOR slots (the two thin rings);
## nothing depends on where a sticker sits (no adjacency, no chain seam). A level-up offers the class's signatures while the core is
## empty, else sheets of 1 MAJOR + 2 MINORs. The stickers live in BTalentWheelConfigData.w2_talents. Pure functions on the raid record
## `o` ({cls, tal, wheel, offers, deck, holster}); the raid stream draws through RaidRolls.rnd. At wheel2 0 nothing here is called.

const KIND_SIGNATURE := "SIGNATURE"
const KIND_MAJOR := "MAJOR"
const KIND_MINOR := "MINOR"
const MODE_NETRUN := "netrun"
const MODE_RAID := "raid"
## The two MINORs that feed the CORE signature (EXTRA MAG: its number +1; LONG ARM: its reach +1).
const EXTRA_MAG := "SHOT"
const LONG_ARM := "REACH"
## SY28d: the SECOND HOLSTER major (the move holster:OPID:KEY).
const HOLSTER := "HOLSTER"
## Signatures whose netrun form hits a corp wedge: the tag minors (STAR POWER, TRACER, ACID, SPIKE) act only under one of these cores.
const HITTING_CORES: Array[String] = ["CQB", "SHRAPNEL", "W_WRECK", "STATIC", "SWARMTAC", "RANGEFINDER", "VETHANDS"]


static func cfg() -> BTalentWheelConfigData:
	return BTalentWheelConfigData.shipped()


## The wheel2 sticker row of `id` ({} = not a wheel2 sticker).
static func row(id: String) -> Dictionary:
	return cfg().w2_talents.get(id, {})


## The kind of sticker `id` ("" = not a wheel2 sticker).
static func kind_of(id: String) -> String:
	return String(row(id).get("kind", ""))


## The signature a CROSS-TRAINED flavor holds ("" = not one).
static func cross_of(id: String) -> String:
	var r: Dictionary = row(id)
	return String(r.get("cross_of", "")) if String(r.get("kind", "")) != KIND_SIGNATURE else ""


## True when `w` is a wheel2 wheel.
static func is_w2(w: Variant) -> bool:
	return w is Dictionary and int((w as Dictionary).get("w2", 0)) == 1


## An empty wheel2 wheel.
static func empty() -> Dictionary:
	var seg: Array = []
	seg.resize(cfg().segments())
	seg.fill("")
	return {"core": "", "seg": seg, "w2": 1}


## Page `wAdopt(tal, true)`: a wheel2 wheel holding `tal` in cell order (an operative that reaches its first level-up with talents and no wheel).
static func adopt(tal: Array) -> Dictionary:
	var w: Dictionary = empty()
	var seg: Array = w["seg"]
	for i in mini(tal.size(), seg.size()):
		seg[i] = String(tal[i])
	return w


## How many stickers `id` the wheel's cells hold.
static func count(w: Dictionary, id: String) -> int:
	var n: int = 0
	for x in w.get("seg", []):
		if String(x) == id:
			n += 1
	return n


## The free cells of `cells` on `w`, in order.
static func free_cells(w: Dictionary, cells: PackedInt32Array) -> Array[int]:
	var out: Array[int] = []
	for c in cells:
		if String((w["seg"] as Array)[c]) == "":
			out.append(c)
	return out


## The signature `id` is held at all (the core, or a CROSS-TRAINED flavor on a cell).
static func has(o: Dictionary, id: String) -> bool:
	var w: Variant = o.get("wheel")
	if not is_w2(w):
		return false
	if String(w["core"]) == id:
		return true
	for x in w["seg"]:
		if String(x) != "" and cross_of(String(x)) == id:
			return true
	return false


## The effective number of signature `id` in `mode` (page g1SigN): 0 = not held; the CORE = base + EXTRA MAG stickers; a CROSS-TRAINED
## signature = half the base rounded up, at least 1 when the base is above 0 (EXTRA MAG does not feed it).
static func sig_n(o: Dictionary, id: String, mode: String) -> int:
	var w: Variant = o.get("wheel")
	if not is_w2(w) or not has(o, id):
		return 0
	var base: int = int((row(id).get("sig_n", {}) as Dictionary).get(mode, 0))
	if String(w["core"]) == id:
		return base + count(w, EXTRA_MAG)
	return maxi(1, ceili(base / 2.0)) if base > 0 else 0


## The reach of signature `id` in `mode` (page g1SigR): 0 = none (not held, or no reach in that mode); the CORE = base + LONG ARM
## stickers; a CROSS-TRAINED signature keeps its base reach.
static func sig_r(o: Dictionary, id: String, mode: String) -> int:
	var w: Variant = o.get("wheel")
	if not is_w2(w) or not has(o, id):
		return 0
	var r: Dictionary = row(id)
	var on: Variant = r.get("sig_reach_applies", true)
	if (on is Dictionary and not bool((on as Dictionary).get(mode, false))) or (on is bool and not bool(on)):
		return 0
	var base: int = int((r.get("sig_reach", {}) as Dictionary).get(mode, 0))
	return base + count(w, LONG_ARM) if String(w["core"]) == id else base


## The sticker ids a class is offered of `kind` (page g1Pool), in id order: not the CROSS-TRAINED flavor of its own signatures.
static func pool(cls: String, kind: String, fw: bool = false) -> Array:
	var out: Array = []
	for id in cfg().w2_talents:
		var r: Dictionary = cfg().w2_talents[id]
		if bool(r.get("fw_only", false)) and not fw:  # FWB34: the four-wedge perks are offered only on the four-wedge street fight
			continue
		if String(r.get("kind", "")) == kind and String(r.get("not_offered_to_class", "")) != cls:
			out.append(String(id))
	IdSort.sort_ids(out)
	return out


## The pool of an offer (page g1PoolFor): the class's signatures; the minors and the majors not owned and not waiting in another offer.
## FWB16 (G6 C, designer 2026-12-08): a sticker the operative already holds is never offered again, a minor included (it used to stack).
## A pool that empties offers nothing (the roll's loops stop, as they always did when the majors ran out).
static func pool_for(o: Dictionary, kind: String, waiting: Dictionary = {}, fw: bool = false) -> Array:
	if kind == KIND_SIGNATURE:
		var sigs: Array = []
		for id in cfg().w2_talents:
			var r: Dictionary = cfg().w2_talents[id]
			if String(r.get("kind", "")) == KIND_SIGNATURE and String(r.get("class_id", "")) == String(o.get("cls", "")):
				sigs.append(String(id))
		IdSort.sort_ids(sigs)
		return sigs
	var tal: Array = o.get("tal", [])
	if kind == KIND_MINOR:
		return pool(String(o.get("cls", "")), KIND_MINOR, fw).filter(func(id: String) -> bool: return not tal.has(id) and not waiting.has(id))
	return pool(String(o.get("cls", "")), KIND_MAJOR, fw).filter(func(id: String) -> bool: return not tal.has(id) and not waiting.has(id))


## Where the next offer goes (page g1Target): -1 = the core (signatures), 0 = a sheet, null = nothing to offer. A sheet is offered while
## free MAJOR slots outnumber the sheets waiting; at sheetFull 1 also when nothing waits (a full wheel still gets its sheet).
static func target(o: Dictionary, sheet_full: int) -> Variant:
	var w: Dictionary = o["wheel"]
	var held: bool = false
	var sheets: int = 0
	for off in o.get("offers", []):
		if (off as Array).is_empty():
			continue
		if bool((off[0] as Dictionary).get("core", false)):
			held = true
		else:
			sheets += 1
	if String(w["core"]) == "":
		return null if held else -1
	if free_cells(w, cfg().major_slots).size() - sheets > 0:
		return 0
	if sheet_full != 0 and sheets == 0:
		return 0
	return null


## The level-up offer (page g1Roll, the raid stream, the old wheel's draw shape): `offer_n` signatures {k, core: true} for an empty
## core, else `offer_n` sheets {k: MAJOR, m: [MINOR x sheet_minors], ring: 0} (MAJORs distinct, MINORs distinct within a sheet).
static func roll(s: BRaidState, o: Dictionary) -> Array:
	var out: Array = []
	var tg: Variant = target(o, s.sheet_full)
	if tg == null:
		return out
	var C := cfg()
	var ofn: int = C.offer_n + trainer(s)  # SY28d (AE): TRAINER, one more option while a stationed operative holds it
	var waiting: Dictionary = {}
	for id in s.talents_out:
		waiting[id] = true
	for off in o.get("offers", []):
		for e in off:
			waiting[String(e["k"])] = true
			for m in e.get("m", []):
				waiting[String(m)] = true  # FWB16: a minor waiting in another offer is not offered again either
	if int(tg) == -1:
		var p: Array = pool_for(o, KIND_SIGNATURE)
		while out.size() < ofn and not p.is_empty():
			var i: int = int(floor(RaidRolls.rnd(s) * p.size()))
			out.append({"k": String(p[i]), "core": true})
			p.remove_at(i)
		return out
	var majors: Array = pool_for(o, KIND_MAJOR, waiting, s.fw_perks)
	var minors: Array = pool_for(o, KIND_MINOR, waiting, s.fw_perks)
	while out.size() < ofn and not majors.is_empty() and minors.size() >= C.sheet_minors:
		var i: int = int(floor(RaidRolls.rnd(s) * majors.size()))
		var e: Dictionary = {"k": String(majors[i]), "m": [], "ring": 0}
		majors.remove_at(i)
		for j in C.sheet_minors:
			var mi: int = int(floor(RaidRolls.rnd(s) * minors.size()))
			(e["m"] as Array).append(String(minors[mi]))
			minors.remove_at(mi)
		out.append(e)
	return out


## The stickers of offer entry `e` in placement order (a signature: itself; a sheet: the MAJOR, then its MINORs).
static func stickers(e: Dictionary) -> Array:
	if bool(e.get("core", false)):
		return [String(e["k"])]
	var out: Array = [String(e["k"])]
	out.append_array(e.get("m", []))
	return out


## The cells a placement names (page g1Placement): "" = the first free slot of each kind (only when the wheel has them); else three
## digits = the cell of the MAJOR (0-2), then of each MINOR (3-8), all different. [] = not a placement.
static func placement(w: Dictionary, place: String) -> Array:
	var C := cfg()
	if place == "":
		var fm: Array[int] = free_cells(w, C.major_slots)
		var fn: Array[int] = free_cells(w, C.minor_slots)
		return [fm[0], fn[0], fn[1]] if fm.size() >= 1 and fn.size() >= 2 else []
	if place.length() != 1 + C.sheet_minors:
		return []
	var out: Array = []
	for j in place.length():
		var ch: String = place[j]
		if not ch.is_valid_int():
			return []
		var c: int = int(ch)
		if (j == 0 and not C.major_slots.has(c)) or (j > 0 and not C.minor_slots.has(c)) or out.has(c):
			return []
		out.append(c)
	return out


## Why placing offer entry `e` with `place` is refused ("" = legal; page g1Why): a signature goes on the empty core; a sheet needs a
## valid placement, and an occupied cell only when stickers can be replaced (`sticker_fixed` 1).
static func why_pick(o: Dictionary, e: Dictionary, place: String, sticker_fixed: int) -> String:
	var w: Dictionary = o["wheel"]
	if bool(e.get("core", false)):
		return "" if place == "" and String(w["core"]) == "" else TalentWheel.WHY_SYNTAX
	var cells: Array = placement(w, place)
	if cells.is_empty():
		return TalentWheel.WHY_SYNTAX
	if sticker_fixed == 0:
		for c in cells:
			if String((w["seg"] as Array)[int(c)]) != "":
				return TalentWheel.WHY_TAKEN
	return ""


## Places offer entry `e` (checked by why_pick): a replaced sticker leaves `tal`, every placed sticker joins it.
static func pick(o: Dictionary, e: Dictionary, place: String) -> void:
	var w: Dictionary = o["wheel"]
	if bool(e.get("core", false)):
		w["core"] = String(e["k"])
		(o["tal"] as Array).append(String(e["k"]))
		return
	var cells: Array = placement(w, place)
	var st: Array = stickers(e)
	for j in st.size():
		var old: String = String((w["seg"] as Array)[int(cells[j])])
		if old != "":
			(o["tal"] as Array).erase(old)
		(w["seg"] as Array)[int(cells[j])] = st[j]
		(o["tal"] as Array).append(st[j])


## The placements a sheet can take (page g1Places): [""] when it fits free slots; else (stickers replaceable) every choice of the
## stickers to replace: MAJOR the free slot or any of 3; MINORs the free slots first, then any pair. [] = none.
static func places(w: Dictionary, sticker_fixed: int) -> Array:
	var C := cfg()
	var fm: Array[int] = free_cells(w, C.major_slots)
	var fn: Array[int] = free_cells(w, C.minor_slots)
	if fm.size() >= 1 and fn.size() >= 2:
		return [""]
	if sticker_fixed == 0:
		return []
	var mj: Array = [fm[0]] if not fm.is_empty() else Array(C.major_slots)
	var pairs: Array = []
	var mins: Array = Array(C.minor_slots)
	if fn.size() >= 2:
		pairs.append([fn[0], fn[1]])
	elif fn.size() == 1:
		for c in mins:
			if c != fn[0]:
				pairs.append([mini(c, fn[0]), maxi(c, fn[0])])
	else:
		for a in mins.size():
			for b in range(a + 1, mins.size()):
				pairs.append([mins[a], mins[b]])
	var out: Array = []
	for m in mj:
		for pr in pairs:
			out.append("%d%d%d" % [m, pr[0], pr[1]])
	return out


## The wheel cannot take a whole sheet (page g1Full): no free MAJOR slot, or fewer free MINOR slots than a sheet holds.
static func full(w: Dictionary) -> bool:
	return free_cells(w, cfg().major_slots).size() < 1 or free_cells(w, cfg().minor_slots).size() < cfg().sheet_minors


## Why the front offer of `o` cannot be discarded ({} = it can; page wSkipOk for a wheel2 wheel): only at sheetFull 1, only a sheet,
## only when the wheel cannot take it whole.
static func why_skip(o: Dictionary, sheet_full: int) -> Dictionary:
	var offers: Array = o.get("offers", [])
	if sheet_full == 0 or offers.is_empty() or (offers[0] as Array).is_empty() or not is_w2(o.get("wheel")):
		return {"why": TalentWheel.WHY_NO_SKIP, "text": "There is no sticker sheet to discard."}
	var e: Dictionary = offers[0][0]
	if bool(e.get("core", false)) or e.get("ring") == null:
		return {"why": TalentWheel.WHY_NO_SKIP, "text": "A signature must be placed."}
	if not full(o["wheel"]):
		return {"why": TalentWheel.WHY_NO_SKIP, "text": "The wheel has room: place the sheet."}
	return {}


## The effect ids the raid engine reads for wheel `w` (page g1Fx): the core, then every sticker once; a sticker whose raid effect
## changed is translated (row raid_effect_ids: [] = none), a CROSS-TRAINED flavor is "H:<signature>".
static func fx(w: Dictionary) -> Array:
	var out: Array = []
	for id in [String(w["core"])] + Array(w["seg"]):
		if String(id) == "":
			continue
		var r: Dictionary = row(String(id))
		if cross_of(String(id)) != "":
			out.append("H:" + cross_of(String(id)))
		elif r.has("raid_effect_ids"):
			out.append_array(r["raid_effect_ids"])
		else:
			out.append(String(id))
	return out


## SY28d (page g1Trainer, AE): the options TRAINER adds to the Resupply, the setup weapon shop and the level-up offer while a stationed
## wheel2 operative holds it (g1TrainerExtra), else 0.
static func trainer(s: BRaidState) -> int:
	for o in s.d["ops"]:
		if o.get("spot") != null and is_w2(o.get("wheel")) and (o["wheel"]["seg"] as Array).has("TRAINER"):
			return s.lv.g1_trainer_extra
	return 0


## The fight numbers of the runner's wheel (page g1NetCfg; `cfg.g1`): {} when the wheel is not wheel2 or holds nothing. Every fight
## hook reads only these numbers. `deck` = the runner's payloads [{k, id}] (SECOND HOLSTER takes `o.holster` when the deck holds it,
## else the first by id); `junk_or_ans` names the payload ids that never count (junk, answers).
static func net_cfg(o: Dictionary, deck: Array = [], junk_or_ans: Dictionary = {}) -> Dictionary:
	var w: Variant = o.get("wheel")
	if not is_w2(w):
		return {}
	var any_held: bool = String(w["core"]) != ""
	for x in w["seg"]:
		any_held = any_held or String(x) != ""
	if not any_held:
		return {}
	var M := MODE_NETRUN
	var core: String = String(w["core"])
	var own := func(id: String) -> bool: return (w["seg"] as Array).has(id)
	var g: Dictionary = {}
	if has(o, "CQB"):
		g["cqb"] = sig_n(o, "CQB", M); g["cqbR"] = sig_r(o, "CQB", M); g["cqbCore"] = core == "CQB"
	if has(o, "SHRAPNEL"):
		g["shrap"] = 2 if core == "SHRAPNEL" else 4; g["shrapAdd"] = sig_n(o, "SHRAPNEL", M); g["shrapR"] = sig_r(o, "SHRAPNEL", M)
		g["shrapCore"] = core == "SHRAPNEL"
	if has(o, "W_WRECK"):
		g["wr"] = sig_n(o, "W_WRECK", M); g["wrCore"] = core == "W_WRECK"
	if has(o, "STATIC"):
		g["stat"] = sig_n(o, "STATIC", M); g["statCore"] = core == "STATIC"
	if has(o, "SWARMTAC"):
		g["swarm"] = sig_n(o, "SWARMTAC", M); g["swarmCore"] = core == "SWARMTAC"
	if has(o, "W_GHOST"):
		g["ghost"] = 1
	g["any"] = core == "RANGEFINDER"
	g["tr"] = (1 if own.call("SCOPE") else 0) + (1 if has(o, "RANGEFINDER") and core != "RANGEFINDER" else 0)
	g["rfCore"] = core == "RANGEFINDER"
	if has(o, "VETHANDS"):
		g["vet"] = sig_n(o, "VETHANDS", M); g["vetCore"] = core == "VETHANDS"
	var dn: int = sig_n(o, "W_DEADSHOT", M) if has(o, "W_DEADSHOT") else 0
	var en: int = 2 if own.call("EXEC") else 0
	g["thr"] = maxi(dn, en) + 1 if dn > 0 and en > 0 else maxi(dn, en)
	if has(o, "OVERSEER"):
		g["ov"] = sig_n(o, "OVERSEER", M); g["ovFull"] = 1 if core == "OVERSEER" else 0
	if has(o, "W_FOREMAN"):
		g["fore"] = 2 if core == "W_FOREMAN" else 4; g["foreR"] = sig_r(o, "W_FOREMAN", M)
	for pair in [["HEAD", "head", 3], ["QUICK", "quick", 1], ["COMBO", "chain", 1], ["OVERRIDE", "over", 3], ["PIERCE", "pierce", 1],
			["AP", "ap", 1], ["RESON", "res", 1], ["FORT", "fort", 1]]:
		if own.call(pair[0]):
			g[pair[1]] = pair[2]
	g["hollow"] = count(w, "DMG"); g["edge"] = count(w, "W_EDGE"); g["signal"] = count(w, "SIGNAL")
	g["skeet"] = 2 * count(w, "SKEET"); g["tank"] = 2 * count(w, "TANK"); g["fuse"] = count(w, "W_FUSE")
	g["sand"] = count(w, "W_SANDBAG"); g["relay"] = count(w, "W_RELAY")
	if HITTING_CORES.has(core):
		var t: Dictionary = {"exp": count(w, "STAR"), "mark": count(w, "W_TRACER"), "acid": count(w, "W_ACID"), "spike": count(w, "W_SPIKE")}
		if int(t["exp"]) + int(t["mark"]) + int(t["acid"]) + int(t["spike"]) > 0:
			g["tags"] = t
	if own.call("HOLSTER"):
		var dk: Array = deck.filter(func(c: Dictionary) -> bool: return not junk_or_ans.has(String(c["k"])))
		dk.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))
		var want: String = String(o.get("holster", ""))
		var held: bool = want != "" and dk.any(func(c: Dictionary) -> bool: return String(c["k"]) == want)
		g["holster"] = want if held else (String(dk[0]["k"]) if not dk.is_empty() else "")
	return g


## The cfg-level minors (page g1NetApply): TRIGGER fixStart +n, PATCH guardHits +n, RIG start PLATING +n. Returns {fix_start, guard_hits,
## plating} to add to the fight config.
static func cfg_adds(o: Dictionary) -> Dictionary:
	var w: Variant = o.get("wheel")
	if not is_w2(w):
		return {"fix_start": 0, "guard_hits": 0, "plating": 0}
	return {"fix_start": count(w, "W_TRIGGER"), "guard_hits": count(w, "W_PATCH"), "plating": count(w, "W_RIG")}


## Is the netrun line of sticker base id `id` in force for fight numbers `g` on wheel `w` (page G1_FIGHT_ON)?
static func _fight_on(id: String, g: Dictionary, w: Dictionary) -> bool:
	var core: String = String(w["core"])
	var tg: Dictionary = g.get("tags", {})
	match id:
		"CQB": return int(g.get("cqb", 0)) != 0
		"SHRAPNEL": return int(g.get("shrap", 0)) != 0
		"W_WRECK": return int(g.get("wr", 0)) > 1
		"STATIC": return int(g.get("stat", 0)) != 0
		"SWARMTAC": return int(g.get("swarm", 0)) != 0
		"W_GHOST": return int(g.get("ghost", 0)) != 0
		"RANGEFINDER": return bool(g.get("any", false)) or int(g.get("tr", 0)) > 0
		"VETHANDS": return int(g.get("vet", 0)) != 0
		"W_DEADSHOT", "EXEC": return int(g.get("thr", 0)) > 0
		"OVERSEER": return int(g.get("ov", 0)) != 0
		"W_FOREMAN": return int(g.get("fore", 0)) != 0
		"QUICK": return g.has("quick")
		"COMBO": return g.has("chain")
		"OVERRIDE": return g.has("over")
		"PIERCE": return g.has("pierce")
		"SCOPE": return int(g.get("tr", 0)) > 0
		"AP": return g.has("ap")
		"RESON": return g.has("res")
		"FORT": return g.has("fort")
		"HEAD": return g.has("head")
		"HOLSTER": return String(g.get("holster", "")) != ""
		"SHOT": return ["CQB", "SHRAPNEL", "W_WRECK", "STATIC", "SWARMTAC", "VETHANDS", "W_DEADSHOT", "OVERSEER"].has(core)
		"REACH": return ["CQB", "SHRAPNEL", "W_FOREMAN"].has(core)
		"STAR": return int(tg.get("exp", 0)) > 0
		"W_TRACER": return int(tg.get("mark", 0)) > 0
		"W_ACID": return int(tg.get("acid", 0)) > 0
		"W_SPIKE": return int(tg.get("spike", 0)) > 0
		"DMG": return int(g.get("hollow", 0)) != 0
		"W_EDGE": return int(g.get("edge", 0)) != 0
		"SIGNAL": return int(g.get("signal", 0)) != 0
		"SKEET": return int(g.get("skeet", 0)) != 0
		"TANK": return int(g.get("tank", 0)) != 0
		"W_FUSE": return int(g.get("fuse", 0)) != 0
		"W_SANDBAG": return int(g.get("sand", 0)) != 0
		"W_RELAY": return int(g.get("relay", 0)) != 0
		"W_TRIGGER", "W_PATCH", "W_RIG", "W_TILL": return true
	return false


## The fight's "active from talents" list (page g1FightList), the data the view reads: [{id, name, line (netrun text), raid (raid
## text)}] for the core then each cell, only the stickers whose netrun line acts in a fight now. Street-only lines are not listed.
static func fight_list(o: Dictionary, deck: Array = [], junk_or_ans: Dictionary = {}) -> Array:
	var w: Variant = o.get("wheel")
	if not is_w2(w):
		return []
	var g: Dictionary = net_cfg(o, deck, junk_or_ans)
	var out: Array = []
	for id in [String(w["core"])] + Array(w["seg"]):
		var sid: String = String(id)
		if sid == "":
			continue
		var base: String = cross_of(sid) if cross_of(sid) != "" else sid
		if not _fight_on(base, g, w):
			continue
		var r: Dictionary = row(sid)
		out.append({"id": sid, "name": String(r.get("display_name", sid)), "line": String(r.get("text_netrun", "")),
			"raid": String(r.get("text_raid", ""))})
	return out


## HAGGLER on the street (page hagOff): the street runner's HAGGLER number in netrun mode (0 without a wheel2 wheel); prices take it
## off, never below 0.
static func hag_off(runner: Dictionary) -> int:
	return sig_n(runner, "HAGGLE", MODE_NETRUN)
