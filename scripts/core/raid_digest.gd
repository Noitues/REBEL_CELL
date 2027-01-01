class_name RaidDigest
extends RefCounted
## The raid digest of the golden runs (data/golden/README.md "Raid digest"): the state after a move, and after a
## round the round record with its tick frames. Also the chains the crew can form now (page chainsReady), which
## the digest and the raid screen list.


## The digest of `s` on the raid screen; `ev` = the last round record (null before the first round).
static func of(s: BRaidState, k: RaidContent, ev: Variant, site_raid: Variant = null) -> Dictionary:
	var d: Dictionary = s.d
	var ops: Array = []
	for o in d["ops"]:
		var stn: Variant = null
		if o.get("stn") != null:
			var sn: Dictionary = o["stn"]
			if String(sn.get("kind", "")) == RaidPlacement.STN_SITE:
				stn = sn.get("site")
			elif String(sn.get("kind", "")) == RaidPlacement.STN_SUPPORT:
				stn = "support:%s:%s" % [sn.get("from"), sn.get("side")]
			else:
				stn = "HQ"
		ops.append([o["id"], o["cls"], o["lv"], o["xp"], o.get("spot"), stn])
	var wpns: Array = []
	for w in d["wpns"]:
		var wr: Array = [w["id"], w["k"], w["st"], w["mod"] if w.get("mod") != null else "", w["hold"] if w.get("hold") != null else 0]
		if RaidDock.on(s):
			wr.append(w.get("sock"))  # v40: the socket a weapon is docked on (null = not docked)
		wpns.append(wr)
	var devs: Array = []
	for x in d["dev"]:
		devs.append([x["id"], x["k"], x["cell"], x["hp"]])
	var dinv: Array = []
	for x in d["dinv"]:
		dinv.append(x["id"])
	var slots: Array = []
	for sl in d.get("slots", []):
		slots.append([sl["id"], sl["cell"], sl["kind"], bool(sl.get("match", false)), sl.get("units")])
	var out: Dictionary = {"screen": "raid", "round": d["round"], "front": d["front"], "core": d["core"], "credits": d["credits"], "phase": d["phase"],
		"doctrine": d["doctrine"], "ops": ops, "weapons": wpns, "devices": devs, "dev_inventory": dinv, "walls": d.get("walls", []),
		"contested": _sorted(d.get("contested", {})), "chains_ready": chains_ready(s, k), "slots": slots}
	if site_raid != null:
		# a v38 site raid: the route facts (kind, target, why, n, core, lanes) come from the campaign; rounds, the HQ
		# integrity, income and wave sizes are this raid's
		var sr: Dictionary = (site_raid as Dictionary).duplicate(true)
		sr["rounds"] = s.lv.rounds
		sr["core_max"] = s.lv.core
		sr["income"] = s.lv.income
		var sizes: Array = []
		for w in d["waves"]:
			sizes.append((w as Array).size())
		sr["waves"] = sizes
		out["site_raid"] = sr
	if ev != null:
		var e: Dictionary = ev
		var r: int = int(d["round"])
		if int(e["round"]) == r - 1 or d.get("result") != null or int(e["round"]) == r:
			var frames: Array = []
			for f in e["frames"]:
				var us: Array = []
				for u in f["units"]:
					us.append([u["id"], u["k"], u["hp"], u["pos"], u["lane"], u["cell"], u["st"]])
				frames.append({"t": f["t"], "queued": f["queued"], "units": us, "walls": f["walls"], "pops": f["pops"], "fired": f["fired"], "calls": f["calls"], "kills": f["kills"]})
			var ch: Dictionary = {}
			for nm in e["chains"]:
				ch[nm] = e["chains"][nm]
			out["last_round"] = {"round": e["round"], "from": e["from"], "to": e["to"], "core_from": e["coreFrom"], "core_to": e["coreTo"], "kills": e["kills"],
				"breaches": e["breaches"], "contested": e["contested"], "chains": _sorted(ch), "frames": frames}
	return out


## The chains the crew can form now (every role group of the chain is covered), in chain order.
static func chains_ready(s: BRaidState, k: RaidContent) -> Array:
	var have: Dictionary = crew_roles(s, k)
	var out: Array = []
	for cid in k.raid_rules().chain_order:
		var c: BChainData = k.chains.get(cid)
		var ok: bool = true
		for grp in c.need:
			if not TagReads.group_met(have, grp, s.tag_hooks, s.tag_reads2):  # SY19 (C, tagHooks): a family-exact group is read by family
				ok = false
		if ok:
			out.append(cid)
	return out


## SY24 (C6, page NEW_ROLES6): the roles that count in a crew only with the raid lever rWeapon6.
const NEW_ROLES6: Array[String] = ["TRAP", "RATE"]


## SY24 (C6, page CLASS_ROLES6): the class's roles at the lever: `class_roles` plus the C6 role (SAPPER TRAP, HACKER RATE) when `r_weapon6` is 1.
static func class_roles_for(cls: String, r_weapon6: int) -> Array:
	var out: Array = Array(RaidContent.shared().raid_rules().class_roles.get(cls, []))
	if r_weapon6 != 0:
		var c: BClassData = TakeoverContent.shared().classes.get(cls) as BClassData
		if c != null:
			out.append_array(Array(c.class_roles_c6))
	return out


## The roles the fielded crew and the live devices bring (page crewRoles): role -> true.
static func crew_roles(s: BRaidState, k: RaidContent) -> Dictionary:
	var A := RaidActs.make(s, k)
	var tab: Dictionary = k.raid_rules().role_tab
	var have: Dictionary = {}
	for o in A.fielded():
		for w in A.in_hand(o):
			var wr: Array = Array((tab.get("W", {}) as Dictionary).get(String(w["k"]), []))
			if wr.is_empty() and (k.weapons[String(w["k"])] as BWeaponData).shots > 0:
				have[RaidActs.ROLE_DAMAGE] = true
			for r in wr:
				if s.lv.r_weapon6 != 0 or not NEW_ROLES6.has(String(r)):  # SY24 (C6): TRAP and RATE count in a crew only with rWeapon6
					have[String(r)] = true
			if w.get("mod") != null:
				for r in (tab.get("M", {}) as Dictionary).get(String(w["mod"]), []):
					have[String(r)] = true
		for t in o.get("traits", []):
			for r in (tab.get("R", {}) as Dictionary).get(String(t), []):
				have[String(r)] = true
		for t in o.get("tal", []):
			for r in (tab.get("T", {}) as Dictionary).get(String(t), []):
				have[String(r)] = true
	for dv in s.d["dev"]:
		if int(dv["hp"]) > 0:
			for r in (tab.get("D", {}) as Dictionary).get(String(dv["k"]), []):
				have[String(r)] = true
	if not (s.d.get("turrets", []) as Array).is_empty():
		have[RaidActs.ROLE_DAMAGE] = true
	return have


## A canonical text of any digest value (sorted keys, integral numbers as ints): equal texts = equal digests.
static func canon(v: Variant) -> String:
	return JSON.stringify(BRaidState.normalize(_deep(v)), "", true)


static func _deep(v: Variant) -> Variant:
	if v is Dictionary or v is Array:
		return (v as Variant).duplicate(true)
	return v


static func _sorted(dd: Dictionary) -> Dictionary:
	var keys: Array = dd.keys()
	IdSort.sort_ids(keys)
	var out: Dictionary = {}
	for kk in keys:
		out[kk] = dd[kk]
	return out


## The first difference between digest `a` (port) and `b` (golden) as "path: port X, golden Y" ("" when equal).
static func first_diff(a: Variant, b: Variant, path: String) -> String:
	return _diff(BRaidState.normalize(_deep(a)), BRaidState.normalize(_deep(b)), path)


static func _diff(a: Variant, b: Variant, path: String) -> String:
	if a is Dictionary and b is Dictionary:
		var keys: Array = (a as Dictionary).keys()
		for kk in (b as Dictionary).keys():
			if not keys.has(kk):
				keys.append(kk)
		IdSort.sort_ids(keys)
		for kk in keys:
			if not (a as Dictionary).has(kk):
				return "%s.%s: missing in the port (golden %s)" % [path, kk, JSON.stringify(b[kk]).left(160)]
			if not (b as Dictionary).has(kk):
				return "%s.%s: not in the golden (port %s)" % [path, kk, JSON.stringify(a[kk]).left(160)]
			var dd: String = _diff(a[kk], b[kk], "%s.%s" % [path, kk])
			if dd != "":
				return dd
		return ""
	if a is Array and b is Array:
		for i in mini((a as Array).size(), (b as Array).size()):
			var dd: String = _diff(a[i], b[i], "%s[%d]" % [path, i])
			if dd != "":
				return dd
		if (a as Array).size() != (b as Array).size():
			return "%s: length port %d, golden %d" % [path, (a as Array).size(), (b as Array).size()]
		return ""
	if typeof(a) == typeof(b) and a == b:
		return ""
	if (a is int or a is float) and (b is int or b is float) and float(a) == float(b):
		return ""
	return "%s: port %s, golden %s" % [path, JSON.stringify(a).left(160), JSON.stringify(b).left(160)]
