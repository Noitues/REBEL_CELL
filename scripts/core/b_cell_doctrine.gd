class_name BCellDoctrine
extends RefCounted
## PCW1 (designer 2026-11-28, CELL_AND_ARCHIVE_PLAN Part 1 B and C): the cell-wide layer of a Campaign B campaign.
## - /root damage: HQ integrity is the /root wheel's wedges (hq_max of them); each point lost cracks one wedge, picked on a stream of its
##   own (the campaign seed and the cracks so far; ties by index), so no other stream moves. A repair mends the wedge the player picks
##   (`ws:repair:W`, `shop:hq:W`), any other repair the lowest-index cracked wedge first (`sync`).
## - Doctrine: every slot is open from the start (PHB2); milestones (BCellConfigData.milestones) each offer a pick of doctrine stickers; a sticker goes on any free
##   wedge; a combo turns on while its two parts (sharing a tag) sit on touching, uncracked wedges; a cracked wedge switches its sticker
##   off until it is repaired.
## - BENCH talents: a talent listed in BCellConfigData.bench_talents gives its effect after each netrun while its operative is benched.
## Doctrine and bench rules apply in city mode only (`on`); the prototype goldens never see them. Every rule is a pure function of the
## campaign state, so a replay of the inputs (the save) rebuilds it.

const WHY_DOC := "doctrine_refused"
const MOVE_PICK := "pick"
const MOVE_MOVE := "move"
## Stream salts (crack picks, milestone offers).
const SALT_CRACK := 0x0D0C7
const SALT_OFFER := 0x0D0C8
## SY29 (G2, lever scope2): the stickers that were not on /root before G2 are offered at scope2 1 only (no `effects_old`); SCORCHED EARTH and
## the LEAK combo kept their v68-3 shape in the page, not in the export (G2 exports the shipped scope2 1 values): at scope2 0 SCORCHED EARTH
## is the v61 `scorch` bank (the K3 proposal faces are never read) and LEAK is the combo of GHOST PROTOCOL + OPEN SOURCE (both INFO).
const ID_SCORCHED := "b_cell_doctrine_scorched"
const ID_LEAK := "b_cell_doctrine_leak"
const LEAK_COMBO: Array[String] = ["b_cell_doctrine_ghost", "b_cell_doctrine_open_source"]
## The proto ids the G2 campaign rules are read by (page `docOn(C, pid)`).
const PID_EARLY_WARNING := "EARLY_WARNING"
const PID_SUPPLY_LINES := "SUPPLY_LINES"
const PID_DEEP_BENCH := "DEEP_BENCH"
const PID_SAFEHOUSE := "SAFEHOUSE"
const PID_BLACK_BUDGET := "BLACK_BUDGET"
const PID_HARDLINE := "HARDLINE"
const PID_ENTRENCH := "ENTRENCH"
const PID_GHOST := "GHOST_PROTOCOL"
const PID_SCORCHED := "SCORCHED_EARTH"
## The G2 effects whose key in `doc_fx` is the effect itself (the rules that existed before G2); every other sticker adds `d:<proto id>`.
const S2_KEYED_BY_EFFECT: Array[String] = [BCellDoctrineData.FX_REWARD_CARDS, BCellDoctrineData.FX_ROUTE_PREVIEW, BCellDoctrineData.FX_BENCH_XP_PCT]

static var _docs: Dictionary = {}
static var _ids: Array = []

var _w: WeakRef = null
var g: BCampaignSession:
	get:
		return _w.get_ref() as BCampaignSession
var cfg: BCellConfigData = null


static func make(p_g: BCampaignSession) -> BCellDoctrine:
	var d := BCellDoctrine.new()
	d._w = weakref(p_g)
	d.cfg = BCellConfigData.shipped()
	return d


## Every doctrine sticker (content id -> BCellDoctrineData), loaded once.
static func docs() -> Dictionary:
	if _docs.is_empty():
		var names: Array = Array(DirAccess.get_files_at(BCellConfigData.DOCTRINE_DIR))
		for f in names:
			var fn: String = String(f).trim_suffix(".remap")
			if fn.ends_with(".tres"):
				var r: BCellDoctrineData = load(BCellConfigData.DOCTRINE_DIR.path_join(fn)) as BCellDoctrineData
				if r != null:
					_docs[String(r.id)] = r
		_ids = _docs.keys()
		IdSort.sort_ids(_ids)
	return _docs


## Content ids in id order.
static func ids() -> Array:
	docs()
	return _ids


## The doctrine sticker `id`, or null.
static func doc_of(id: String) -> BCellDoctrineData:
	return docs().get(id, null) as BCellDoctrineData


## Problems across the stickers: each one's own, and every combo's parts exist, are pick stickers and share a tag.
static func check_all() -> PackedStringArray:
	var errors := PackedStringArray()
	for id in ids():
		var d: BCellDoctrineData = docs()[id]
		errors.append_array(d.validate())
		if d.is_combo():
			var a: BCellDoctrineData = doc_of(d.combo_of[0])
			var b: BCellDoctrineData = doc_of(d.combo_of[1]) if d.combo_of.size() > 1 else null
			if a == null or b == null or a.is_combo() or b.is_combo():
				errors.append("Cell doctrine %s: its parts must be two pick stickers." % id)
			elif not _share_tag(a, b):
				errors.append("Cell doctrine %s: its parts share no tag." % id)
	return errors


static func _share_tag(a: BCellDoctrineData, b: BCellDoctrineData) -> bool:
	for t in a.tags:
		if b.tags.has(t):
			return true
	return false


func _c() -> BCampaignState:
	return g.c


## SY29 (page `CL.scope2`): the twelve doctrines are campaign rules only.
func s2() -> bool:
	return g.cc.scope2 != 0


## SY29: the two parts of a combo sticker now (page `d.combo_of`: [] at scope2 1, where LEAK is a plain sticker).
func combo_parts(d: BCellDoctrineData) -> PackedStringArray:
	if s2():
		return PackedStringArray()
	if String(d.id) == ID_LEAK:
		return PackedStringArray(LEAK_COMBO)
	return d.combo_of


## SY29: a sticker only G2 has (the five new campaign stickers); offered at scope2 1 only.
static func s2_only(d: BCellDoctrineData) -> bool:
	return d.effects_old.is_empty()


## SY29 (page `docOn(C, pid)`): the sticker with proto id `pid` is on (scope2 1, the layer on, on an uncracked wedge).
func doc_on(pid: String) -> bool:
	return s2() and on() and fx("d:" + pid) > 0


## The doctrine and bench rules apply (a city-mode campaign with the layer on).
func on() -> bool:
	return g.paired() and cfg.doctrine_on


# ------------------------------------------------------------------------------------------------ /root damage

## The crack stream's seed: the campaign seed and the cracks so far.
static func crack_seed(c_seed: int, hits: int) -> int:
	return ProtoNum.to_int32(ProtoNum.imul(c_seed, ProtoNum.to_int32(0x9E3779B1)) ^ ProtoNum.imul(hits + 1, ProtoNum.to_int32(0x85EBCA6B)) ^ SALT_CRACK)


## Keeps the cracked wedges equal to the integrity lost: new damage cracks seeded picks among the whole wedges (index order), a repair
## nobody aimed mends the lowest-index cracked wedge first. Called after every move.
func sync() -> void:
	var C := _c()
	var want: int = clampi(C.hq_max - C.hq_hp, 0, C.hq_max)
	while C.root_dmg.size() > want:
		C.root_dmg.remove_at(0)
	while C.root_dmg.size() < want:
		var whole: Array[int] = []
		for i in C.hq_max:
			if not C.root_dmg.has(i):
				whole.append(i)
		var rng := ProtoRng.from_state(crack_seed(C.seed, C.root_hits))
		C.root_dmg.append(whole[rng.next_below(whole.size())])
		C.root_hits += 1
		IdSort.sort_ids(C.root_dmg)
	if C.mend_q > C.root_dmg.size():
		C.mend_q = C.root_dmg.size()


## The wedge `w` is cracked.
func cracked(w: int) -> bool:
	return _c().root_dmg.has(w)


## SY12 (page `aimOn`): an aimed /root repair is offered at gap1129 0 (v56) and, at gap1129 1, only with the lever aimRepair.
func aim_on() -> bool:
	return g.cc.gap1129 == 0 or g.cc.aim_repair != 0


## Why a repair aimed at wedge `x` is refused ({} = legal; "" = no aim, the lowest-index wedge).
func repair_why(x: String) -> Dictionary:
	if x == "":
		return {}
	if not aim_on():
		return {"ok": false, "why": WHY_DOC, "rule": "repair_not_aimed", "wedge": x}
	if not x.is_valid_int() or not cracked(int(x)):
		return {"ok": false, "why": WHY_DOC, "rule": "wedge_not_cracked", "wedge": x}
	return {}


## PK1 / SY14 (K4 C, page botRepair): the wedge a bot aims a repair at: the lowest-index cracked wedge that holds a doctrine sticker (that
## sticker is off until it is mended); -1 = no aim, a plain repair (which mends the lowest cracked wedge). A fixed order, no valuation.
func repair_target() -> int:
	var C := _c()
	for w in C.root_dmg:
		if C.doc.has(w):
			return int(w)
	return -1


## A repair aimed at wedge `x` mends it first (the rest of the repair goes lowest index first at `sync`).
func repair_aim(x: String) -> void:
	if x != "" and aim_on() and x.is_valid_int():
		_c().root_dmg.erase(int(x))


## The wedges a repair of `n` aimed at `x` mends, in order (preview == result: `repair_aim` then `sync`).
func repair_preview(x: String, n: int) -> Array[int]:
	var out: Array[int] = []
	var left: Array[int] = _c().root_dmg.duplicate()
	if x != "" and aim_on() and x.is_valid_int() and left.has(int(x)) and n > 0:
		out.append(int(x))
		left.erase(int(x))
	while out.size() < n and not left.is_empty():
		out.append(left.pop_front())
	return out


# ------------------------------------------------------------------------------------------------ doctrine

## PHB2 (designer 2026-11-29): every doctrine slot on /root is open from the start (slots_max of them, never more than the wedges); the
## milestones decide when a PICK is offered, not whether a wedge may hold one. Derived, so an old save loads with its slots open.
func slots() -> int:
	return mini(cfg.slots_max, maxi(1, _c().hq_max))


## Recomputes the active effects and combos (a cracked wedge's sticker is off; a combo needs both parts on touching whole wedges).
func refresh() -> void:
	var C := _c()
	C.doc_fx = {}
	C.doc_combos = []
	if not on():
		return
	var on_at: Dictionary = {}
	var ws: Array = C.doc.keys()
	IdSort.sort_ids(ws)
	for w in ws:
		if cracked(int(w)):
			continue
		var d: BCellDoctrineData = doc_of(String(C.doc[w]))
		if d == null:
			continue
		on_at[int(w)] = String(d.id)
		_add_fx(C, d)
	for id in ids():
		if not offered(String(id)):  # page `for(const id of cellIds())`
			continue
		var d: BCellDoctrineData = docs()[id]
		var parts: PackedStringArray = combo_parts(d)
		if parts.is_empty():
			continue
		for w in ws:
			var a: int = int(w)
			var b: int = (a + 1) % maxi(1, C.hq_max)
			if on_at.has(a) and on_at.has(b) and (
					(on_at[a] == parts[0] and on_at[b] == parts[1]) or (on_at[a] == parts[1] and on_at[b] == parts[0])):
				C.doc_combos.append({"id": String(id), "wedges": [a, b]})
				_add_fx(C, d)
				break


## The effect key of one sticker (the v53 single effect).
static func fx_key(d: BCellDoctrineData) -> String:
	return d.effect if d.effect != BCellDoctrineData.FX_RAID_LEVER else "lever:" + d.lever


## SY20 (page `c1Key`): the effect key of one face effect: `lever:<raid lever>`, `open:<build tag>` or the old effect id.
static func face_key(e: Dictionary) -> String:
	var eff: String = String(e["effect"])
	if eff == BCellDoctrineData.FX_RAID_LEVER:
		return "lever:" + String(e["lever"])
	if eff == BCellDoctrineData.FX_OPEN:
		return "open:" + String(e["open_tag"])
	return eff


## SY20 (page `cellAddFx`): at gapC1 1 a sticker adds EVERY effect of its two faces (a new face only while its switch c1Net / c1Raid is
## on; the kept face is the sticker's old effect); SCORCHED EARTH (the K3 proposal, not ported) keeps its v61 effect at both values.
## At gapC1 0 the old single effect, as before.
func _add_fx(C: BCampaignState, d: BCellDoctrineData) -> void:
	if s2():  # SY29 (page `d.s2.fx`): the sticker's one campaign rule; nothing reaches a fight cfg, a raid roster or a raid lever
		var key: String = d.effect if S2_KEYED_BY_EFFECT.has(d.effect) else "d:" + d.proto_id
		C.doc_fx[key] = int(C.doc_fx.get(key, 0)) + d.amount
		return
	if String(d.id) == ID_SCORCHED:  # the K3 proposal is not ported: its v61 effect at both gapC1 values
		C.doc_fx[BCellDoctrineData.FX_SCORCH] = int(C.doc_fx.get(BCellDoctrineData.FX_SCORCH, 0)) + 1
		return
	if g.cc.gap_c1 != 0:
		for e in d.effects_old:
			var net: bool = String(e["face"]) == BCellDoctrineData.FACE_NETRUN
			if not bool(e.get("kept", false)) and (g.cc.c1_net == 0 if net else g.cc.c1_raid == 0):
				continue
			var fk: String = face_key(e)
			C.doc_fx[fk] = int(C.doc_fx.get(fk, 0)) + int(e["amount"])
		return
	for e in d.effects_old:  # gapC1 0: the v53 single effect = the kept face
		if bool(e.get("kept", false)):
			var k: String = face_key(e)
			C.doc_fx[k] = int(C.doc_fx.get(k, 0)) + int(e["amount"])
			return


## SY20 (page `text` getter): the one-line text of both faces at gapC1 1, the v53 text at 0 (and for the held proposal).
func text_of(d: BCellDoctrineData) -> String:
	return d.text if s2() else d.text_old


## The TextDb field a view reads for the doctrine line (`text` at gapC1 1, `text_old` at 0).
func text_field(d: BCellDoctrineData) -> String:
	return "text" if s2() else "text_old"


## SY8: the page's digest `cell` block (replay_golden.js digestOf, V53): /root damage, stickers, milestones, effect totals, combos, bench.
func digest() -> Dictionary:
	var C := _c()
	var ws: Array = C.doc.keys()
	IdSort.sort_ids(ws)
	var doc_parts: PackedStringArray = PackedStringArray()
	for w in ws:
		doc_parts.append("%d:%s" % [int(w), String(C.doc[w])])
	var fxd: Dictionary = {}
	for k in C.doc_fx.keys():
		fxd[String(k)] = int(C.doc_fx[k])
	var combos: Array = []
	for cb in C.doc_combos:
		combos.append("%s@%d-%d" % [cb["id"], int(cb["wedges"][0]), int(cb["wedges"][1])])
	var out: Dictionary = {"root_dmg": Array(C.root_dmg), "root_hits": C.root_hits, "doc": ",".join(doc_parts), "doc_ms": Array(C.doc_ms),
		"doc_offer": Array(C.doc_offer), "doc_q": C.doc_q, "doc_runs": C.doc_runs, "doc_held": C.doc_held, "scorch": C.scorch,
		"fx": fxd, "combos": combos, "bench": Array(C.bench)}
	if C.mend_q > 0:
		out["mq"] = C.mend_q  # SY28d: only a waiting MENDER pick writes it (wheel2 0 never does)
	return out


## The active total of effect `k` (0 = off).
func fx(k: String) -> int:
	return int(_c().doc_fx.get(k, 0))


## The milestone `m` ("kind:n") holds now.
func milestone_met(m: String) -> bool:
	var C := _c()
	var q: PackedStringArray = m.split(":")
	var n: int = int(q[1])
	match q[0]:
		BCellConfigData.MS_TIER:
			for s in C.sites:
				if int(s.get("tier", 0)) == n and String(s.get("state", "")) == "claimed":
					return true
			return false
		BCellConfigData.MS_HELD:
			return C.doc_held >= n
		BCellConfigData.MS_HACK:
			return C.hacks.size() >= n
		BCellConfigData.MS_NETRUNS:
			return C.doc_runs >= n
	return false


## Raises the milestones met (config order; never lowered); each queues a pick; opens the next pick when none is open.
func check_milestones() -> void:
	if not on():
		return
	var C := _c()
	for m in cfg.milestones:
		if not C.doc_ms.has(m) and C.doc_ms.size() < cfg.slots_max and milestone_met(m):
			C.doc_ms.append(m)
			C.doc_q += 1
	while C.doc_offer.is_empty() and C.doc_q > 0:
		C.doc_q -= 1
		C.doc_offer = roll_offer()


## The offer seed: the campaign seed and the milestones reached.
static func offer_seed(c_seed: int, n: int) -> int:
	return ProtoNum.to_int32(ProtoNum.imul(c_seed, ProtoNum.to_int32(0x9E3779B1)) ^ ProtoNum.imul(n + 1, ProtoNum.to_int32(0xC2B2AE35)) ^ SALT_OFFER)


## SY12 (page `cellIds`): a sticker the 1129 gap pass added is offered only while the campaign lever gap1129 is on.
func offered(id: String) -> bool:
	var d: BCellDoctrineData = docs()[id]
	if s2_only(d) and not s2():  # SY29 (page `cellIds`): the five G2 stickers need scope2
		return false
	return not d.new_1129 or g.cc.gap1129 != 0


## A pick of up to pick_n pick stickers not on /root yet (id order shuffled on the offer stream).
func roll_offer() -> PackedStringArray:
	var C := _c()
	var pool: Array = []
	var placed: Array = C.doc.values()
	for id in ids():
		if not offered(id):
			continue
		if combo_parts(docs()[id] as BCellDoctrineData).is_empty() and not placed.has(id):
			pool.append(id)
	ProtoRng.from_state(offer_seed(C.seed, C.doc_ms.size())).shuffle(pool)
	return PackedStringArray(pool.slice(0, cfg.pick_n))


## Why doctrine move `b` (`pick:N@W`, `move:A@B`) is refused ({} = legal). Pure (preview == result).
func why(b: String) -> Dictionary:
	if not on():
		return _no("doctrine_off")
	var C := _c()
	var p: Dictionary = parse(b)
	if p.is_empty():
		return _no("not_a_doctrine_move", {"move": b})
	var to: int = int(p["to"])
	if to < 0 or to >= C.hq_max:
		return _no("no_such_wedge", {"wedge": to})
	if C.doc.has(to):
		return _no("wedge_taken", {"wedge": to})
	if String(p["k"]) == MOVE_PICK:
		var i: int = int(p["i"])
		if i < 0 or i >= C.doc_offer.size():
			return _no("not_offered", {"pick": i})
		return {}
	if not C.doc.has(int(p["i"])):
		return _no("no_sticker", {"wedge": p["i"]})
	return {}


## Parses `pick:N@W` / `move:A@B`: {k, i, to}; {} = not a doctrine move.
static func parse(b: String) -> Dictionary:
	var q: PackedStringArray = b.split(":")
	if q.size() != 2 or (q[0] != MOVE_PICK and q[0] != MOVE_MOVE):
		return {}
	var r: PackedStringArray = q[1].split("@")
	if r.size() != 2 or not r[0].is_valid_int() or not r[1].is_valid_int():
		return {}
	return {"k": q[0], "i": int(r[0]), "to": int(r[1])}


## Doctrine move `b`: a pick goes on its wedge (the next waiting pick opens); a placed sticker moves to a free wedge (HQ only, free).
func move(b: String) -> Dictionary:
	var w: Dictionary = why(b)
	if not w.is_empty():
		return w
	var C := _c()
	var p: Dictionary = parse(b)
	if String(p["k"]) == MOVE_PICK:
		C.doc[int(p["to"])] = C.doc_offer[int(p["i"])]
		C.doc_offer = PackedStringArray()
		check_milestones()
	else:
		C.doc[int(p["to"])] = C.doc[int(p["i"])]
		C.doc.erase(int(p["i"]))
	refresh()
	return {"ok": true}


func _no(rule: String, extra: Dictionary = {}) -> Dictionary:
	var r: Dictionary = {"ok": false, "why": WHY_DOC, "rule": rule}
	r.merge(extra)
	return r


## LEAK: the next queued raid's route as the raid will build it ({} = LEAK off; {queued: false} = no raid queued). Pure: the route
## draws on its own seeded stream (raid_source_seed), nothing moves.
func leak_route() -> Dictionary:
	if fx(BCellDoctrineData.FX_ROUTE_PREVIEW) <= 0:
		return {}
	var C := _c()
	if C.raid_q.is_empty():
		if s2():  # SY29 (page cellLeak): the route of the raid at the next unfired Heat threshold, before it is queued
			var nx: Dictionary = g.raid.next_thr()
			if nx.is_empty():
				return {"queued": false}
			return {"queued": false, "early": true, "mark": int(nx["mark"]), "route": g.raid.route_for(int(nx["mark"]))}
		return {"queued": false}
	return {"queued": true, "route": g.raid.route_for(int(C.raid_q[0]))}


# ------------------------------------------------------------------------------------------------ hooks

## After a completed (claimed) netrun: the count, then each benched operative's BENCH talents (crew order, talent order).
## Returns the bench effects applied [{cs, tal, effect, n}] (the view's record).
func after_netrun(took: Array = []) -> Array:
	var out: Array = []
	if not on():
		return out
	var C := _c()
	C.doc_runs += 1
	return bench_pay(took)


## Page `cellBenchPay(C)`: each benched operative's BENCH talents pay (crew order, talent order). Returns [{cs, tal, effect, n}].
func bench_pay(took: Array = []) -> Array:
	var out: Array = []
	var C := _c()
	for o in C.crew:
		if not g.is_benched(o.id):
			continue
		for t in o.tal:
			var e: Dictionary = bench_of(t)
			if e.is_empty():
				continue
			var n: int = int(e["n"])
			match String(e["effect"]):
				BCellConfigData.BENCH_XP_ACTIVE:
					if C.w2 != 0:  # SY28d (page cellBenchOne): wheel2 FAST LEARNER, the operatives that took part
						for a in C.crew:
							if took.has(a.id) and not g.is_benched(a.id):
								a.xp += n
					else:
						for a in g.active_crew():
							a.xp += n
				BCellConfigData.BENCH_CREDITS:
					C.credits += n
				BCellConfigData.BENCH_REPAIR:
					if C.w2 != 0:
						mend_queue(n)  # SY28d: wheel2 MENDER, a pick when more than one wedge is cracked
					else:
						C.hq_hp = mini(C.hq_max, C.hq_hp + n)
			out.append({"cs": o.cs, "tal": t, "effect": e["effect"], "n": n})
	return out


## SY28d (page cellMendQ): `n` MENDER repairs. With no cracked wedge free of a waiting pick nothing happens; exactly one (and no
## pick waiting) is mended at once; more = one more waiting pick (mend_q) for the move mend:W. Cell doctrine off: plain HQ integrity.
func mend_queue(n: int) -> void:
	var C := _c()
	if not on():
		C.hq_hp = mini(C.hq_max, C.hq_hp + n)
		return
	for _i in n:
		sync()
		var free: int = C.root_dmg.size() - C.mend_q
		if free <= 0:
			break
		if free == 1 and C.mend_q == 0:
			repair_aim(str(C.root_dmg[0]))
			C.hq_hp = mini(C.hq_max, C.hq_hp + 1)
			sync()
		else:
			C.mend_q += 1


## SY28d (page cellMendWhy): "" when mend:W is legal (cell doctrine and wheel2 on, a repair waiting, W cracked).
func mend_why(b: String) -> String:
	var C := _c()
	if not on() or C.w2 == 0:
		return "MENDER picks need the cell doctrine and wheel2."
	if C.mend_q <= 0:
		return "No MENDER repair is waiting."
	if not b.is_valid_int() or int(b) < 0:
		return "mend:W needs a /root wedge number."
	return "" if C.root_dmg.has(int(b)) else "/root wedge %s is not cracked." % b


## SY28d (page cellMend): one waiting MENDER repair mends cracked wedge `b`.
func mend(b: String) -> Dictionary:
	var why_t: String = mend_why(b)
	if why_t != "":
		return {"ok": false, "why": WHY_DOC, "rule": why_t}
	var C := _c()
	repair_aim(b)
	C.hq_hp = mini(C.hq_max, C.hq_hp + 1)
	C.mend_q -= 1
	sync()
	return {"ok": true}


## The bench entry of talent `t` (proto id): {effect, n}, or {} when the talent has no BENCH tag.
func bench_of(t: String) -> Dictionary:
	var e: Variant = cfg.bench_talents.get(t, null)
	return e as Dictionary if e is Dictionary else {}


## After a raid's aftermath: a held raid on a claimed site counts; SCORCHED EARTH takes corp HQ integrity for a site lost;
## CELL DISCIPLINE gives each benched operative `bench_xp_pct` percent of the best XP an active operative gained (`xp0`: id -> XP
## before the raid). Returns {scorch: n, bench_xp: [{cs, xp}]} (+ `bench` [{cs, tal, effect, n}] in a wheel2 campaign).
func after_raid(site_raid: bool, held: bool, site_lost: bool, xp0: Dictionary, took: Array = []) -> Dictionary:
	var r: Dictionary = {"scorch": 0, "bench_xp": []}
	if not on():
		return r
	var C := _c()
	if C.w2 != 0:  # SY28 (G1b, page `if(C.w2)r.bench=cellBenchPay(C)`): the bench majors pay after a raid too
		r["bench"] = bench_pay(took)
	if site_raid and held:
		C.doc_held += 1
	if s2():  # SY29 (page `if(CL.scope2)K.ghostArm=1`): GHOST PROTOCOL's netrun is the first one after any raid
		C.ghost_arm = 1
	if site_raid and site_lost and fx(BCellDoctrineData.FX_SCORCH) > 0:
		C.scorch += fx(BCellDoctrineData.FX_SCORCH)
		r["scorch"] = fx(BCellDoctrineData.FX_SCORCH)
	var pct: int = fx(BCellDoctrineData.FX_BENCH_XP_PCT)
	if pct > 0:
		var best: int = 0
		for o in g.active_crew():
			best = maxi(best, o.xp - int(xp0.get(o.id, o.xp)))
		var gain: int = best * pct / 100
		if gain > 0:
			for o in C.crew:
				if g.is_benched(o.id):
					o.xp += gain
					(r["bench_xp"] as Array).append({"cs": o.cs, "xp": gain})
	return r
