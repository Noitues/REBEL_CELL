class_name TakeoverHit
extends RefCounted
## The damage pipeline of the Takeover fight (ENGINE_ORDER E1; page hitMods, hit, hit0, flip), your
## segment firing (E2 fire, your side), and statuses landing (page giveSt). Content changes the numbers
## through hook rows (TakeoverHooks: damage_mod stages, triggers, rule_mod); the steps and their order
## are the engine's. Page src values: "" (a card or a fire), "virus", "pro" (a corp protocol), "counter",
## "tether" (a carried hit: TETHER, BRITTLE, THORNS), "cm" (COUNTERMEASURE and the guard echoes).

const SRC_VIRUS := "virus"
const SRC_PRO := "pro"
const SRC_COUNTER := "counter"
const SRC_TETHER := "tether"
const SRC_CM := "cm"
## The damage class ADAPT reads (page dmgClass).
const CL_CARD := "card"
const CL_AREA := "area"
const CL_FIRE := "fire"
const CL_VIRUS := "virus"
## Segment types the engine names (protocol types, not content of a scanned kind).
const TYPE_ICE := "ICE"
const TYPE_FIREWALL := "FIREWALL"
const TYPE_CORE := "CORE"
## The player's seal status (sealMine writes it on the segment).
const ST_SEALED := "SEALED"
const ST_STUN := "STUN"
const ST_STUNCD := "STUNCD"
const DUR_USED := "used"
const DUR_COUNT := "count"
## Why a hit did nothing (TakeoverEvent.blk; the view words it).
const BLK_GUARD := "GUARD"
const BLK_BULWARK := "BULWARK"
const BLK_ZERO := "cut to 0"


## Page `hitMods(s, i, d, ev, src)`: a corp segment's incoming damage after the content's modifiers
## (stages hitmods_pre, hitmods_card, hitmods_area) and the FIREBREAK counter cap.
static func hit_mods(s: TakeoverState, i: int, d: int, x: TakeoverOpContext, src: String) -> int:
	var g: TakeoverSegmentState = s.segs[i]
	if g.owner != TakeoverSegmentState.OWNER_CORP or d <= 0:
		return d
	var C: TakeoverContent = x.C
	var card: bool = src == "" and not s.as_hit and s.ph == "play" and x.ev.is_card_act()  # SY30: a bench assist's hit is no card hit
	d = TakeoverHooks.damage(s, C, "hitmods_pre", d, i, src, card, x)
	d = TakeoverHooks.damage(s, C, "hitmods_card", d, i, src, card, x)
	d = TakeoverHooks.damage(s, C, "hitmods_area", d, i, src, card, x)
	if card and String(s.cfg.cnt.get("k", "")) == "firebreak" and int(s.flags.get("nPlayed", 0)) > C.lv("cntFbAfter"):
		for h in s.segs:
			if h.owner == TakeoverSegmentState.OWNER_CORP and h.type == TYPE_FIREWALL:
				d = mini(d, C.lv("cntFbCap"))
				break
	if card and TakeoverG1.on(s):
		d = TakeoverG1.mods(s, i, d, x)  # SY28 (G1b, page g1Mods): the talents' payload damage, last
	return d


## Page `hit(s, i, d, ev, src)`: one hit with its wrappers (GUNNER first hit, the MIRROR counter, the
## area-hit hook, COUNTERMEASURE). Returns the damage dealt.
static func hit(s: TakeoverState, i: int, d: int, x: TakeoverOpContext, src: String = "") -> int:
	var g: TakeoverSegmentState = s.segs[i]
	if g.hp <= 0:
		return 0
	var C: TakeoverContent = x.C
	var ev: TakeoverEvent = x.ev
	# SY28 (G1b, page hit `g1x`): a payload hit on a corp wedge runs the talents' after-hit rules (TakeoverG1.after)
	var g1x: bool = TakeoverG1.on(s) and src == "" and not s.as_hit and s.ph == "play" and ev.is_card_act() and g.owner == TakeoverSegmentState.OWNER_CORP
	var g1mk: bool = g1x and s.marks.has(i)
	if g1x:
		s.g1sig = false
	d = hit_mods(s, i, d, x, src)
	var corp: bool = g.owner == TakeoverSegmentState.OWNER_CORP
	var mir: bool = s.aoe and corp and g.type == TYPE_ICE and String(s.cfg.cnt.get("k", "")) == "mirror"
	if s.cfg.gun_first > 0 and not s.flags.get("gunUsed", false) and src == "" and not s.as_hit and corp and s.ph == "play" and d > 0 and ev.is_card_act():
		s.flags["gunUsed"] = true
		d += s.cfg.gun_first
	var sv: int = -1
	if g.is_ours() and src == SRC_PRO and ev.act_side == TakeoverEvent.SIDE_CORP and ev.act_i >= 0 and int(s.cm.get(i, 0)) != 0:
		sv = ev.act_i
	var r: int = hit0(s, i, d, x, src)
	if g1x and r > 0:
		TakeoverG1.after(s, i, x, g1mk, s.g1sig)
	if s.aoe and r > 0 and corp and g.owner == TakeoverSegmentState.OWNER_CORP and g.hp > 0:
		TakeoverHooks.fire(s, "area_hit", x, i)
	if mir and d > 0:
		for j in TakeoverRules.nb(i):
			if s.segs[j].is_ours():
				var b: String = ev.blk
				hit0(s, j, C.lv("cntMirrorDmg"), x, SRC_CM)
				ev.blk = b
	if sv >= 0 and s.segs[sv].owner == TakeoverSegmentState.OWNER_CORP and s.segs[sv].hp > 0:
		var blk: String = ev.blk
		var pa: Array = ev.push_act(TakeoverEvent.SIDE_US, i, s.segs[i].type)
		hit0(s, sv, int(s.cm[i]), x, SRC_CM)
		ev.pop_act(pa)
		ev.blk = blk
	return r


## Page `hit0(s, i, d, ev, src)`: seals, the protocol and shield adjustments, HEATSINK / BLACKOUT, BULWARK,
## GUARD, the HACKER spoof, ADAPT, then the damage and its carries (TETHER, BRITTLE, THORNS hooks); a segment
## at 0 integrity changes owner. Returns the damage dealt.
static func hit0(s: TakeoverState, i: int, d: int, x: TakeoverOpContext, src: String) -> int:
	var g: TakeoverSegmentState = s.segs[i]
	if g.hp <= 0:
		return 0
	var C: TakeoverContent = x.C
	var ev: TakeoverEvent = x.ev
	var mine: bool = g.is_ours()
	var hostile: bool = mine and (src == SRC_PRO or src == SRC_COUNTER)
	ev.blk = ""
	if not mine and TakeoverEffects.is_sealed(s, i):
		ev.blk = ST_SEALED
		ev.add_stop(0, TakeoverEvent.STOP_SEAL, i, d)
		return 0
	if mine and d > 0 and is_ps(s, i) and (src == SRC_PRO or src == SRC_COUNTER or src == SRC_VIRUS):
		ev.blk = ST_SEALED
		ev.add_stop(0, TakeoverEvent.STOP_SEAL, i, d)
		ps_pay(s, i)
		return 0
	if hostile and src == SRC_PRO:
		d += s.esc_d
		d = TakeoverHooks.damage(s, C, "hit0_protocol", d, i, src, false, x)
	if src != SRC_VIRUS and src != SRC_TETHER and not (s.aoe and s.cfg.shield_aoe == 0):
		var d_in: int = d
		d = TakeoverHooks.damage(s, C, "hit0_shield", d, i, src, false, x)
		if d < d_in:
			ev.add_stop(0, TakeoverEvent.STOP_FIREWALL, i, d_in - d)
	if hostile:
		d = TakeoverHooks.damage(s, C, "hit0_ours", d, i, src, false, x)
		if src == SRC_PRO and s.blackout:
			d -= 1
	var breach: bool = TakeoverRules.cnt_key(s, "breach")
	var ignore: bool = bool(s.flags.get("ignoreBlock", false))
	if mine and s.bulwark > 0 and not ignore and not breach:
		d -= s.bulwark
	if hostile and int(s.guard.get(i, 0)) > 0 and d > 0 and not ignore and not breach:
		s.guard[i] = int(s.guard[i]) - 1
		ev.blk = BLK_GUARD
		ev.gb.append({"i": i, "d": d})
		var gx: TakeoverOpContext = x.derive(i)
		gx.attacker = ev.act_i if ev.act_side == TakeoverEvent.SIDE_CORP else -1
		var blk: String = ev.blk
		TakeoverTrig2.on_block(s, x)  # SY35 (THORNCOAT)
		TakeoverHooks.fire(s, "guard_block", gx, i)
		ev.blk = blk
		var paid: Dictionary = s.flags.get("gpaid", {})
		if s.cfg.guard_refund > 0 and not paid.has(i):
			paid[i] = true
			s.flags["gpaid"] = paid
			s.bonus_e += s.cfg.guard_refund
		return 0
	if hostile and src == SRC_PRO and s.cfg.hack_spoof > 0 and not s.flags.get("spoofUsed", false) and d > 0:
		s.flags["spoofUsed"] = true
		d -= s.cfg.hack_spoof
	if d <= 0:
		ev.blk = BLK_BULWARK if s.bulwark > 0 and mine else BLK_ZERO
		if ev.blk == BLK_BULWARK:
			ev.add_stop(0, TakeoverEvent.STOP_BULWARK, i, s.bulwark)
		return 0
	if not mine:
		var cl: String = dmg_class(s, x, src)
		d = TakeoverHooks.damage(s, C, "hit0_corp", d, i, src, false, x, cl)
		if cl != "":
			var by: Dictionary = s.flags.get("dmgBy", {})
			by[cl] = int(by.get(cl, 0)) + d
			s.flags["dmgBy"] = by
		var ht: Dictionary = s.flags.get("hitT", {})
		ht[i] = 1
		s.flags["hitT"] = ht
		var ds: Dictionary = s.flags.get("dmgSeg", {})
		ds[i] = int(ds.get(i, 0)) + d
		s.flags["dmgSeg"] = ds
	g.hp -= d
	if not mine and not s.flags.get("inTe", false):
		var tx: TakeoverOpContext = x.derive(i)
		tx.hit_dmg = d
		_carry(s, "hit.taken", tx, i)
		if g.hp < 0:
			tx.overkill = -g.hp
			_carry(s, "hit.overkill", tx, i)
	if mine and src == SRC_PRO and not s.flags.get("inTe", false) and ev.act_side == TakeoverEvent.SIDE_CORP and ev.act_i >= 0:
		var t: int = ev.act_i
		if s.segs[t].owner == TakeoverSegmentState.OWNER_CORP and s.segs[t].hp > 0:
			var ax: TakeoverOpContext = x.derive(i)
			ax.attacker = t
			_carry(s, "hit.protocol_on_ours", ax, i)
	if g.hp <= 0:
		flip(s, i, x)
	return d


## Page `dmgClass(s, ev, src)`: card | area | fire | virus, "" for the others.
static func dmg_class(s: TakeoverState, x: TakeoverOpContext, src: String) -> String:
	if src == SRC_VIRUS:
		return CL_VIRUS
	if src != "":
		return ""
	if s.aoe:
		return CL_AREA
	if x.ev.act_side == TakeoverEvent.SIDE_US:
		return CL_CARD if x.ev.act_i == -1 else CL_FIRE
	return ""


## Page `flip(s, i, ev)`: segment i changes owner (yours <-> the corp's) at flipHp; the take / lose hooks run.
static func flip(s: TakeoverState, i: int, x: TakeoverOpContext) -> void:
	var g: TakeoverSegmentState = s.segs[i]
	var C: TakeoverContent = x.C
	var ev: TakeoverEvent = x.ev
	var had: int = g.virus
	if g.is_ours() and is_ps(s, i):
		return
	if g.is_ours():
		TakeoverTrig2.on_lose(s, x)  # SY35 (EMITTER)
		TakeoverHooks.fire(s, "lose_seg", x, i)
	s.marks.erase(i)
	var keep: Array = []
	for c in s.charges:
		if int(c["i"]) != i:
			keep.append(c)
	s.charges = keep
	g.owner = TakeoverSegmentState.OWNER_CORP if g.is_ours() else TakeoverSegmentState.OWNER_US
	g.hp = s.cfg.flip_hp + (s.cfg.esc_hp * s.esc_steps if g.owner == TakeoverSegmentState.OWNER_CORP and s.cfg.esc_flip != 0 else 0)
	g.virus = 0
	g.st = {}
	if g.is_ours():
		var add: int = TakeoverHooks.rule_n(s, C, "take_hp_add")
		if add != 0:
			g.hp = maxi(1, g.hp + add)
	ev.flips.append(i)
	if s.ph == "end":
		ev.fresh.append(i)
		if not g.is_ours():
			ev.cause[i] = ev.src
	if not g.is_ours():
		return
	ev.took.append(i)
	if TakeoverG1.on(s) and int(s.cfg.g1.get("head", 0)) > 0 and not s.g1_head_done:  # SY28 HEADHUNTER: the first take pays
		s.g1_head_done = true
		s.g1cr += int(s.cfg.g1["head"])
	if s.ph == "end":
		s.bonus_e += s.cfg.chain_energy
	else:
		s.en += s.cfg.chain_energy
		s.chain += 1
		s.chain_e += s.cfg.chain_energy
		s.flags["best"] = maxi(int(s.flags.get("best", 0)), s.chain)
	TakeoverHooks.fire(s, "take", x, i)
	if had > 0:
		TakeoverHooks.fire(s, "take_virus", x, i)
	if s.cfg.sap_first_hp > 0 and not s.flags.get("sapDone", false):
		s.flags["sapDone"] = true
		g.hp += s.cfg.sap_first_hp
	if s.cfg.boss and g.type == TYPE_CORE and not s.flags.get("coreDone", false):
		core_disarm(s)


## Page `coreDisarm`: the corp type with the most corp segments left (ties by name) is disarmed for good.
static func core_disarm(s: TakeoverState) -> void:
	s.flags["coreDone"] = true
	var c: Dictionary = {}
	for g in s.segs:
		if g.owner == TakeoverSegmentState.OWNER_CORP and g.type != TYPE_CORE:
			c[g.type] = int(c.get(g.type, 0)) + 1
	if c.is_empty():
		return
	var ks: Array = ProtoNum.sort_total(c.keys(), func(k: String) -> int: return -int(c[k]), func(k: String) -> String: return k)
	s.perm_dis.append(ks[0])


## Page `fire(s, i, ev)`: your segment's type's fire rows run (protocol `fire` ops), with `i` as self; a corp
## segment runs its protocol (TakeoverResolver.proto). A sealed segment of yours, or one taken during this END
## TURN, does not fire.
static func fire(s: TakeoverState, i: int, x: TakeoverOpContext) -> void:
	var g: TakeoverSegmentState = s.segs[i]
	var ev: TakeoverEvent = x.ev
	if g.is_ours() and is_ps(s, i):
		return
	if s.ph == "end" and ev.fresh.has(i):
		return
	ev.fired.append(i)
	if not g.is_ours():
		TakeoverResolver.proto(s, i, x)
		return
	TakeoverTrig2.on_fire(s, x, i)  # SY35 (CORTEX)
	var pa: Array = ev.push_act(TakeoverEvent.SIDE_US, i, g.type)
	var fx: TakeoverOpContext = x.derive(i)
	var ops: Dictionary = (x.C.protocols[g.type] as BProtocolData).ops
	TakeoverEffects.run(s, ops.get("fire", []), fx)
	ev.pop_act(pa)


## Page `spikeFire`: your segment fires once; nothing it does starts another spike (ev.in_spike).
static func spike_fire(s: TakeoverState, i: int, x: TakeoverOpContext) -> void:
	x.ev.in_spike = true
	fire(s, i, x)
	x.ev.in_spike = false


## Page `giveSt(s, h, id, n, ev)`: `n` stacks of status `st` on segment `h` (or the runner when h is -1).
## Content blocks (status_block) and extends (status_extend) it; the status's duration rule sets the stacks.
## Returns true when it landed. A negative n removes that many stacks (none below 0).
static func give_status(s: TakeoverState, h: int, st: String, n: int, x: TakeoverOpContext) -> bool:
	var C: TakeoverContent = x.C
	var d: BStatusData = C.statuses.get(st, null)
	if d == null:
		return false
	if n < 0:
		var bag: Dictionary = s.rs if h < 0 else s.segs[h].st
		if int(bag.get(st, 0)) > 0:
			bag[st] = int(bag[st]) + n
			if int(bag[st]) <= 0:
				bag.erase(st)
		return true
	if n <= 0:
		return false
	for e in TakeoverHooks.rows(s, C, "rule_mod", "status_block"):
		if (e["row"].get("sts", []) as Array).has(st):
			return false
	if h >= 0:
		for e in TakeoverHooks.rows(s, C, "status_extend", ""):
			if (e["row"].get("sts", []) as Array).has(st):
				n += int(TakeoverAmt.value(e["row"]["n"], x, C))
	if d.holder == "seg":
		if h < 0 or h >= s.segs.size():
			return false
		var g: TakeoverSegmentState = s.segs[h]
		if g.hp <= 0:
			return false
		if st != ST_SEALED and TakeoverEffects.is_sealed(s, h):
			return false
		if st == ST_STUN and (int(g.st.get(ST_STUN, 0)) > 0 or int(g.st.get(ST_STUNCD, 0)) > 0):
			return false
		g.st[st] = 1 if d.duration_rule == DUR_USED else (n if d.duration_rule == DUR_COUNT else int(g.st.get(st, 0)) + n)
		return true
	if d.holder == "runner":
		s.rs[st] = int(s.rs.get(st, 0)) + n
		return true
	return false


## Page `isPS(s, i)`: your segment is under your own SEAL, or (SY26, W2 qSealed) under the AUTOCLAVE quarantine.
static func is_ps(s: TakeoverState, i: int) -> bool:
	return (s.flags.get("ps", []) as Array).has(i) or TakeoverBoss1.q_sealed(s, i)


## Page `psPay`: a seal with a pay rider gives its energy for an absorbed hit.
static func ps_pay(s: TakeoverState, i: int) -> void:
	var pay: Dictionary = s.flags.get("psPay", {})
	if not pay.has(i):
		return
	var p: Array = pay[i]
	if int(p[1]) > 0:
		s.bonus_e += int(p[0])
		pay[i] = [int(p[0]), int(p[1]) - 1]
		s.flags["psPay"] = pay


static func _carry(s: TakeoverState, on: String, x: TakeoverOpContext, i: int) -> void:
	s.flags["inTe"] = true
	TakeoverHooks.fire(s, on, x, i)
	s.flags.erase("inTe")


## Page `fireCharges(s, ev, list)`: each charge goes off (the charge_repeat rows: n more times each): a bomb on
## a corp segment hits it (an area hit) and splashes its reachable corp neighbors; a lock on yours heals it and
## clears its virus. The charge_dmg_add rows add to both.
static func fire_charges(s: TakeoverState, list: Array, x: TakeoverOpContext) -> void:
	var C: TakeoverContent = x.C
	var db: int = TakeoverHooks.rule_n(s, C, "charge_dmg_add")
	var reps: int = maxi(1, TakeoverHooks.rule_n(s, C, "charge_repeat"))
	var ev: TakeoverEvent = x.ev
	for c in list:
		for r in reps:
			var i: int = int(c["i"])
			var g: TakeoverSegmentState = s.segs[i]
			TakeoverCharge.detonate(s, x, c)  # SY19 (chargeState): hook charge.detonate
			var pa: Array = ev.push_act(TakeoverEvent.SIDE_US, i, g.type)
			if String(c["k"]) == "bomb" and g.owner == TakeoverSegmentState.OWNER_CORP:
				var a0: bool = s.aoe
				s.aoe = true
				var g1f: int = int(s.cfg.g1.get("fuse", 0))  # SY28 FUSE, then SHRAPNEL (page g1Bomb)
				hit(s, i, int(c["dmg"]) + db + g1f, x)
				if TakeoverG1.on(s):
					TakeoverG1.bomb(s, i, x, int(c["dmg"]) + db + g1f)
				if int(c.get("sp", 0)) > 0:
					for j in TakeoverRules.nbx(s, i, "p"):
						if s.segs[j].owner == TakeoverSegmentState.OWNER_CORP:
							hit(s, j, int(c["sp"]), x)
				s.aoe = a0
			elif String(c["k"]) == "lock" and g.is_ours():
				g.hp += int(c["hp"]) + db
				g.virus = 0
			ev.pop_act(pa)
