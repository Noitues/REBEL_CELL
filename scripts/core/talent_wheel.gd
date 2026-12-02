class_name TalentWheel
extends RefCounted
## PTT2a (designer 2026-11-29, "Yes, build it"): the talent sticker wheel of a Campaign B operative. Pure functions over the operative's
## raid record (`o["wheel"]` = {core: talent, seg: [talent or "" per segment, ring after ring]}) and the content; no Node, no state of
## its own besides a cache of derived lists. Rules (BTalentWheelConfigData holds the numbers):
## - The core holds the SIGNATURE (the first pick, class-fitting); each ring holds one sticker sheet (1 MAJOR + 2 MINOR enhancers).
## - A level-up offers `offer_n` signatures while the core is empty, else `offer_n` sheets for the innermost empty ring (none left = no
##   offer). Paid training levels the same way. Placing a sheet assigns its stickers to the ring's segments (the player's choice).
## - Geometry (the art's wheel_geom): each ring is turned half a step against the one inside, so each segment overlaps 2 inner and 2
##   outer segments; the core overlaps every segment of ring 0; segments of one ring border each other.
## - Synergy (`synergies`): a MINOR boosts each MAJOR / SIGNATURE it overlaps or borders that shares its tag (its ops count once per
##   boosted talent, up to minor_max); two overlapping talents (not MINORs) whose raid roles form an existing chain fire that chain for
##   this operative alone (the chain talent's ops, once per chain seam, up to chain_max).
## - `fx_ids` is the talent list whose ops the raid applies (the record's `tal` when the operative has no wheel: the prototype goldens).
## - PK1 (designer 2026-11-30, T2): stickers are fixed; you live with your placement. HQ moves are refused (`why_move`, rule
##   `sticker_fixed`). A sticker can be replaced, not moved: placing a sheet may take an occupied segment, the old sticker is discarded.

const CORE := -1
const KIND_BOOST := "boost"
const KIND_CHAIN := "chain"
const WHY_SYNTAX := "syntax"
const WHY_TAKEN := "taken"
## PK1 (T2): the HQ move of a placed sticker is refused outright.
const WHY_FIXED := "sticker_fixed"
## SY17: the front offer cannot be discarded (move `talent:OID@skip`).
const WHY_NO_SKIP := "no_skip"
## The extra-trait talent's crew rule (it draws the trait it teaches, as the page's offer).
const RULE_EXTRA_TRAIT := "r_extra_trait"
## Derived lists kept at most (cleared past it).
const CACHE_MAX := 512

static var _own: Dictionary = {}
static var _fx_cache: Dictionary = {}
static var _syn_cache: Dictionary = {}


static func cfg() -> BTalentWheelConfigData:
	return BTalentWheelConfigData.shipped()


## The game-owned wheel talents (proto id -> BTalentData), loaded once from BTalentWheelConfigData.TALENT_DIR.
static func own_talents() -> Dictionary:
	if _own.is_empty():
		var names: Array = Array(DirAccess.get_files_at(BTalentWheelConfigData.TALENT_DIR))
		IdSort.sort_ids(names)
		for f in names:
			var fn: String = String(f).trim_suffix(".remap")
			if fn.ends_with(".tres"):
				var r: BTalentData = load(BTalentWheelConfigData.TALENT_DIR.path_join(fn)) as BTalentData
				if r != null:
					_own[r.proto_id] = r
	return _own


## True when the raid record `o` plays the wheel (the campaign gives it one in city mode only).
static func on(o: Dictionary) -> bool:
	return o.get("wheel") is Dictionary


## An empty wheel.
static func empty() -> Dictionary:
	var seg: Array = []
	seg.resize(cfg().segments())
	seg.fill("")
	return {"core": "", "seg": seg}


## PTT2a old-save default: an operative that holds talents but no wheel gets one with those talents as MAJORs in order, inner ring
## first; the core stays empty, so its next level-up offers the signatures. Talents past the last segment stay owned, off the wheel.
static func adopt(tal: Array) -> Dictionary:
	var w: Dictionary = empty()
	var seg: Array = w["seg"]
	for i in mini(tal.size(), seg.size()):
		seg[i] = String(tal[i])
	return w


# ------------------------------------------------------------------------------------------------ tiers, tags, roles

## The wheel tier of talent `id` ("" = not on the wheel).
static func tier_of(id: String, k: RaidContent) -> String:
	var t: BTalentData = k.talents.get(id) as BTalentData
	if t != null and t.tier != "":
		return t.tier
	return String((cfg().pool.get(id, {}) as Dictionary).get("tier", ""))


## The enhancer tag of talent `id` ("" = none).
static func tag_of(id: String, k: RaidContent) -> String:
	var t: BTalentData = k.talents.get(id) as BTalentData
	if t != null and t.tag != "":
		return t.tag
	return String((cfg().pool.get(id, {}) as Dictionary).get("tag", ""))


## The raid roles talent `id` brings to a chain: its role-table row, else its tag when the tag is a chain role.
static func roles_of(id: String, k: RaidContent) -> Array:
	var tab: Dictionary = (k.raid_rules().role_tab.get("T", {}) as Dictionary)
	if tab.has(id):
		return Array(tab[id])
	var tg: String = tag_of(id, k)
	return [tg] if tg != "" and _chain_roles(k).has(tg) else []


static func _chain_roles(k: RaidContent) -> Dictionary:
	var out: Dictionary = {}
	for cid in k.raid_rules().chain_order:
		var c: BChainData = k.chains.get(cid)
		if c == null:
			continue
		for grp in c.need:
			for r in grp:
				out[String(r)] = true
	return out


# ------------------------------------------------------------------------------------------------ geometry

## The first segment index of ring `ring`.
static func ring_start(ring: int) -> int:
	var n: int = 0
	for r in ring:
		n += cfg().ring_counts[r]
	return n


## The segment index of (ring, idx).
static func cell(ring: int, idx: int) -> int:
	return ring_start(ring) + idx


## The ring of segment `c` (-1 for the core).
static func ring_of(c: int) -> int:
	if c == CORE:
		return -1
	var n: int = 0
	for r in cfg().ring_counts.size():
		n += cfg().ring_counts[r]
		if c < n:
			return r
	return -1


static func _pitch(ring: int) -> float:
	return 360.0 / float(cfg().ring_counts[ring])


static func _mid(ring: int, idx: int) -> float:
	return fposmod(cfg().ring_offsets[ring] + _pitch(ring) * (float(idx) + 0.5), 360.0)


## The segments of ring `ring - 1` that segment (ring, idx) overlaps (wheel_geom.overlaps; ring 0 sits on the core: empty).
static func inner_of(ring: int, idx: int) -> Array[int]:
	var out: Array[int] = []
	if ring <= 0:
		return out
	var half: float = (_pitch(ring) + _pitch(ring - 1)) * 0.5
	for j in cfg().ring_counts[ring - 1]:
		var d: float = absf(fposmod(_mid(ring, idx) - _mid(ring - 1, j) + 180.0, 360.0) - 180.0)
		if d < half - 0.01:
			out.append(j)
	return out


## The cells segment `c` overlaps (the core with ring 0; a ring segment with the inner and outer segments it straddles), ascending.
static func overlaps(c: int) -> Array[int]:
	var out: Array[int] = []
	var rings: int = cfg().ring_counts.size()
	if c == CORE:
		for i in cfg().ring_counts[0]:
			out.append(cell(0, i))
		return out
	var r: int = ring_of(c)
	var idx: int = c - ring_start(r)
	if r == 0:
		out.append(CORE)
	for j in inner_of(r, idx):
		out.append(cell(r - 1, j))
	if r + 1 < rings:
		for j in cfg().ring_counts[r + 1]:
			if inner_of(r + 1, j).has(idx):
				out.append(cell(r + 1, j))
	IdSort.sort_ids(out)
	return out


## The cells segment `c` borders (its neighbours in the same ring), ascending.
static func borders(c: int) -> Array[int]:
	var out: Array[int] = []
	if c == CORE:
		return out
	var r: int = ring_of(c)
	var n: int = cfg().ring_counts[r]
	var idx: int = c - ring_start(r)
	for d in [-1, 1]:
		var j: int = cell(r, posmod(idx + d, n))
		if j != c and not out.has(j):
			out.append(j)
	IdSort.sort_ids(out)
	return out


## The cells segment `c` touches (overlaps or borders), ascending (the core first).
static func touches(c: int) -> Array[int]:
	var out: Array[int] = overlaps(c)
	for j in borders(c):
		if not out.has(j):
			out.append(j)
	IdSort.sort_ids(out)
	return out


## The sticker on cell `c` of wheel `w` ("" = empty).
static func at(w: Dictionary, c: int) -> String:
	if c == CORE:
		return String(w.get("core", ""))
	var seg: Array = w.get("seg", [])
	return String(seg[c]) if c >= 0 and c < seg.size() else ""


# ------------------------------------------------------------------------------------------------ synergy

static func _key(w: Dictionary) -> String:
	return "%s|%s" % [String(w.get("core", "")), ",".join(PackedStringArray(w.get("seg", [])))]


## The seams of wheel `w` that fire, in a fixed order (boosts by enhancer cell then target cell, then chains by pair then chain order):
## {kind: "boost", a: enhancer cell, b: boosted cell, tag} | {kind: "chain", a, b (a < b, the core = -1), chain: chain id}. Used by the
## rules (fx_ids) and the view (the highlighter seams), so the view shows exactly what the raid applies.
static func synergies(w: Dictionary, k: RaidContent) -> Array:
	var key: String = _key(w)
	if _syn_cache.has(key):
		return _syn_cache[key]
	var out: Array = []
	var cells: Array[int] = [CORE]
	for i in (w.get("seg", []) as Array).size():
		cells.append(i)
	var C := cfg()
	for c in cells:
		var m: String = at(w, c)
		if m == "" or tier_of(m, k) != BTalentData.TIER_MINOR:
			continue
		var tg: String = tag_of(m, k)
		var n: int = 0
		for t in touches(c):
			var x: String = at(w, t)
			if n >= C.minor_max or x == "" or tier_of(x, k) == BTalentData.TIER_MINOR or tag_of(x, k) != tg:
				continue
			out.append({"kind": KIND_BOOST, "a": c, "b": t, "tag": tg})
			n += 1
	var chains: int = 0
	for a in cells:
		var ta: String = at(w, a)
		if ta == "" or tier_of(ta, k) == BTalentData.TIER_MINOR:
			continue
		for b in overlaps(a):
			var tb: String = at(w, b)
			if b <= a or tb == "" or tier_of(tb, k) == BTalentData.TIER_MINOR:
				continue
			var ra: Array = roles_of(ta, k)
			var rb: Array = roles_of(tb, k)
			for cid in k.raid_rules().chain_order:
				if chains >= C.chain_max:
					break
				var ch: BChainData = k.chains.get(cid)
				if ch != null and _forms(ch.need, ra, rb):
					out.append({"kind": KIND_CHAIN, "a": a, "b": b, "chain": String(cid)})
					chains += 1
	if _syn_cache.size() >= CACHE_MAX:
		_syn_cache.clear()
	_syn_cache[key] = out
	return out


## True when roles `ra` and `rb` together cover every group of a chain's `need` and neither covers it alone.
static func _forms(need: Array, ra: Array, rb: Array) -> bool:
	if need.is_empty() or ra.is_empty() or rb.is_empty():
		return false
	return _covers(need, ra + rb) and not _covers(need, ra) and not _covers(need, rb)


static func _covers(need: Array, roles: Array) -> bool:
	for grp in need:
		var any: bool = false
		for r in grp:
			if roles.has(String(r)):
				any = true
		if not any:
			return false
	return true


## The talents whose ops the raid applies for `o`: the record's `tal` without a wheel; with one, the core and every MAJOR once, each
## MINOR once per talent it boosts, and the chain talent once per chain seam.
static func fx_ids(o: Dictionary, k: RaidContent) -> Array:
	var base: Array = _wheel_fx(o, k)
	# SY22 (C4, page fxOf): the raid halves of the implants (record `imx`: existing talent ids, or IMPCT which no talent row backs) follow.
	var imx: Array = o.get("imx", [])
	if imx.is_empty():
		return base
	var out: Array = base.duplicate()
	for t in imx:
		if String(t) != BImplantRaid.TOKEN_PERCENT:
			out.append(t)
	return out


## The talent list without the implants' raid halves (the wheel's effective list, cached per wheel).
static func _wheel_fx(o: Dictionary, k: RaidContent) -> Array:
	if not on(o):
		return o.get("tal", [])
	var w: Dictionary = o["wheel"]
	if TalentWheel2.is_w2(w):  # SY28 (page fxOf = g1Fx for a wheel2 wheel): the core, then every sticker once, translated
		return TalentWheel2.fx(w)
	var key: String = _key(w)
	if _fx_cache.has(key):
		return _fx_cache[key]
	var syn: Array = synergies(w, k)
	var boosts: Dictionary = {}
	var chains: int = 0
	for sm in syn:
		if String(sm["kind"]) == KIND_BOOST:
			boosts[int(sm["a"])] = int(boosts.get(int(sm["a"]), 0)) + 1
		else:
			chains += 1
	var out: Array = []
	var cells: Array[int] = [CORE]
	for i in (w.get("seg", []) as Array).size():
		cells.append(i)
	for c in cells:
		var t: String = at(w, c)
		if t == "":
			continue
		var n: int = int(boosts.get(c, 0)) if tier_of(t, k) == BTalentData.TIER_MINOR else 1
		for i in n:
			out.append(t)
	for i in chains:
		out.append(cfg().chain_talent)
	if _fx_cache.size() >= CACHE_MAX:
		_fx_cache.clear()
	_fx_cache[key] = out
	return out


# ------------------------------------------------------------------------------------------------ offers

## Where the next offer of `o` goes: CORE (signatures), a ring index (a sheet), or null (the wheel is full). Offers already waiting
## hold their targets. SY17 (page `wTarget`, lever sheetFull `sheet_full` 1): when no ring is fully empty, the ring (lv + k) % ring count
## for the first k (0, 1, 2) with no offer waiting on it (no random draw picks it); at 0 the wheel is full = null.
static func target(o: Dictionary, sheet_full: int = 0) -> Variant:
	var w: Dictionary = o["wheel"]
	var held: Dictionary = {}
	for off in o.get("offers", []):
		if (off as Array).is_empty():
			continue
		var e: Dictionary = off[0]
		held[CORE if bool(e.get("core", false)) else int(e.get("ring", -2))] = true
	if at(w, CORE) == "" and not held.has(CORE):
		return CORE
	for r in cfg().ring_counts.size():
		if held.has(r):
			continue
		var free: bool = true
		for i in cfg().ring_counts[r]:
			if at(w, cell(r, i)) != "":
				free = false
		if free:
			return r
	if sheet_full != 0:
		var n: int = cfg().ring_counts.size()
		for k in n:
			var rr: int = (int(o.get("lv", 0)) + k) % n
			if not held.has(rr):
				return rr
	return null


## The wheel talents of tier `tier` open to `o`, in id order: class-fitting, not held (a stacking talent may repeat), not waiting in
## another offer, the extra-trait talent only below the trait cap.
static func _pool(o: Dictionary, k: RaidContent, tier: String, waiting: Dictionary, gap: bool = false) -> Array:
	var R: BRaidRulesData = k.raid_rules()
	var tal: Array = o.get("tal", [])
	var out: Array = []
	var ids: Array = k.talents.keys()
	IdSort.sort_ids(ids)
	for id in ids:
		var key: String = String(id)
		var t: BTalentData = k.talents[id]
		if t.new_1129 and not gap:  # SY12 (page wNewOff): the 1129 talents are offered only under the campaign lever gap1129
			continue
		if tier_of(key, k) != tier or (t.class_id != "" and t.class_id != String(o["cls"])):
			continue
		if tier != BTalentData.TIER_MINOR and ((tal.has(key) and not R.talent_stack.has(key)) or waiting.has(key)):
			continue
		if RaidActs._rule_in(RaidActs._ops(t), RULE_EXTRA_TRAIT) and (o.get("traits", []) as Array).size() >= R.max_traits:
			continue
		out.append(key)
	return out


## The level-up offer of `o` on the raid stream (RaidRolls.rnd): `offer_n` signatures {k, core: true} for an empty core, else
## `offer_n` sheets {k: MAJOR, m: [MINOR...], ring} for the next empty ring (MAJORs distinct, MINORs distinct within the offer; the
## extra-trait MAJOR draws its trait `tr`); [] when the wheel is full. SY17: at sheetFull 1 a full wheel still offers sheets for the ring
## `target` names, on the same stream with the same calls as an empty-ring offer; at 0 no stream moves.
static func roll(s: BRaidState, k: RaidContent, o: Dictionary) -> Array:
	var tg: Variant = target(o, s.sheet_full)
	var out: Array = []
	if tg == null:
		return out
	var C := cfg()
	var gap: bool = s.gap1129 != 0
	var waiting: Dictionary = {}
	for off in o.get("offers", []):
		for e in off:
			waiting[String(e["k"])] = true
	if int(tg) == CORE:
		var p: Array = _pool(o, k, BTalentData.TIER_SIGNATURE, waiting, gap)
		while out.size() < C.offer_n and not p.is_empty():
			var idx: int = int(floor(RaidRolls.rnd(s) * p.size()))
			out.append({"k": p[idx], "core": true})
			p.remove_at(idx)
		return out
	var majors: Array = _pool(o, k, BTalentData.TIER_MAJOR, waiting, gap)
	var minors: Array = _pool(o, k, BTalentData.TIER_MINOR, waiting, gap)
	var nm: int = C.ring_counts[int(tg)] - 1
	while out.size() < C.offer_n and not majors.is_empty() and minors.size() >= nm:
		var idx: int = int(floor(RaidRolls.rnd(s) * majors.size()))
		var e: Dictionary = {"k": majors[idx], "m": [], "ring": int(tg)}
		majors.remove_at(idx)
		for j in nm:
			var mi: int = int(floor(RaidRolls.rnd(s) * minors.size()))
			(e["m"] as Array).append(minors[mi])
			minors.remove_at(mi)
		if RaidActs._rule_in(RaidActs._ops(k.talents.get(String(e["k"]))), RULE_EXTRA_TRAIT):
			var free: Array = []
			for tr in k.raid_rules().trait_order:
				if not (o.get("traits", []) as Array).has(tr):
					free.append(tr)
			e["tr"] = RaidRolls.pick(s, free)
		out.append(e)
	return out


## The stickers of offer entry `e` in placement order (a signature: itself; a sheet: the MAJOR, then its MINORs).
static func stickers(e: Dictionary) -> Array:
	var out: Array = [String(e["k"])]
	for m in e.get("m", []):
		out.append(String(m))
	return out


## The segments a placement text names for offer entry `e` (sticker j -> segment place[j] of its ring), or [] when it is not a
## permutation of the ring's segments. "" = in order.
static func placement(e: Dictionary, place: String) -> Array:
	var r: int = int(e.get("ring", -1))
	var n: int = cfg().ring_counts[r] if r >= 0 and r < cfg().ring_counts.size() else 0
	var p: String = place
	if p == "":
		for i in n:
			p += str(i)
	if n == 0 or p.length() != n or stickers(e).size() != n:
		return []
	var out: Array = []
	for ch in p:
		if not ch.is_valid_int() or int(ch) >= n or out.has(cell(r, int(ch))):
			return []
		out.append(cell(r, int(ch)))
	return out


## Why placing offer entry `e` of `o` with placement `place` is refused ({} = legal).
static func why_pick(o: Dictionary, e: Dictionary, place: String) -> Dictionary:
	var w: Dictionary = o["wheel"]
	if bool(e.get("core", false)):
		if place != "":
			return {"why": WHY_SYNTAX, "text": "A signature goes on the core: no placement."}
		if at(w, CORE) != "":
			return {"why": WHY_TAKEN, "text": "The core already holds a signature."}
		return {}
	var cells: Array = placement(e, place)
	if cells.is_empty():
		return {"why": WHY_SYNTAX, "text": "Place the sheet's stickers on the ring's segments (one each)."}
	return {}  # PK1 (T2): an occupied segment may be taken, its sticker is replaced (discarded)


## Places offer entry `e` on the wheel of `o` (checked by why_pick) and adds its stickers to `tal` (placement order).
static func pick(o: Dictionary, e: Dictionary, place: String) -> void:
	var w: Dictionary = o["wheel"]
	if bool(e.get("core", false)):
		w["core"] = String(e["k"])
		(o["tal"] as Array).append(String(e["k"]))
		return
	var cells: Array = placement(e, place)
	var st: Array = stickers(e)
	for j in st.size():
		var old: String = String((w["seg"] as Array)[int(cells[j])])
		if old != "":
			(o["tal"] as Array).erase(old)  # PK1 (T2): the replaced sticker is discarded (no refund, no cost)
		(w["seg"] as Array)[int(cells[j])] = st[j]
		(o["tal"] as Array).append(st[j])


## SY17 (page `sheetFullOn`): the campaign lever sheetFull as the rules read it: live only with stickerFixed (a legacy golden pins both at 0).
static func sheet_full_of(cc: BCampaignConfigData) -> int:
	return 1 if cc.sheet_full != 0 and cc.sticker_fixed != 0 else 0


## SY17 (page `wSkipOk`): why the front offer of `o` cannot be discarded ({} = it can): only at sheetFull 1, only a sheet whose ring has
## no empty segment (a sheet for a ring with room, and a signature, must be placed).
static func why_skip(o: Dictionary, sheet_full: int) -> Dictionary:
	var offers: Array = o.get("offers", [])
	if sheet_full == 0 or offers.is_empty() or (offers[0] as Array).is_empty() or not o.get("wheel") is Dictionary:
		return {"why": WHY_NO_SKIP, "text": "There is no sticker sheet to discard."}
	var e: Dictionary = offers[0][0]
	if bool(e.get("core", false)) or e.get("ring") == null:
		return {"why": WHY_NO_SKIP, "text": "A signature must be placed."}
	for i in cfg().ring_counts[int(e["ring"])]:
		if at(o["wheel"], cell(int(e["ring"]), i)) == "":
			return {"why": WHY_NO_SKIP, "text": "The ring has room: place the sheet."}
	return {}


## SY17 (page `skipTalent`): drops the whole front offer (checked by why_skip); the wheel is untouched, nothing is paid or refunded.
static func skip(o: Dictionary) -> void:
	(o["offers"] as Array).remove_at(0)


## PK1 (T2): a placed sticker never moves. Why moving the sticker of segment `a` to `b` is refused (never empty).
static func why_move(o: Dictionary, a: int, b: int) -> Dictionary:
	if not on(o):
		return {"why": WHY_SYNTAX, "text": "This operative has no talent wheel."}
	return {"why": WHY_FIXED, "text": "Stickers are fixed: you live with your placement. A new sticker may replace one, never move it."}
