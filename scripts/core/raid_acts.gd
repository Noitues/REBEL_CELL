class_name RaidActs
extends RefCounted
## The operative side of a raid round (prototype `opCalc` / `wCalc` / `teamOf` / `linksOf`, ENGINE_ORDER B.3): each
## held weapon of a fielded operative becomes one ACT record whose fields the round resolver reads at fixed places.
## Every field comes from data: the weapon row (shots, damage, reach, wall, spikes, blast, jam, slick, pay, tags,
## shape, splash, ap, big), and the `r_act` / `r_aura` ops of its star riders, its mod, the operative's traits and
## talents, the trait x tag synergies, the link of two neighbors and the devices in reach. The op fields are the
## vocabulary's `raid_fields`; which formula place reads which op category follows wCalc (documented per block).
## No content id is named here.

const TAG_SILENT := "SILENT"
const TAG_HEAVY := "HEAVY"
const TAG_AUTO := "AUTO"
const TAG_TECH := "TECH"
## Class weapon synergy kinds (raid rules `class_weapon_syn`).
const CSYN_SHORT := "SHORT"
const CSYN_LONG := "LONG"
const CSYN_TECH := "TECH"
const CSYN_BUILD := "BUILD"
## Roles the engine reads (raid rules `role_tab`).
const ROLE_SNIPE := "SNIPE"
const ROLE_SHRED := "SHRED"
const ROLE_ECON := "ECON"
const ROLE_DAMAGE := "DAMAGE"
## Rule ids (vocabulary) a talent or trait carries for crew-wide effects.
const RULE_XP_MUL := "r_xp_mul"
const RULE_XP_TEAM := "r_xp_team"
const RULE_INTEREST := "r_interest_cap"
## Aura targets.
const TO_OPS := "ops"
const TO_OPS_OTHER := "ops_other"
const TO_ALL_OPS := "all_ops"
const TO_WALLS := "walls"
const TO_DEVICES := "devices"
## Fields that are flags carrying their bonus (the page sets them true): two sources never stack (`add` acts as `max`).
const FLAG_FIELDS: Array[String] = ["tank_dmg", "skeet_dmg"]

var s: BRaidState = null
var k: RaidContent = null
var g: RaidGrid = null


static func make(p_s: BRaidState, p_k: RaidContent) -> RaidActs:
	var a := RaidActs.new()
	a.s = p_s
	a.k = p_k
	a.g = p_s.grid
	return a


# --- operative helpers (page hasT / tc / heldW / slots / fielded) -------------------------------------------

## The page's hasT: the operative has trait `t` and traits are on (and `t` is allowed by tOnly).
func has_trait(o: Dictionary, t: String) -> bool:
	if bool(s.d.get("noTraits", false)):
		return false
	if not (o.get("traits", []) as Array).has(t):
		return false
	var only: Variant = s.d.get("tOnly")
	return only == null or (only as Array).has(t)


## The live traits of `o` (hasT true), in the operative's order.
func live_traits(o: Dictionary) -> Array:
	var out: Array = []
	for t in o.get("traits", []):
		if has_trait(o, String(t)):
			out.append(String(t))
	return out


## Weapons `o` holds, by weapon id.
func held(o: Dictionary) -> Array:
	var out: Array = []
	for w in s.d["wpns"]:
		if w.get("hold") != null and int(w["hold"]) == int(o["id"]):
			out.append(w)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))
	return out


## Weapon slots of `o`: 1 + extra slots + the level-2 slot + every `slots` op of its live traits and talents.
func slots(o: Dictionary) -> int:
	var n: int = 1 + int(o.get("xslot", 0)) + (1 if int(o["lv"]) >= s.lv.slot2_lv else 0)
	for t in live_traits(o):
		n += _sum_ops(_ops(k.traits.get(t)), "slots", o, null)
	var seen: Dictionary = {}
	for t in o.get("tal", []):
		if seen.has(t):
			continue
		seen[t] = true
		n += _sum_ops(_ops(k.talents.get(String(t))), "slots", o, null)
	return n


## The weapons `o` fights with (held, up to its slots).
func in_hand(o: Dictionary) -> Array:
	var h: Array = held(o)
	return h.slice(0, slots(o))


## Fielded operatives (a spot), in roster order.
func fielded() -> Array:
	var out: Array = []
	for o in s.d["ops"]:
		if o.get("spot") != null:
			out.append(o)
	return out


## The synergies of `o` with weapon key `wk` (trait held, weapon tag of the synergy's group), in synergy order.
func synergies_of(o: Dictionary, wk: Variant) -> Array:
	if bool(s.d.get("noTraits", false)) or bool(s.d.get("noSyn", false)) or wk == null:
		return []
	var w: BWeaponData = k.weapons.get(String(wk))
	var out: Array = []
	for y in k.synergies:
		var sy: BTraitSynergyData = y
		if (o.get("traits", []) as Array).has(sy.trait_id) and TagReads.weapon_has(w.type_tags, sy.weapon_group, s.tag_hooks):
			out.append(sy)
	return out


## Count of talent `t` on `o` (stacking talents repeat).
static func tal_count(o: Dictionary, t: String) -> int:
	var n: int = 0
	for x in o.get("tal", []):
		if String(x) == t:
			n += 1
	return n


## True when a live trait or a talent of `o` carries crew rule `rule`.
func has_rule(o: Dictionary, rule: String) -> bool:
	for t in live_traits(o):
		if _rule_in(_ops(k.traits.get(t)), rule):
			return true
	for t in o.get("tal", []):
		if _rule_in(_ops(k.talents.get(String(t))), rule):
			return true
	return false


## The rule amount (first) of crew rule `rule` on `o`, 0 when absent.
func rule_n(o: Dictionary, rule: String) -> int:
	for t in live_traits(o):
		for op in _ops(k.traits.get(t)):
			if String(op.get("op", "")) == "rule_mod" and String(op.get("rule", "")) == rule:
				return _amt(op.get("n", 0), o, null)
	for t in o.get("tal", []):
		for op in _ops(k.talents.get(String(t))):
			if String(op.get("op", "")) == "rule_mod" and String(op.get("rule", "")) == rule:
				return _amt(op.get("n", 0), o, null)
	return 0


## The page's aloneOp: no other fielded operative within lonerR.
func alone(o: Dictionary) -> bool:
	if o.get("spot") == null:
		return false
	for p in fielded():
		if p != o and g.cheb(int(p["spot"]), int(o["spot"])) <= s.lv.loner_r:
			return false
	return true


## The cell an act leaves from: a docked weapon's socket (v40), else the operative's cell.
func act_cell(o: Dictionary, w: Variant) -> Variant:
	if RaidDock.on(s) and w != null and (w as Dictionary).get("sock") != null:
		return int(w["sock"])
	return o.get("spot")


## The page's nearX(s, o, cell): a crossing or a chokepoint within 1 cell of `cell` (the act's cell; default: the
## operative's).
func near_crossing(o: Dictionary, cell: Variant = null) -> bool:
	var sp: Variant = cell if cell != null else o.get("spot")
	if sp == null:
		return false
	var c: int = int(sp)
	for x in g.inter:
		if g.cheb(x, c) <= 1:
			return true
	for x in g.choke:
		if g.cheb(x, c) <= 1:
			return true
	return false


## The page's homeOp: within homeR of an uncontested site slot.
func home(o: Dictionary) -> bool:
	if s.lv.site_slots == 0 or (s.d.get("slots", []) as Array).is_empty() or o.get("spot") == null:
		return false
	for sl in s.d["slots"]:
		if not (s.d.get("contested", {}) as Dictionary).has(sl["id"]) and g.cheb(int(sl["cell"]), int(o["spot"])) <= s.lv.home_r:
			return true
	return false


# --- team, links ------------------------------------------------------------------------------------------

## Team-wide effects of the fielded crew (page teamOf): {reach: bool, blackout: int}: auras `all_ops` of the synergies
## on the weapons in hand.
func team_of(F: Array) -> Dictionary:
	var T: Dictionary = {"reach": false, "reach_by": "", "blackout": 0}
	for o in F:
		for w in in_hand(o):
			for y in synergies_of(o, w["k"]):
				for op in _ops(y):
					if String(op.get("op", "")) != "r_aura" or String(op.get("to", "")) != TO_ALL_OPS:
						continue
					if String(op["field"]) == "reach_bonus":
						T["reach"] = true
						T["reach_by"] = String(o["cs"])
					elif String(op["field"]) == "blackout":
						T["blackout"] = _amt(op.get("n", 0), o, null)
	return T


## Pairs of fielded operatives within linkReach, spot order (page linksOf): [{a, b, fx: {id, k}}].
func links_of(F: Array) -> Array:
	var L: Array = []
	for o in F:
		if o.get("spot") != null:
			L.append(o)
	L.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["spot"]) < int(b["spot"]) or (int(a["spot"]) == int(b["spot"]) and int(a["id"]) < int(b["id"])))
	var out: Array = []
	for i in L.size():
		for j in range(i + 1, L.size()):
			if g.cheb(int(L[i]["spot"]), int(L[j]["spot"])) > s.lv.link_reach:
				continue
			out.append({"a": L[i], "b": L[j], "fx": link_fx(String(L[i]["cls"]), String(L[j]["cls"]))})
	return out


## The link effect of two classes ({id, k}): the pair's own row, else the default link.
func link_fx(c1: String, c2: String) -> Dictionary:
	var pair: Array = [c1, c2]
	IdSort.sort_ids(pair)
	var key: String = "%s+%s" % pair
	var l: BDeviceLinkData = k.link_effects.get(key)
	if l != null:
		return {"id": l.effect_id, "k": l.effect_key}
	var dflt: Dictionary = (k.raid_rules().link_default as Dictionary)
	return {"id": String(dflt.get("id", "")), "k": String(dflt.get("k", ""))}


# --- opCalc / wCalc --------------------------------------------------------------------------------------

## One operative's numbers (page opCalc): {rb, armor, dug, LK, list: [act]} (one act per weapon in hand, or the
## sidearm).
func op_calc(o: Dictionary, F: Array, T: Dictionary) -> Dictionary:
	var spot: Variant = o.get("spot")
	var rb: int = 0
	var trait_ops: Array = []
	for t in live_traits(o):
		trait_ops.append_array(_ops(k.traits.get(t)))
	var tal_ops: Array = []
	for t in TalentWheel.fx_ids(o, k):  # PTT2a: a wheel's enhancer boosts and chain seams; the record's `tal` without a wheel
		tal_ops.append_array(_ops(k.talents.get(String(t))))
	rb += _sum_ops(trait_ops, "reach_bonus", o, null, true)
	rb += _sum_ops(tal_ops, "reach_bonus", o, null, true)
	var sup_role: int = 0
	var sup_rb: int = 0
	if spot != null:
		# reach auras of other operatives (radius exact, as the page's SPOTTER: cheb === 1)
		for p in F:
			if p == o or p.get("spot") == null:
				continue
			for t in live_traits(p):
				for op in _ops(k.traits.get(t)):
					if String(op.get("op", "")) == "r_aura" and String(op.get("to", "")) == TO_OPS_OTHER and String(op["field"]) == "reach_bonus":
						if g.cheb(int(p["spot"]), int(spot)) == _amt(op.get("radius", 0), p, null):
							rb += _amt(op.get("n", 0), p, null)
							sup_role += 1
							sup_rb += 1
	if bool(T["reach"]):
		rb += 1
		sup_rb += 1
	if spot != null and not RaidDock.on(s):
		# reach auras of devices (BEACON, MAST): each kind once (docked: per socket, below)
		var kinds_done: Dictionary = {}
		for dk in k.raid_rules().device_order:
			for dv in s.d["dev"]:
				if String(dv["k"]) != dk or int(dv["hp"]) <= 0 or kinds_done.has(dk):
					continue
				for op in RaidContent.ops_of(k.devices[dk], "base"):
					if String(op.get("op", "")) == "r_aura" and String(op.get("to", "")) == TO_OPS and String(op["field"]) == "reach_bonus":
						if g.cheb(int(dv["cell"]), int(spot)) <= _amt(op.get("radius", 0), o, null):
							var n: int = _amt(op.get("n", 0), o, null)
							if n != 0:
								rb += n
								sup_role += 1
								sup_rb += 1
								kinds_done[dk] = true
	var LK: Dictionary = {"reach": 0, "first": 0, "focus": 0, "armor": 0, "dug": 0, "wind": 0}
	if spot != null:
		for l in links_of(F):
			if l["a"] == o or l["b"] == o:
				var lk: String = String(l["fx"]["k"])
				LK[lk] = int(LK.get(lk, 0)) + 1
	rb += int(LK["reach"])
	var dug: int = mini(s.lv.dug_max, dug_base(o) + int(LK["dug"])) if spot != null else 0
	var bc: int = 0
	if s.lv.bar_armor > 0 and spot != null:
		for dv in s.d["dev"]:
			if int(dv["hp"]) > 0 and k.device_has(String(dv["k"]), "r_dev_cover_armor") and g.cheb(int(dv["cell"]), int(spot)) <= s.lv.bar_armor_reach:
				bc = s.lv.bar_armor
				break
	var stoic: int = _sum_ops(trait_ops, "armor_sup", o, null, true) + _sum_ops(tal_ops, "armor_sup", o, null, true)  # SY12: RIG (page tc W_RIG)
	var armor: int = dug * s.lv.dug_armor + int(LK["armor"]) + bc + stoic
	var X: Dictionary = {"dug": dug, "LK": LK, "sup_role": sup_role, "sup_rb": sup_rb}
	var ws: Array = in_hand(o)
	var list: Array = []
	if RaidDock.on(s):
		# v40 dock: only docked weapons fire, each from its socket with the device reach near it; none = the sidearm
		var dw: Array = ws.filter(func(x: Dictionary) -> bool: return x.get("sock") != null)
		if dw.is_empty():
			list.append(w_calc(o, null, rb, T, X, trait_ops, tal_ops))
		for w in dw:
			var dv: Dictionary = RaidDock.dev_bonus(s, k, w["sock"], self, o)
			var X2: Dictionary = X.duplicate()
			X2["sup_role"] = sup_role + int(dv["role"])
			X2["sup_rb"] = sup_rb + int(dv["sup_rb"])
			list.append(w_calc(o, w, rb + int(dv["rb"]), T, X2, trait_ops, tal_ops))
		return {"rb": rb, "armor": armor, "dug": dug, "LK": LK, "list": list}
	if ws.is_empty():
		list.append(w_calc(o, null, rb, T, X, trait_ops, tal_ops))
	else:
		for w in ws:
			list.append(w_calc(o, w, rb, T, X, trait_ops, tal_ops))
	return {"rb": rb, "armor": armor, "dug": dug, "LK": LK, "list": list}


## DUG IN steps this round: last round's + 1 when the operative still stands where it ended the last round.
func dug_base(o: Dictionary) -> int:
	if o.get("spot") != null and o.get("at") != null and int(o["at"]) == int(o["spot"]):
		return mini(s.lv.dug_max, int(o.get("dug", 0)) + 1)
	return 0


## One act (page wCalc). `w` = the weapon record or null for the sidearm.
func w_calc(o: Dictionary, w: Variant, rb: int, T: Dictionary, X: Dictionary, trait_ops: Array, tal_ops: Array) -> Dictionary:
	var row: BWeaponData = k.weapons.get(String(w["k"])) if w != null else null
	var tags: PackedStringArray = row.type_tags if row != null else PackedStringArray()
	var d_shots: int = row.shots if row != null else 1
	var d_dmg: int = row.damage if row != null else s.lv.sidearm
	var d_rng: int = row.reach if row != null else 1
	var d_jam: int = row.jam if row != null else 0
	var d_wall: int = row.wall if row != null else 0
	var syns: Array = synergies_of(o, w["k"]) if w != null else []
	var syn_ops: Array = []
	var syn_ids: Array = []
	for y in syns:
		syn_ops.append_array(_ops(y))
		syn_ids.append((y as BTraitSynergyData).proto_id)
	var probe := {"shots": d_shots, "jam": d_jam, "wall": d_wall, "blast": row.blast if row != null else 0,
		"splash": 1 if row != null and row.splash else 0, "tags": tags}
	var ctx := {"o": o, "w": w, "probe": probe}
	var solo: bool = in_hand(o).size() <= 1
	var st: int = (int(w["st"]) if w != null else 1) + _sum_ops(tal_ops, "star_add", o, ctx)
	if w != null and solo:
		st += _sum_ops(trait_ops, "star_add", o, ctx)
	ctx["st"] = st
	var hand_ids: Array = []
	var nm: String = (row.display_name + _stars(int(w["st"]))) if w != null else "sidearm"
	var label: String = "%s + %s" % [o["cs"], nm]
	if not syn_ids.is_empty():
		label += " (%s)" % ", ".join(syn_ids)
	elif not tags.is_empty():
		label += " (%s)" % " ".join(tags)
	var r: Dictionary = {"k": w["k"] if w != null else null, "wid": w["id"] if w != null else null, "nm": nm, "tags": Array(tags),
		"syn": syn_ids, "label": label, "opId": o["id"], "cs": o["cs"], "cell": act_cell(o, w), "st": st}
	ctx["cell"] = r["cell"]
	r["cool"] = _set_ops(trait_ops, "cool", o, ctx)
	r["pointman"] = _sum_ops(trait_ops, "pointman", o, ctx)
	r["near_dmg"] = _sum_ops(trait_ops, "near_dmg", o, ctx)
	r["kill_pay"] = _first_set(syn_ops, "kill_pay", o, ctx)
	r["kill_pay_by"] = _setters(syns, "kill_pay")
	if r["kill_pay"] == 0:
		r["kill_pay"] = _set_ops(trait_ops, "kill_pay", o, ctx)
	r["wired_hits"] = 1 if _set_ops(trait_ops, "wired_hits", o, ctx) != 0 and d_jam == 0 else 0
	r["t1extra"] = _sum_ops(trait_ops, "t1extra", o, ctx) + _sum_ops(tal_ops, "t1extra", o, ctx)
	r["hose"] = _set_ops(syn_ops, "hose", o, ctx)
	r["tank_dmg"] = _max_ops(tal_ops, "tank_dmg", o, ctx)
	r["skeet_dmg"] = _max_ops(tal_ops, "skeet_dmg", o, ctx)
	r["exec"] = _set_ops(tal_ops, "exec", o, ctx)
	r["head_pay"] = _set_ops(tal_ops, "head_pay", o, ctx)
	r["pierce_behind"] = _set_ops(tal_ops, "pierce_behind", o, ctx)
	r["blackout"] = int(T["blackout"])
	r["silent_mul"] = 1
	if row != null:
		_apply(r, RaidContent.ops_of(row, "base"), ctx, ["silent_mul"])
	if int(r["silent_mul"]) > 1:
		_apply(r, syn_ops, ctx, ["silent_mul"])
	r["heavy"] = TagReads.weapon_has(tags, TAG_HEAVY, s.tag_hooks)
	r["chain"] = _set_ops(syn_ops, "chain", o, ctx)
	r["knock"] = _set_ops(syn_ops, "knock", o, ctx)
	r["breacher"] = _set_ops(syn_ops, "breacher", o, ctx)
	r["far_dmg"] = _sum_ops(tal_ops, "far_dmg", o, ctx)
	r["vs_jam_dmg"] = _sum_ops(tal_ops, "vs_jam_dmg", o, ctx)
	r["vs_hurt_dmg"] = _sum_ops(tal_ops, "vs_hurt_dmg", o, ctx)
	r["reson"] = _set_ops(tal_ops, "reson", o, ctx)
	r["vs_jam_mul"] = 0
	if row != null:
		_apply(r, RaidContent.ops_of(row, "base"), ctx, ["vs_jam_mul", "cross_dmg"])
	r["slick"] = row.slick if row != null else 0
	var xr: int = 0
	if w != null and w.get("mod") != null:
		xr += _sum_ops(_ops(k.mods.get(String(w["mod"]))), "rng", o, ctx)
	if w != null and st >= 4:
		xr += _sum_ops(RaidContent.ops_of(row, "star4"), "rng", o, ctx)
	var auto_on: bool = TagReads.weapon_has(tags, TAG_AUTO, s.tag_hooks) and not bool(s.d.get("noSyn", false)) and not bool(s.d.get("noTraits", false))
	if d_shots > 0:
		var vol: int = 0
		if auto_on:
			vol = _sum_ops(syn_ops, "vol_shots", o, ctx, true)
			if o.get("spot") != null:
				vol += _vol_aura(o)
		var akimbo: bool = _set_ops(syn_ops, "akimbo", o, ctx) != 0
		r["shots"] = (d_shots + _sum_plain(tal_ops, "shots", o, ctx) + vol * s.lv.volley_shots) * (2 if akimbo else 1)
		r["dmg"] = d_dmg * st + _sum_plain(tal_ops, "dmg", o, ctx) + (s.lv.akimbo_dmg if akimbo and auto_on else 0)
		if RaidDock.sup_pct_on(s, o, w):
			r["supPct"] = s.lv.dock_sup_pct
		r["rng"] = d_rng + rb + xr + _sum_ops(syn_ops, "rng", o, ctx) + (_sum_ops(RaidContent.ops_of(row, "star3"), "rng", o, ctx) if w != null and st >= 3 else 0)
		r["ap"] = (row != null and row.ap) or _set_ops(tal_ops, "ap", o, ctx) != 0
		r["big"] = row != null and row.big
		r["band_pct"] = s.lv.short_dmg_pct if int(r["rng"]) <= s.lv.short_max else (-s.lv.long_dmg_pct if int(r["rng"]) >= s.lv.long_min else 0)
		if row != null and row.splash:
			r["splash"] = 1
			r["splash_mul"] = 1
			r["splash_add"] = _sum_ops(trait_ops, "splash_add", o, ctx)
			_apply(r, syn_ops, ctx, ["splash_mul", "splash_behind", "splash_ahead"])
	if d_jam > 0:
		r["jam"] = d_jam * st + _sum_ops(trait_ops, "jam", o, ctx) + _sum_ops(tal_ops, "jam", o, ctx)
		r["rng"] = d_rng + rb + xr + _sum_ops(tal_ops, "rng", o, ctx) + (_sum_ops(RaidContent.ops_of(row, "star3"), "rng", o, ctx) if w != null and st >= 3 else 0)
	if d_wall > 0:
		var wall: int = d_wall * st + _sum_ops(trait_ops, "wall", o, ctx)
		r["wall"] = wall * _mul_ops(syn_ops, "wall", o, ctx)
		r["spikes"] = maxi(_max_ops(syn_ops, "spikes", o, ctx), row.spikes * st if row.spikes > 0 else 0)
		if row.blast > 0:
			r["blast"] = (row.blast * st + _sum_ops(trait_ops, "blast", o, ctx)) * _mul_ops(syn_ops, "blast", o, ctx)
			var br: int = _max_ops(syn_ops, "blast_radius", o, ctx)
			if br > 0:
				r["blast_radius"] = br
				r["deep"] = true
	var cw: String = String(k.raid_rules().class_weapon_syn.get(String(o["cls"]), ""))
	if cw == CSYN_SHORT and d_shots > 0 and int(r.get("band_pct", 0)) > 0:
		r["band_pct"] = int(r["band_pct"]) + s.lv.syn_short_pct
		r["csyn"] = true
	elif cw == CSYN_LONG and d_shots > 0 and int(r.get("band_pct", 0)) < 0:
		r["band_pct"] = mini(0, int(r["band_pct"]) + s.lv.syn_long_pct)
		r["csyn"] = true
	elif cw == CSYN_TECH and TagReads.weapon_has(tags, TAG_TECH, s.tag_hooks):
		if d_shots > 0:
			r["band_pct"] = int(r.get("band_pct", 0)) + s.lv.syn_tech_pct
		if d_jam > 0:
			r["jam"] = int(r["jam"]) + s.lv.syn_jam
		r["csyn"] = true
	elif cw == CSYN_BUILD and d_wall > 0:
		r["wall"] = int(r["wall"]) + s.lv.syn_wall
		r["csyn"] = true
	if w != null and st >= 3:
		# star-3 rider (page: ap only on a shooting weapon; splash wings only with splash; spikes only with a wall)
		var s3: Array = []
		for op in RaidContent.ops_of(row, "star3"):
			if String(op.get("field", "")) == "rng":
				continue
			if String(op.get("field", "")) == "ap" and d_shots == 0:
				continue
			s3.append(op)
		_apply(r, s3, ctx, [])
	if row != null:
		if row.shape != "":
			r["shape"] = row.shape
		if row.pay > 0:
			r["pay"] = row.pay
	var tal_pay: int = _sum_ops(tal_ops, "pay", o, ctx)  # SY12: TILL (page `r.pay=(r.pay||0)+tc(W_TILL)`)
	if tal_pay != 0:
		r["pay"] = int(r.get("pay", 0)) + tal_pay
	if w != null and st >= 4:
		var s4: Array = []
		for op in RaidContent.ops_of(row, "star4"):
			if String(op.get("field", "")) != "rng":
				s4.append(op)
		var had_splash: bool = int(r.get("splash", 0)) != 0
		_apply(r, s4, ctx, [])
		if not had_splash and int(r.get("splash", 0)) != 0:
			r["splash_mul"] = 1
			r["splash_add"] = 0
		if int(r.get("cross_splash", 0)) != 0 and not r.has("splash_mul"):
			r["splash_mul"] = 1
			r["splash_add"] = 0
		if r.has("blast_radius") and not r.has("deep"):
			r["deep"] = false
	if w != null and w.get("mod") != null and (d_shots > 0 or d_jam > 0):
		var mrow: BModData = k.mods.get(String(w["mod"]))
		r["mod"] = mrow.display_name
		if d_shots > 0:
			var mo: Array = []
			for op in _ops(mrow):
				if String(op.get("field", "")) != "rng":
					mo.append(op)
			var had: bool = int(r.get("splash", 0)) != 0
			if had:
				# a SPLASH-type mod on a splash weapon only adds to it
				var keep: Array = []
				for op in mo:
					if not (String(op.get("field", "")) == "splash" and String(op.get("mode", "")) == "set"):
						keep.append(op)
				mo = keep
			else:
				var keep2: Array = []
				for op in mo:
					if String(op.get("field", "")) != "splash_add":
						keep2.append(op)
				mo = keep2
			_apply(r, mo, ctx, [])
			if not had and int(r.get("splash", 0)) != 0:
				r["splash_mul"] = 1
				r["splash_add"] = 0
	if d_shots > 0:
		# the late block: talents and traits read the act as it stands now
		_apply(r, _only(tal_ops, ["splash_add"]), ctx, [])
		r["near_dmg"] = int(r["near_dmg"]) + _sum_ops(tal_ops, "near_dmg", o, ctx)
		r["shots"] = int(r["shots"]) + _sum_counted(tal_ops, "shots", o, ctx)
		_apply(r, _only(tal_ops, ["band_pct"]), ctx, [])
		r["dmg"] = int(r["dmg"]) + _sum_counted(tal_ops, "dmg", o, ctx)
		r["dmg"] = int(r["dmg"]) + _sum_ops(trait_ops, "dmg", o, ctx)
		if home(o):
			r["dmg"] = int(r["dmg"]) + s.lv.home_dmg
		r["opp"] = _sum_ops(trait_ops, "vs_held_dmg", o, ctx)
	if int(r.get("blast", 0)) > 0:
		_apply(r, _only(tal_ops, ["blast"]), ctx, [])
	if int(r.get("jam", 0)) > 0:
		_apply(r, _only(tal_ops, ["jam_dmg"]), ctx, [])
	if int(X["dug"]) > 0:
		r["dugP"] = int(X["dug"]) * s.lv.dug_dmg
	if s.lv.tal_bench_tenths != 0:  # SY21 (C2): the benched operatives' talents, tenths of a percent (page `talP`)
		r["talP"] = float(s.lv.tal_bench_tenths) / 10.0
	var imp_n: int = BImplantRaid.percent_count(o)  # SY22 (C4, page `impP`): imxPct percent per percent-damage implant half
	if imp_n > 0:
		r["impP"] = imp_n * s.lv.imx_pct
	var LK: Dictionary = X["LK"]
	r["cover1"] = int(LK["first"])
	r["focus"] = int(LK["focus"])
	r["wind"] = int(LK["wind"])
	# roles (v28)
	var rl: Array = []
	if w != null:
		rl.append_array(_roles("W", String(w["k"])))
		if w.get("mod") != null:
			rl.append_array(_roles("M", String(w["mod"])))
	r["roles"] = rl
	if d_shots > 0:
		r["snipe"] = TagReads.roles_have(rl, TagReads.FAM_HUNT, ROLE_SNIPE, s.tag_hooks)
		r["bombard"] = int(r.get("splash", 0)) != 0
		r["shredder"] = TagReads.roles_have(rl, TagReads.FAM_CORRODE, ROLE_SHRED, s.tag_hooks)
	if d_jam > 0 and int(r.get("jam_dmg", 0)) > 0:
		r["shredder"] = true
	r["econ"] = TagReads.roles_have(rl, TagReads.FAM_FLOW, ROLE_ECON, s.tag_hooks) or _crew_role(o, ROLE_ECON)
	if d_shots > 0 and int(X["sup_rb"]) > 0 and r["cell"] != null and (bool(r.get("snipe", false)) or bool(r.get("bombard", false))):
		var shape: String = String(r.get("shape", ""))
		if _paths_covered(int(r["cell"]), int(r["rng"]), shape) >= 2 and _paths_covered(int(r["cell"]), maxi(0, int(r["rng"]) - int(X["sup_rb"])), shape) < 2:
			r["supChain"] = true
	if d_shots > 0 and (bool(r.get("snipe", false)) or bool(r.get("bombard", false))):
		var reach_tal: int = 1 if _sum_ops(tal_ops, "reach_bonus", o, ctx, true) > 0 else 0
		var reach_mod: int = 1 if xr_mod(w, o, ctx) > 0 else 0
		r["supRb"] = int(X["sup_role"]) + reach_tal + reach_mod
	if w != null and row != null and row.n6:
		# SY24 (C6, page `wCalc`): the one unique effect of each new weapon rides on its action
		if row.disrupt:
			r["dis"] = s.lv.disrupt_ticks
		if row.corrupt:
			r["cor"] = s.lv.cor_ticks
		if row.aura:
			r["aura"] = true
		if row.cryo:
			r["cryo"] = true
		if row.ramp:
			r["ramp"] = true
			r["rampU"] = null
			r["rampN"] = 0
		if row.jump:
			r["jump"] = s.lv.tesla_jumps
		if row.pline:
			r["pierce_line"] = s.lv.gauss_line
		if row.trap:
			r["trap"] = {"n": s.lv.trap_uses, "dot": row.tdmg * st, "ticks": s.lv.burn_ticks}
	if row != null and row.damage_type != "" and (s.lv.r_dmg_type != 0 or s.lv.r_shield != 0):
		# SY23 (C5, page `r.dt` / `r.dtg`): the weapon's damage type and tags ride on its action
		r["dt"] = row.damage_type
		r["dtg"] = Array(row.damage_tags)
	return r


## The reach a weapon's mod adds.
func xr_mod(w: Variant, o: Dictionary, ctx: Dictionary) -> int:
	if w == null or w.get("mod") == null:
		return 0
	return _sum_ops(_ops(k.mods.get(String(w["mod"]))), "rng", o, ctx)


# --- helpers ----------------------------------------------------------------------------------------------

func _roles(kind: String, key: String) -> Array:
	var tab: Dictionary = (k.raid_rules().role_tab.get(kind, {}) as Dictionary)
	return Array(tab.get(key, []))


func _crew_role(o: Dictionary, role: String) -> bool:
	for t in live_traits(o):
		if _roles("R", t).has(role):
			return true
	for t in o.get("tal", []):
		if _roles("T", String(t)).has(role):
			return true
	return false


func _paths_covered(cell: int, rr: int, shape: String) -> int:
	var by: Array = []
	by.resize(g.paths.size())
	by.fill(0)
	for c in g.cells:
		if c.road and not c.hq and c.entry < 0 and g.in_shape(cell, c.id, rr, shape):
			for p in c.paths:
				by[p] += 1
	var n: int = 0
	for x in by:
		if x > 0:
			n += 1
	return n


## VOLLEY from neighbors: each operative within the aura radius whose AUTO weapon in hand carries a `vol_shots`
## aura adds its amount once.
func _vol_aura(o: Dictionary) -> int:
	var n: int = 0
	for p in s.d["ops"]:
		if p == o or p.get("spot") == null:
			continue
		var got: bool = false
		for w in in_hand(p):
			if got:
				break
			for y in synergies_of(p, w["k"]):
				if got:
					break
				for op in _ops(y):
					if String(op.get("op", "")) == "r_aura" and String(op.get("to", "")) == TO_OPS_OTHER and String(op["field"]) == "vol_shots":
						if g.cheb(int(p["spot"]), int(o["spot"])) == _amt(op.get("radius", 0), p, null):
							n += _amt(op.get("n", 0), p, null)
							got = true
							break
	return n


static func _stars(n: int) -> String:
	return "★%d" % n if n > 1 else ""


static func _ops(res: Variant) -> Array:
	if res == null:
		return []
	return RaidContent.ops_of(res, "base")


static func _rule_in(ops: Array, rule: String) -> bool:
	for op in ops:
		if String(op.get("op", "")) == "rule_mod" and String(op.get("rule", "")) == rule:
			return true
	return false


static func _only(ops: Array, fields: Array) -> Array:
	var out: Array = []
	for op in ops:
		if String(op.get("op", "")) == "r_act" and fields.has(String(op.get("field", ""))):
			out.append(op)
	return out


func _ok(op: Dictionary, o: Dictionary, ctx: Variant, r: Variant = null) -> bool:
	var c: Variant = op.get("if")
	if c == null:
		return true
	var cd: Dictionary = c
	match String(cd.get("c", "")):
		"r_tag":
			return ctx != null and (ctx["probe"]["tags"] as PackedStringArray).has(String(cd["tag"]))
		"r_has":
			var f: String = String(cd["field"])
			if r != null and (r as Dictionary).has(f):
				var v: Variant = r[f]
				return v is bool and v or (not v is bool and v != null and int(v) != 0)
			return ctx != null and int((ctx["probe"] as Dictionary).get(f, 0)) != 0
		"r_alone":
			return alone(o)
		"r_near_x":
			return near_crossing(o, ctx["cell"] if ctx != null and (ctx as Dictionary).has("cell") else o.get("spot"))
		"r_home":
			return home(o)
		"r_solo_weapon":
			return in_hand(o).size() <= 1
	push_error("RaidActs: unknown raid condition %s" % cd.get("c"))
	return false


func _amt(n: Variant, o: Dictionary, ctx: Variant) -> int:
	if n is int or n is float:
		return int(n)
	if n is Dictionary:
		var dn: Dictionary = n
		if dn.has("lv"):
			return k.lever(s.lv, String(dn["lv"]))
		if dn.has("count"):
			var cnt: int = _count(String(dn["count"]), dn, o, ctx)
			if dn.has("mul"):
				cnt *= _amt(dn["mul"], o, ctx)
			if dn.has("cap"):
				cnt = mini(cnt, _amt(dn["cap"], o, ctx))
			return cnt
	return 0


func _count(kind: String, dn: Dictionary, o: Dictionary, ctx: Variant) -> int:
	match kind:
		"r_auto_ops_near":
			if o.get("spot") == null:
				return 0
			var rad: int = _amt(dn.get("radius", 0), o, ctx)
			var n: int = 0
			for p in s.d["ops"]:
				if p == o or p.get("spot") == null or g.cheb(int(p["spot"]), int(o["spot"])) > rad:
					continue
				for w in in_hand(p):
					if TagReads.weapon_has((k.weapons[String(w["k"])] as BWeaponData).type_tags, TAG_AUTO, s.tag_hooks):
						n += 1
						break
			return n
		"r_star_above_1":
			return int(ctx.get("st", 1)) - 1 if ctx != null else 0
	push_error("RaidActs: unknown raid count %s" % kind)
	return 0


## Sum of `add` ops on `field` whose condition holds. `auras` false skips r_aura ops (only r_act).
func _sum_ops(ops: Array, field: String, o: Dictionary, ctx: Variant, _acts_only: bool = true) -> int:
	var n: int = 0
	for op in ops:
		if String(op.get("op", "")) != "r_act" or String(op.get("field", "")) != field:
			continue
		if String(op.get("mode", "")) != "add" or not _ok(op, o, ctx):
			continue
		n += _amt(op.get("n", 0), o, ctx)
	return n


## Sum of plain-number (or lever) `add` ops: the early formula terms (counted amounts are the late block's).
func _sum_plain(ops: Array, field: String, o: Dictionary, ctx: Variant) -> int:
	var n: int = 0
	for op in ops:
		if String(op.get("op", "")) != "r_act" or String(op.get("field", "")) != field or String(op.get("mode", "")) != "add":
			continue
		var amt: Variant = op.get("n", 0)
		if amt is Dictionary and (amt as Dictionary).has("count"):
			continue
		if not _ok(op, o, ctx):
			continue
		n += _amt(amt, o, ctx)
	return n


## Sum of counted `add` ops (amount form `count`): the late formula terms.
func _sum_counted(ops: Array, field: String, o: Dictionary, ctx: Variant) -> int:
	var n: int = 0
	for op in ops:
		if String(op.get("op", "")) != "r_act" or String(op.get("field", "")) != field or String(op.get("mode", "")) != "add":
			continue
		var amt: Variant = op.get("n", 0)
		if not (amt is Dictionary and (amt as Dictionary).has("count")):
			continue
		if not _ok(op, o, ctx):
			continue
		n += _amt(amt, o, ctx)
	return n


## The last `set` value on `field` (0 when none).
func _set_ops(ops: Array, field: String, o: Dictionary, ctx: Variant) -> int:
	var v: int = 0
	for op in ops:
		if String(op.get("op", "")) == "r_act" and String(op.get("field", "")) == field and String(op.get("mode", "")) == "set" and _ok(op, o, ctx):
			v = _amt(op.get("n", 0), o, ctx)
	return v


## The first `set` value on `field` (0 when none): "first match wins" fields such as the kill pay.
func _first_set(ops: Array, field: String, o: Dictionary, ctx: Variant) -> int:
	for op in ops:
		if String(op.get("op", "")) == "r_act" and String(op.get("field", "")) == field and String(op.get("mode", "")) == "set" and _ok(op, o, ctx):
			return _amt(op.get("n", 0), o, ctx)
	return 0


## The proto ids of the synergies in `syns` that set `field`.
static func _setters(syns: Array, field: String) -> Array:
	var out: Array = []
	for y in syns:
		for op in _ops(y):
			if String(op.get("op", "")) == "r_act" and String(op.get("field", "")) == field:
				out.append((y as BTraitSynergyData).proto_id)
				break
	return out


func _max_ops(ops: Array, field: String, o: Dictionary, ctx: Variant) -> int:
	var v: int = 0
	for op in ops:
		if String(op.get("op", "")) == "r_act" and String(op.get("field", "")) == field and String(op.get("mode", "")) in ["max", "add", "set"] and _ok(op, o, ctx):
			v = maxi(v, _amt(op.get("n", 0), o, ctx))
	return v


func _mul_ops(ops: Array, field: String, o: Dictionary, ctx: Variant) -> int:
	var m: int = 1
	for op in ops:
		if String(op.get("op", "")) == "r_act" and String(op.get("field", "")) == field and String(op.get("mode", "")) == "mul" and _ok(op, o, ctx):
			m *= _amt(op.get("n", 0), o, ctx)
	return m


## Applies the `r_act` ops of `ops` to act `r` in order (conditions read `r` as it stands). `only` limits the
## fields (empty = all).
func _apply(r: Dictionary, ops: Array, ctx: Dictionary, only: Array) -> void:
	var o: Dictionary = ctx["o"]
	for op in ops:
		if String(op.get("op", "")) != "r_act":
			continue
		var f: String = String(op.get("field", ""))
		if not only.is_empty() and not only.has(f):
			continue
		if not _ok(op, o, ctx, r):
			continue
		var n: int = _amt(op.get("n", 0), o, ctx)
		var cur: int = int(r.get(f, 0)) if not r.get(f) is bool else (1 if r[f] else 0)
		match String(op.get("mode", "")):
			"set":
				r[f] = n
			"add":
				r[f] = maxi(cur, n) if FLAG_FIELDS.has(f) else cur + n
			"max":
				r[f] = maxi(cur, n)
			"mul":
				r[f] = cur * n
