class_name RaidDock
extends RefCounted
## Dock at the site (prototype v40, lever `dockRule`; 0 = v39 exactly; raids PROVISIONAL). In a site raid or the
## PURGE the operative is a fixed BEACON (o.spot, set once by `beacons`: its site cell, a cell on its own side of the
## target, or HQ) and each weapon it runs is its own piece docked on a SOCKET (w.sock). Sockets are the street
## intersections (a road cell where two paths meet, or where one path turns) within dockRadius (the PURGE:
## dockRadiusHq) cells of the beacon; with fewer than dockMin, the nearest plain street cells fill the set (the radius
## grows by one until it can); at most dockMax (dockMaxHq), the nearest win. The shot leaves from the socket; what
## describes the operative stays on the beacon (RaidActs, RaidRoundResolver). Every number is a raid lever; no
## content id here.

const WHY_OFF := "dock_off"
const WHY_NO_WEAPON := "no_weapon"
const WHY_PHASE := "not_planning"
const WHY_EQUIP := "equip_first"
const WHY_NO_BEACON := "no_beacon"
const WHY_NO_SLOT := "no_free_slot"
const WHY_NO_CELL := "no_such_cell"
const WHY_NOT_STREET := "not_a_street"
const WHY_SAFEHOUSE := "safehouse"
const WHY_ENTRY := "corp_entry"
const WHY_FAR := "too_far"
const WHY_NOT_SOCKET := "not_a_socket"
const WHY_LOST := "ground_lost"
const WHY_HERE := "already_here"
const WHY_TAKEN := "socket_taken"
const WHY_NOT_DOCKED := "not_docked"
const WHY_COVER_LIMIT := "cover_limit"
const WHY_SUP_KEPT := "kept_by_supporter"
## v42 route slots: the slot holds a street device (one piece per slot, lever slotShare).
const WHY_SLOT_PIECE := "slot_piece"


## True when this raid docks (page dockOn: the lever is set on the raid's own copy by the campaign).
static func on(s: BRaidState) -> bool:
	return s.lv != null and s.lv.dock_rule != 0


## The street intersections of a grid (page dockJunctions): road cells off the HQ and the entries where two paths
## meet or one path turns. Returns a set {cell id: true}.
static func junctions(g: RaidGrid) -> Dictionary:
	var out: Dictionary = {}
	for cl in g.cells:
		if not cl.road or cl.hq or cl.entry >= 0:
			continue
		if cl.paths.size() >= 2:
			out[cl.id] = true
			continue
		for p in cl.paths:
			var cs: PackedInt32Array = g.paths[p].cells
			var i: int = int(cl.idx[p])
			if i <= 0 or i >= cs.size() - 1:
				continue
			var a: RaidGrid.Cell = g.cells[cs[i - 1]]
			var c: RaidGrid.Cell = g.cells[cs[i + 1]]
			if (cl.x - a.x) != (c.x - cl.x) or (cl.y - a.y) != (c.y - cl.y):
				out[cl.id] = true
	return out


## The sockets of an operative's beacon (page socketsOf): cell ids, ascending; [] when the dock is off or the
## operative has no beacon.
static func sockets_of(s: BRaidState, o: Dictionary) -> Array:
	if not on(s) or o.get("spot") == null:
		return []
	var g: RaidGrid = s.grid
	var lv: BRaidConfigData = s.lv
	var hq: bool = lv.dock_hq != 0
	var R: int = lv.dock_radius_hq if hq else lv.dock_radius
	var mn: int = lv.dock_min
	var mx: int = lv.dock_max_hq if hq else lv.dock_max
	var spot: int = int(o["spot"])
	var jun: Dictionary = junctions(g)
	var road: Array = []
	for cl in g.cells:
		if cl.road and not cl.hq and cl.entry < 0:
			road.append(cl.id)
	road.sort_custom(func(a: int, b: int) -> bool: return g.cheb(a, spot) < g.cheb(b, spot) or (g.cheb(a, spot) == g.cheb(b, spot) and a < b))
	if not hq and lv.dock_sup_side != 0 and _is_supporter(o):
		# v41 dockSupSide: a supporter covers from next door: only the street cells within dockSupReach of its own
		# beacon (intersections first; plain street cells only when it has none), no filling up
		var reach: int = mini(R, lv.dock_sup_reach)
		var nr: Array = road.filter(func(c: int) -> bool: return g.cheb(c, spot) <= reach)
		var q: Array = nr if lv.slot_rule != 0 else nr.filter(func(c: int) -> bool: return jun.has(c))
		if q.is_empty():
			q = nr
		var r2: Array = q.slice(0, mx) if mx > 0 else q.duplicate()
		IdSort.sort_ids(r2)
		return r2
	var out: Array = []
	var R2: int = R
	var max_r: int = maxi(g.w, g.h)
	while true:
		var near: Array = road.filter(func(c: int) -> bool: return g.cheb(c, spot) <= R2)
		if lv.slot_rule != 0:
			# v42 route slots: every street cell in the radius is a slot (no intersection preference)
			out = near.duplicate()
		else:
			out = near.filter(func(c: int) -> bool: return jun.has(c))
			for c in near:
				if out.size() >= mn:
					break
				if not jun.has(c):
					out.append(c)
		if out.size() >= mn or R2 >= max_r:
			break
		R2 += 1
	var res: Array = out.slice(0, mx) if mx > 0 else out.duplicate()  # v42: dockMax / dockMaxHq 0 = no cap
	IdSort.sort_ids(res)
	return res


## v42 route slots (page slotPieceKind): true when a street device of kind `dk` is a piece that excludes a weapon on
## its cell. slotShare 0: every street (road) device; 1: only the blocking one (the wall device); 2, slotRule 0 or the
## dock off: none.
static func slot_piece(s: BRaidState, k: RaidContent, dk: String) -> bool:
	if not on(s) or s.lv.slot_rule == 0 or s.lv.slot_share >= 2 or not k.device_on_road(dk):
		return false
	return s.lv.slot_share == 0 or k.device_has(dk, "r_dev_wall")


## v42 route slots: true when a BUILD weapon's wall is a piece (it then skips cells holding a weapon). The wall is the
## blocking kind, so slotShare 0 and 1 both exclude.
static func wall_piece(s: BRaidState) -> bool:
	return on(s) and s.lv.slot_rule != 0 and s.lv.slot_share < 2


## v42 route slots (page slotDevAt): the street device holding street cell `c` as a piece, or null.
static func slot_dev_at(s: BRaidState, k: RaidContent, c: int) -> Variant:
	for d in s.d.get("dev", []):
		if d.get("cell") != null and int(d["cell"]) == c and int(d["hp"]) > 0 and slot_piece(s, k, String(d["k"])):
			return d
	return null


## v42 route slots (page slotWpnAt): the weapon docked on street cell `c` when it excludes a street device of kind
## `dk`, or null.
static func slot_wpn_at(s: BRaidState, k: RaidContent, c: int, dk: String) -> Variant:
	if not slot_piece(s, k, dk):
		return null
	for w in s.d["wpns"]:
		if w.get("sock") != null and int(w["sock"]) == c:
			return w
	return null


## True when a weapon is docked on cell `c`.
static func weapon_on(s: BRaidState, c: int) -> bool:
	for w in s.d["wpns"]:
		if w.get("sock") != null and int(w["sock"]) == c:
			return true
	return false


## Why weapon `wid` cannot dock on cell `c` (page dockWhy): {} = legal, else {ok: false, why, short, text}.
static func why_dock(s: BRaidState, k: RaidContent, wid: int, c: int) -> Dictionary:
	if not on(s):
		return _no(WHY_OFF, "dock off", "The dock rule is off.")
	var w: Variant = _w(s, wid)
	if w == null:
		return _no(WHY_NO_WEAPON, "no weapon", "No such weapon.")
	if s.d.get("result") != null or String(s.d.get("phase", "")) != "plan":
		return _no(WHY_PHASE, "not planning", "The round is not in the planning phase.")
	var nm: String = _wname(k, w)
	var o: Variant = _o(s, w.get("hold"))
	if o == null:
		return _no(WHY_EQUIP, "equip first", "%s is in the inventory: equip it on an operative first (the operative runs it from its beacon)." % nm)
	if o.get("spot") == null:
		return _no(WHY_NO_BEACON, "no beacon", "%s has no beacon." % String(o["cs"]))
	var A := RaidActs.make(s, k)
	if not A.in_hand(o).has(w):
		return _no(WHY_NO_SLOT, "no free slot", "%s has no slot for %s (a slot opens with levels, TWO-GUN, HOLSTER)." % [String(o["cs"]), nm])
	var g: RaidGrid = s.grid
	if c < 0 or c >= g.cells.size():
		return _no(WHY_NO_CELL, "no such cell", "Cell %d does not exist." % c)
	var cl: RaidGrid.Cell = g.cells[c]
	var cn: String = RaidLayout.cell_name(c, g.w)
	if not sockets_of(s, o).has(c):
		var R: int = s.lv.dock_radius_hq if s.lv.dock_hq != 0 else s.lv.dock_radius
		var code: String = WHY_NOT_SOCKET
		var sh: String = "not a socket"
		if not cl.road:
			code = WHY_NOT_STREET
			sh = "not a street"
		elif cl.hq:
			code = WHY_SAFEHOUSE
			sh = "safehouse"
		elif cl.entry >= 0:
			code = WHY_ENTRY
			sh = "corp entry"
		elif g.cheb(c, int(o["spot"])) > R:
			code = WHY_FAR
			sh = "too far"
		return _no(code, sh, "%s is not a socket of %s: sockets are street intersections within %d cells of its beacon (marked on the map)." % [cn, String(o["cs"]), R])
	if s.lv.dock_overrun != 0 and _ahead_of_front(s, c):
		return _no(WHY_LOST, "ground lost", "%s is ground the corp holds (or is about to): sockets must be more than %d cell past the front." % [cn, s.lv.dock_gap])
	var cap: int = s.lv.dock_sup_max
	if cap > 0 and _is_supporter(o) and s.lv.dock_hq == 0 and w.get("sock") == null:
		var docked: int = (s.d["wpns"] as Array).filter(func(x: Dictionary) -> bool: return x != w and x.get("hold") != null and int(x["hold"]) == int(o["id"]) and x.get("sock") != null).size()
		if docked >= cap:
			return _no(WHY_COVER_LIMIT, "cover limit", "%s covers from next door: at most %d weapon%s dock into this fight (their own site needs its guns)." % [String(o["cs"]), cap, "" if cap == 1 else "s"])
	if w.get("sock") != null and int(w["sock"]) == c:
		return _no(WHY_HERE, "already here", "%s is docked on %s already." % [nm, cn])
	var pc: Variant = slot_dev_at(s, k, c)
	if pc != null:
		var dn: String = (k.devices[String(pc["k"])] as BDeviceData).display_name
		return _no(WHY_SLOT_PIECE, "%s here" % dn.to_lower(), "%s holds a %s: a street slot holds one piece, a weapon or a device (lever slotShare)." % [cn, dn])
	var other: Array = (s.d["wpns"] as Array).filter(func(x: Dictionary) -> bool: return x != w and x.get("sock") != null and int(x["sock"]) == c)
	if other.size() >= s.lv.dock_per_socket and other.size() - s.lv.dock_per_socket + 1 > sup_over_cands(s, w, c).size():
		return _no(WHY_TAKEN, "socket taken", "%s already holds %s (%d per socket)." % [cn, (k.weapons[String(other[0]["k"])] as BWeaponData).display_name, s.lv.dock_per_socket])
	return {}


## Docks weapon `wid` on cell `c` (page dock).
static func dock(s: BRaidState, k: RaidContent, wid: int, c: int) -> Dictionary:
	var why: Dictionary = why_dock(s, k, wid, c)
	if not why.is_empty():
		return why
	var w: Dictionary = _w(s, wid)
	for x in dock_disp(s, w, c):
		(x as Dictionary)["sock"] = null
	w["sock"] = c
	return {"ok": true}


## v50 supOverride (page isSupOp): `o` is a supporter at this stop (stationed at a neighbor claimed site; never in the
## PURGE / at the HQ stop, lever dockHq).
static func is_sup_op(s: BRaidState, o: Variant) -> bool:
	return o is Dictionary and _is_supporter(o) and s.lv.dock_hq == 0


## v50 supOverride (page supOverCands): the supporter weapons docked on cell `c` that a weapon `w` held by the DEFENDER
## may displace; [] when the lever is off, the dock rule is off, `w` is in the inventory or `w`'s holder is itself a
## supporter (a supporter's weapon never displaces anything).
static func sup_over_cands(s: BRaidState, w: Dictionary, c: int) -> Array:
	if s.lv.sup_override == 0 or not on(s) or w.get("hold") == null or is_sup_op(s, _o(s, w["hold"])):
		return []
	return (s.d["wpns"] as Array).filter(func(x: Dictionary) -> bool: return x != w and x.get("sock") != null and int(x["sock"]) == c and x.get("hold") != null and is_sup_op(s, _o(s, x["hold"])))


## v50 supOverride (page dockDisp): the weapons that docking `w` on cell `c` sends back undocked: supporter weapons
## only, lowest weapon id first, as many as needed to leave dockPerSocket pieces; [] when the socket is simply free.
static func dock_disp(s: BRaidState, w: Dictionary, c: int) -> Array:
	var other: Array = (s.d["wpns"] as Array).filter(func(x: Dictionary) -> bool: return x != w and x.get("sock") != null and int(x["sock"]) == c)
	var need: int = other.size() - s.lv.dock_per_socket + 1
	if need <= 0:
		return []
	var cands: Array = sup_over_cands(s, w, c)
	cands.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))
	return cands.slice(0, need)


## Takes weapon `wid` off its socket (page undock): an undocked weapon does not fire.
static func undock(s: BRaidState, wid: int) -> Dictionary:
	var w: Variant = _w(s, wid)
	if not on(s):
		return _no(WHY_OFF, "dock off", "The dock rule is off.")
	if w == null or w.get("sock") == null:
		return _no(WHY_NOT_DOCKED, "not docked", "That weapon is not docked.")
	if s.d.get("result") != null or String(s.d.get("phase", "")) != "plan":
		return _no(WHY_PHASE, "not planning", "The round is not in the planning phase.")
	w["sock"] = null
	return {"ok": true}


## A weapon stays docked only while it is in an active slot of a beaconed operative and the cell is one of that
## beacon's sockets (page dockSettle).
static func settle(s: BRaidState, k: RaidContent) -> void:
	var A := RaidActs.make(s, k)
	for w in s.d["wpns"]:
		if w.get("sock") == null:
			continue
		var o: Variant = _o(s, w.get("hold"))
		if o == null or o.get("spot") == null or not A.in_hand(o).has(w) or not sockets_of(s, o).has(int(w["sock"])):
			w["sock"] = null


## Fixes every operative on its beacon at the start of a raid (page dockBeacons): the target's site cell; a
## supporter's nearest legal cell on its own side; HQ (then the nearest legal cells beside it) for the recalled.
## Clears every socket.
static func beacons(s: BRaidState, k: RaidContent) -> void:
	var g: RaidGrid = s.grid
	var taken: Dictionary = {}
	for w in s.d["wpns"]:
		w["sock"] = null
	var ops: Array = (s.d["ops"] as Array).duplicate()
	ops.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))
	for o in ops:
		var c: Variant = null
		var anchor: int = g.hq
		var stn: Variant = o.get("stn")
		var kind: String = String((stn as Dictionary).get("kind", "")) if stn is Dictionary else ""
		if kind == RaidPlacement.STN_SITE or kind == RaidPlacement.STN_SUPPORT:
			var q: Variant = _site(g, String(stn.get("site", "")))
			if q != null:
				anchor = int(q["cell"])
				if kind == RaidPlacement.STN_SITE:
					c = int(q["cell"])
		elif not taken.has(g.hq):
			c = g.hq
		if c == null or taken.has(int(c)):
			var cand: Array = g.spot_cells.filter(func(x: int) -> bool: return not taken.has(x) and RaidPlacement.why_cell(s, k, o, x) == null)
			if cand.is_empty():
				cand = g.spot_cells.filter(func(x: int) -> bool: return not taken.has(x))
			cand.sort_custom(func(a: int, b: int) -> bool: return g.cheb(a, anchor) < g.cheb(b, anchor) or (g.cheb(a, anchor) == g.cheb(b, anchor) and a < b))
			c = cand[0] if not cand.is_empty() else anchor
		o["spot"] = int(c)
		o["last"] = int(c)
		o["bcn"] = true
		taken[int(c)] = true


## The cells an operative's works are reached from (page anc): the beacon, and with the dock on every socket of its
## own docked weapons.
static func anchors(s: BRaidState, o: Dictionary) -> Array:
	var out: Array = [int(o["spot"])]
	if on(s):
		for w in s.d["wpns"]:
			if w.get("hold") != null and int(w["hold"]) == int(o["id"]) and w.get("sock") != null:
				out.append(int(w["sock"]))
	return out


## After a round with dockOverrun 1 (page resolveRound): a weapon on ground the corp took moves to the nearest free
## socket of its beacon, else it is undocked. Returns the lines for the result.
static func overrun(s: BRaidState, k: RaidContent) -> Array:
	var g: RaidGrid = s.grid
	var lines: Array = []
	var ws: Array = (s.d["wpns"] as Array).duplicate()
	ws.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var sa: int = int(a["sock"]) if a.get("sock") != null else 0
		var sb: int = int(b["sock"]) if b.get("sock") != null else 0
		return sa < sb or (sa == sb and int(a["id"]) < int(b["id"])))
	for w in ws:
		if w.get("sock") == null or not RaidPlacement._lost(s, int(w["sock"])):
			continue
		var o: Variant = _o(s, w.get("hold"))
		var old: int = int(w["sock"])
		w["sock"] = null
		var nm: String = _wname(k, w)
		var cand: Array = []
		if o != null:
			cand = sockets_of(s, o).filter(func(n: int) -> bool: return _free_after(s, n))
			cand.sort_custom(func(a: int, b: int) -> bool: return g.cheb(a, old) < g.cheb(b, old) or (g.cheb(a, old) == g.cheb(b, old) and a < b))
		if not cand.is_empty():
			w["sock"] = int(cand[0])
			lines.append("%s moved %s → %s (the corp took the ground at %s)" % [nm, RaidLayout.cell_name(old, g.w), RaidLayout.cell_name(int(cand[0]), g.w), RaidLayout.cell_name(old, g.w)])
		else:
			lines.append("%s undocked from %s (the corp took the ground; no free socket is left)" % [nm, RaidLayout.cell_name(old, g.w)])
	return lines


## The reach the devices near a socket add to the shot that leaves it (page dockDev, as data: every device kind
## whose base ops hold an `r_aura` reach_bonus to operatives, once per kind, in device order): {rb, role, sup_rb}.
static func dev_bonus(s: BRaidState, k: RaidContent, cell: Variant, A: RaidActs, o: Dictionary) -> Dictionary:
	var out: Dictionary = {"rb": 0, "role": 0, "sup_rb": 0}
	if cell == null:
		return out
	var g: RaidGrid = s.grid
	var done: Dictionary = {}
	for dk in k.raid_rules().device_order:
		for dv in s.d["dev"]:
			if String(dv["k"]) != dk or int(dv["hp"]) <= 0 or done.has(dk):
				continue
			for op in RaidContent.ops_of(k.devices[dk], "base"):
				if String(op.get("op", "")) == "r_aura" and String(op.get("to", "")) == RaidActs.TO_OPS and String(op["field"]) == "reach_bonus":
					if g.cheb(int(dv["cell"]), int(cell)) <= A._amt(op.get("radius", 0), o, null) + A.g1_relay(dv):
						var n: int = A._amt(op.get("n", 0), o, null)
						if n != 0:
							out["rb"] = int(out["rb"]) + n
							out["role"] = int(out["role"]) + 1
							out["sup_rb"] = int(out["sup_rb"]) + 1
							done[dk] = true
	return out


## The docked weapons as one line per round (page rRound record `R<n>: CS:AB★@CELL ...`).
static func round_line(s: BRaidState, k: RaidContent) -> String:
	var parts: Array = []
	for w in s.d["wpns"]:
		if w.get("sock") == null:
			continue
		var o: Variant = _o(s, w.get("hold"))
		parts.append("%s:%s%s@%s" % [String(o["cs"]) if o != null else "?", (k.weapons[String(w["k"])] as BWeaponData).abbr, RaidActs._stars(int(w["st"])), RaidLayout.cell_name(int(w["sock"]), s.grid.w)])
	return "R%d: %s" % [int(s.d["round"]), " ".join(parts)]


## v41 dockSupKeep (page supKept): a supporter's own weapon stays with it in a site raid: it cannot be handed to
## another operative (the PURGE is exempt; 0 = v40). v43: a locker weapon (`lk`, its owner's id) counts as its own.
static func sup_kept(s: BRaidState, w: Dictionary, oid: int) -> bool:
	var lv: BRaidConfigData = s.lv
	var wo: Variant = w.get("own") if w.get("own") != null else w.get("lk")
	if lv == null or lv.dock_rule == 0 or lv.dock_sup_keep == 0 or lv.dock_hq != 0 or wo == null or int(wo) == oid:
		return false
	var ow: Variant = _o(s, wo)
	return ow != null and _is_supporter(ow)


## v41 dockSupPct (page wCalc): true when this operative's shot from weapon `w` deals the reduced supporter share: a
## docked gun of a supporter in a site raid, with dockSupPct under 100.
static func sup_pct_on(s: BRaidState, o: Dictionary, w: Variant) -> bool:
	var lv: BRaidConfigData = s.lv
	return lv != null and lv.dock_rule != 0 and lv.dock_hq == 0 and lv.dock_sup_pct < 100 and _is_supporter(o) and w is Dictionary and (w as Dictionary).get("sock") != null


## v41 (page supTag): what limits a supporter in a neighbor's fight, in a few words ("" for the defender, in the
## PURGE, or with every limit off); `short` leaves out "keeps its own guns" (the beacon label).
static func sup_tag(s: BRaidState, o: Variant, short: bool) -> String:
	if not on(s) or not o is Dictionary or not _is_supporter(o) or s.lv.dock_hq != 0:
		return ""
	var lv: BRaidConfigData = s.lv
	var p: Array[String] = []
	if lv.dock_sup_pct < 100:
		p.append("covering at %d%%" % lv.dock_sup_pct)
	if lv.dock_sup_side != 0:
		p.append("near sockets only")
	if lv.dock_sup_max > 0:
		p.append("max %d gun%s" % [lv.dock_sup_max, "" if lv.dock_sup_max == 1 else "s"])
	if lv.dock_sup_keep != 0 and not short:
		p.append("keeps its own guns")
	return ", ".join(p)


static func _is_supporter(o: Dictionary) -> bool:
	var stn: Variant = o.get("stn")
	return stn is Dictionary and String((stn as Dictionary).get("kind", "")) == RaidPlacement.STN_SUPPORT


static func _ahead_of_front(s: BRaidState, c: int) -> bool:
	var cl: RaidGrid.Cell = s.grid.cells[c]
	for p in cl.paths:
		if int(cl.idx[p]) <= int(s.d["lf"][p]) + s.lv.dock_gap:
			return true
	return false


static func _free_after(s: BRaidState, n: int) -> bool:
	if _ahead_of_front(s, n):
		return false
	var held: int = 0
	for x in s.d["wpns"]:
		if x.get("sock") != null and int(x["sock"]) == n:
			held += 1
	return held < s.lv.dock_per_socket


static func _no(why: String, short: String, text: String) -> Dictionary:
	return {"ok": false, "why": why, "short": short, "text": text}


static func _w(s: BRaidState, wid: int) -> Variant:
	for w in s.d["wpns"]:
		if int(w["id"]) == wid:
			return w
	return null


static func _o(s: BRaidState, id: Variant) -> Variant:
	if id == null:
		return null
	for o in s.d["ops"]:
		if int(o["id"]) == int(id):
			return o
	return null


static func _site(g: RaidGrid, id: String) -> Variant:
	for q in g.sites:
		if String(q["id"]) == id:
			return q
	return null


static func _wname(k: RaidContent, w: Dictionary) -> String:
	return (k.weapons[String(w["k"])] as BWeaponData).display_name + RaidActs._stars(int(w["st"]))
