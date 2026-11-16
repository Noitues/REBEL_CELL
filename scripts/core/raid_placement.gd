class_name RaidPlacement
extends RefCounted
## Placement in the raid's plan phase (prototype `whyCell`, `whyPlace` / `place`, `whyDev` / `placeDev`,
## `normalize`): operatives and beside-the-road devices stand next to the road, road devices on it. Every refusal
## says why (a reason in words; null = legal). Station limits (STATIONING_SPEC 8, ENGINE_ORDER F.7) and site-raid
## sides (G.4) are read from the operative's `stn` record.

const SIDE_E := "E"
const SIDE_W := "W"
const SIDE_N := "N"
const STN_SITE := "site"
const STN_SUPPORT := "support"


## Why cell `c` is closed to operative `o` (or to a beside-the-road device when `o` is null); null = open.
static func why_cell(s: BRaidState, k: RaidContent, o: Variant, c: int, ex_dev: Variant = null) -> Variant:
	var g: RaidGrid = s.grid
	if c < 0 or c >= g.cells.size():
		return "Cell %d does not exist." % c
	var cl: RaidGrid.Cell = g.cells[c]
	var nm: String = RaidLayout.cell_name(c, g.w)
	if cl.road:
		return "%s is a road cell: operatives and beside-the-road devices stand next to the road, not on it." % nm
	if not g.spot_cells.has(c):
		return "%s is more than %d cells from every road (nothing to cover from there)." % [nm, s.lv.spot_beside]
	if (s.d["turrets"] as Array).has(c):
		return "%s holds a turret." % nm
	if o != null and (o as Dictionary).get("stn") != null:
		var stn: Dictionary = o["stn"]
		var sup: bool = String(stn.get("kind", "")) == STN_SUPPORT
		var an: Variant = null
		if String(stn.get("kind", "")) == STN_SITE or sup:
			for z in g.sites:
				if String(z["id"]) == String(stn.get("site", "")):
					an = z
					break
		var ac: int = int(an["cell"]) if an != null else g.hq
		var rr: int = (s.lv.stn_sup_spread if sup else s.lv.stn_spread) if an != null else s.lv.stn_hq_spread
		if g.cheb(c, ac) > rr:
			return "%s is more than %d cells from %s." % [nm, rr, ("its site " + String(stn.get("site", ""))) if an != null else "our HQ"]
		if sup and an != null:
			var dx: int = g.cells[c].x - g.cells[ac].x
			var dy: int = g.cells[c].y - g.cells[ac].y
			var sd: String = String(stn.get("side", ""))
			var ok: bool = (dx >= 1) if sd == SIDE_E else ((dx <= -1) if sd == SIDE_W else ((dy <= -1) if sd == SIDE_N else (dy >= 1)))
			if not ok:
				return "%s is not on the %s side of %s." % [nm, sd, String(stn.get("site", ""))]
	for pp in g.paths:
		if g.cheb(c, pp.cells[0]) <= s.lv.camp_gap:
			return "%s is in the closed entrance camp (within %d cells of a corp entry)." % [nm, s.lv.camp_gap]
	if not (o != null and _nogo_ok(s, k, o)):
		for r in g.cells:
			if r.road and not r.hq and r.entry < 0 and _lost(s, r.id) and g.cheb(c, r.id) <= s.lv.no_go_cells:
				return "%s is in the no-go zone (within %d cell of road the corp already holds)." % [nm, s.lv.no_go_cells]
	for d in s.d["dev"]:
		if int(d["cell"]) == c and int(d["hp"]) > 0 and not k.device_on_road(String(d["k"])) and (ex_dev == null or int(d["id"]) != int(ex_dev)):
			return "%s holds a device." % nm
	return null


## True when `c` is a valid cell open to `o` (page spotFree).
static func spot_free(s: BRaidState, k: RaidContent, c: int, o: Variant) -> bool:
	return c >= 0 and c < s.grid.cells.size() and why_cell(s, k, o, c) == null


## Why operative `id` cannot move to cell `c` (null = legal).
static func why_place(s: BRaidState, k: RaidContent, id: int, c: int) -> Variant:
	var o: Variant = _op(s, id)
	if o == null:
		return "No such operative."
	if s.d.get("result") != null or String(s.d.get("phase", "")) != "plan":
		return "The round is not in the planning phase."
	if RaidDock.on(s):
		return "%s is a beacon: it stays on its site (dock its weapons on sockets: dock:WID@CELL)." % String(o["cs"])
	if c < 0 or c >= s.grid.cells.size():
		return "Cell %d does not exist." % c
	var w: Variant = why_cell(s, k, o, c)
	if w != null:
		return w
	var other: Variant = null
	for x in s.d["ops"]:
		if x != o and x.get("spot") != null and int(x["spot"]) == c:
			other = x
	if other != null and o.get("spot") == null:
		return "Cell %s is held by %s: bench %s first, or move %s from a cell (that swaps them)." % [RaidLayout.cell_name(c, s.grid.w), other["cs"], other["cs"], o["cs"]]
	if other != null and not spot_free(s, k, int(o["spot"]), other):
		return "%s cannot stand on %s (the swap is refused)." % [other["cs"], RaidLayout.cell_name(int(o["spot"]), s.grid.w)]
	return null


## Moves operative `id` to `c` (a held cell swaps); false when refused.
static func place(s: BRaidState, k: RaidContent, id: int, c: int) -> bool:
	if why_place(s, k, id, c) != null:
		return false
	var o: Dictionary = _op(s, id)
	for x in s.d["ops"]:
		if x != o and x.get("spot") != null and int(x["spot"]) == c:
			x["spot"] = o.get("spot")
			if o.get("spot") != null:
				x["last"] = o["spot"]
	o["spot"] = c
	o["last"] = c
	return true


## Why device `id` cannot go on cell `c` (null = legal).
static func why_dev(s: BRaidState, k: RaidContent, id: int, c: int) -> Variant:
	var d: Variant = _dev(s, id, true)
	if d == null:
		d = _dev(s, id, false)
	if d == null:
		return "No such device."
	if s.d.get("result") != null or String(s.d.get("phase", "")) != "plan":
		return "The round is not in the planning phase."
	var g: RaidGrid = s.grid
	if c < 0 or c >= g.cells.size():
		return "Cell %d does not exist." % c
	var cl: RaidGrid.Cell = g.cells[c]
	var nm: String = RaidLayout.cell_name(c, g.w)
	var dk: String = String(d["k"])
	if k.device_on_road(dk):
		if not cl.road or cl.hq:
			return "%s is not a road cell." % nm
		if k.device_has(dk, "r_dev_gate") and cl.paths.size() < 2:
			return "%s is not a crossing: a Gate goes where two paths meet." % nm
		var gp: int = s.lv.bar_gap if k.device_has(dk, "r_dev_wall") else s.lv.gap
		if cl.entry >= 0:
			return "%s is a corp entry cell." % nm
		for p in cl.paths:
			if int(cl.idx[p]) <= int(s.d["lf"][p]) + gp:
				return "%s is %s: devices go on road cells more than %d cells past the front." % [nm, "on ground already lost" if _lost(s, c) else "in the no-go zone", gp]
	else:
		if cl.road:
			return "%s is a road cell: this device stands BESIDE the road." % nm
		var w: Variant = why_cell(s, k, null, c, d["id"])
		if w != null:
			return w
		for x in s.d["ops"]:
			if x.get("spot") != null and int(x["spot"]) == c:
				return "%s holds an operative." % nm
	var sw: Variant = RaidDock.slot_wpn_at(s, k, c, dk)
	if sw != null:
		return "%s holds %s: a street slot holds one piece, a weapon or a device (lever slotShare)." % [nm, (k.weapons[String(sw["k"])] as BWeaponData).display_name]
	var at: Variant = null
	for x in s.d["dev"]:
		if int(x["cell"]) == c and int(x["hp"]) > 0:
			at = x
			break
	if at != null and int(at["id"]) != int(d["id"]):
		return "%s already holds a device." % nm
	if at != null and int(at["id"]) == int(d["id"]):
		return "The device is already on %s." % nm
	return null


## Places (or moves) device `id` on `c`; a device from the inventory gets its hp (devHp0) unless it carries one.
static func place_dev(s: BRaidState, k: RaidContent, id: int, c: int) -> bool:
	if why_dev(s, k, id, c) != null:
		return false
	var d: Variant = _dev(s, id, true)
	if d != null:
		(s.d["dinv"] as Array).erase(d)
		var hp: int = int(d["hp"]) if d.get("hp") != null else dev_hp0(s, k, String(d["k"]))
		s.d["dev"].append({"id": d["id"], "k": d["k"], "src": d.get("src"), "cell": c, "hp": hp})
	else:
		d = _dev(s, id, false)
		d["cell"] = c
	return true


## A new device's hp: its hp lever, raised by devHpPct, rounded up.
static func dev_hp0(s: BRaidState, k: RaidContent, dk: String) -> int:
	var row: BDeviceData = k.devices[dk]
	return int(ceil(float(k.lever(s.lv, row.hp_lever)) * float(100 + s.lv.dev_hp_pct) / 100.0 - 1e-9))


## Benches an operative whose cell closed and unequips weapons beyond the slots (page normalize).
static func normalize(s: BRaidState, k: RaidContent) -> void:
	var docked: bool = RaidDock.on(s)
	if not docked:
		for o in s.d["ops"]:
			if o.get("spot") != null and not spot_free(s, k, int(o["spot"]), o):
				o["last"] = o["spot"]
				o["spot"] = null
	var A := RaidActs.make(s, k)
	for o in s.d["ops"]:
		var h: Array = A.held(o)
		for i in range(A.slots(o), h.size()):
			h[i]["hold"] = null
	if docked:
		RaidDock.settle(s, k)


static func _nogo_ok(s: BRaidState, k: RaidContent, o: Dictionary) -> bool:
	var A := RaidActs.make(s, k)
	for t in A.live_traits(o):
		for op in RaidActs._ops(k.traits.get(t)):
			if String(op.get("op", "")) == "r_act" and String(op.get("field", "")) == "nogo_ok":
				return true
	return false


static func _lost(s: BRaidState, c: int) -> bool:
	var cl: RaidGrid.Cell = s.grid.cells[c]
	for p in cl.paths:
		if int(cl.idx[p]) <= int(s.d["lf"][p]):
			return true
	return false


static func _op(s: BRaidState, id: int) -> Variant:
	for o in s.d["ops"]:
		if int(o["id"]) == id:
			return o
	return null


static func _dev(s: BRaidState, id: int, inv: bool) -> Variant:
	for d in s.d["dinv" if inv else "dev"]:
		if int(d["id"]) == id:
			return d
	return null
