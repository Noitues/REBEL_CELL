class_name NetrunKitInput
extends RefCounted
## Netrun FASTPATH rev 2 (R2): THE adapter from a real run to NetrunKitCompose's input (see its class doc). Pure (no Node):
## the same run, city seed, PG8a plan and kit give the same input. Rules, never a constant layout:
## - rooms: the run's open and cut-off nodes on the layout's cells (NetrunSectionLayout: column, row >= 0 a storey over
##   grade, row < 0 a band row under it), their real node type and kit kind, their route state;
## - buildings: the run's frontage (NetrunKitBuildings, one per frontage cell) spread along the street, a building's
##   neighbouring cells merged, its storeys clamped and its roof cut by a seeded share; an above-grade room always stands
##   in a building tall enough for it;
## - ground bands: the PG8a plan's bands top down (fill, water table, rock);
## - under grade: every free band cell takes the PG8a volume of its lot and row (a basement under a building, the gallery,
##   duct bank or vault, a cross section of the lot's sewer / storm / metro / tunnel with a run beside it), else a
##   DRESSING room (coordinator ruling (b): cable vault, risers, pump room, sump, valve chamber; their kinds from the
##   street's PG8a infrastructure, else zr_e_kit_c_under.dressing); the left margin takes risers, a free stair gap a valve
##   chamber; the metro band the PG8a metro line and its station.
## Draws: ArtSeed.derive(city_seed, NETRUN_KIT_STREAM, [site, street, entity, slot]).

## The dressing roles the street's PG8a kinds bring (kind -> roles), the rest from the config table.
const ROLE_OF_KIND: Dictionary = {"utility": ["cable_vault"], "sewer": ["pump_room"], "storm": ["sump"]}
## A building's wall material -> its basement's (the kit's basement finishes).
const BASEMENT_MAT: Dictionary = {"brick": "brick", "render": "brick", "concrete": "concrete", "panel": "steel",
	"glass": "steel", "steel": "steel"}

var cfg: CityConfig
var kit: NetrunKitDef
var gr: NetrunKitCompose
var ud: Dictionary
var site: String = ""
var street: String = ""
var city_seed: int = 0


## The composer input of a run. `lay`: NetrunSectionLayout.lay ({cols, cells: id -> Vector2i(column, row)});
## `rooms`: [{"id", "type", "kind", "state" (walked / current / next / ahead), "open": bool, "crew": bool}];
## `links`: [[a, b]] between open rooms; `buildings`: NetrunKitBuildings.of_run; `plan`: the PG8a plan's to_dict ({}:
## none).
static func make(p_cfg: CityConfig, p_kit: NetrunKitDef, lay: Dictionary, rooms: Array, links: Array, buildings: Array,
		plan: Dictionary, p_site: String, p_street: String, p_seed: int) -> Dictionary:
	var a := NetrunKitInput.new()
	a.cfg = p_cfg
	a.kit = p_kit
	a.gr = NetrunKitCompose.grid(p_kit, p_cfg)
	a.ud = p_cfg.zr_e_kit_c_under
	a.site = p_site
	a.street = p_street
	a.city_seed = p_seed
	return a.build(lay, rooms, links, buildings, plan)


func u(ent: String, slot: String) -> float:
	return ArtSeed.uniform(ArtSeed.derive(city_seed, String(RngStreams.NETRUN_KIT_STREAM), [site, street, ent, slot]))


func fu(key: String) -> float:
	return float(ud[key])


func build(lay: Dictionary, rooms: Array, links: Array, buildings: Array, plan: Dictionary) -> Dictionary:
	var cols: int = int(lay.get("cols", 1))
	var width: float = gr.width_of(cols)
	var cells: Dictionary = lay.get("cells", {})
	var rows_n: int = int(ud["rows"])
	var rin: Array = []
	for r: Variant in rooms:
		var d: Dictionary = (r as Dictionary).duplicate()
		var id: int = int(d["id"])
		if not cells.has(id):
			continue
		var cell: Vector2i = cells[id]
		d["col"] = cell.x
		d["up"] = cell.y >= 0
		d["row"] = cell.y if cell.y >= 0 else mini(-1 - cell.y, rows_n - 1)
		rin.append(d)
	rin.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return int(p["id"]) < int(q["id"]))
	var blds: Array = _buildings(buildings, rin, width)
	var strata: Array = plan.get("strata", [])
	var bands: Array = []
	var band_rows: Array = []
	for s0: Variant in strata:
		var s: Dictionary = s0 as Dictionary
		if bool(s.get("band", false)):
			band_rows.append(s)
	band_rows.sort_custom(func(p: Dictionary, q: Dictionary) -> bool:
		return float(p["z0"]) < float(q["z0"]) or (float(p["z0"]) == float(q["z0"]) and String(p["id"]) < String(q["id"])))
	for s: Dictionary in band_rows:
		bands.append(String(s["kind"]))
	if bands.is_empty():
		bands = ["fill", "rock"]
	return {"site_id": site, "street_id": street, "cols": cols, "rooms": rin, "links": links, "buildings": blds,
		"bands": bands, "under": _under(cols, width, rin, links, blds, plan)}


# ---------------------------------------------------------------- buildings

func _buildings(src: Array, rin: Array, width: float) -> Array:
	var n: int = src.size()
	var out: Array = []
	var smin: float = float((ud["storeys"] as Array)[0])
	var smax: float = float((ud["storeys"] as Array)[1])
	for i in n:
		var b: Dictionary = src[i]
		if String(b.get("type", "")) == "":
			continue
		var x0: float = floorf(float(i) * width / float(n))
		var x1: float = floorf(float(i + 1) * width / float(n))
		var bid: String = String(b.get("bid", ""))
		if not out.is_empty() and String((out[-1] as Dictionary)["bid"]) == bid and is_equal_approx(float((out[-1] as Dictionary)["x1"]), x0):
			(out[-1] as Dictionary)["x1"] = x1
			continue
		var st: float = clampf(float(b.get("storeys", smin)), smin, smax)
		var steps: int = int(round(fu("roof_cut") / maxf(fu("roof_step"), 0.01)))
		st -= float(int(u("b:" + bid, "roof") * float(steps + 1))) * fu("roof_step")
		out.append({"bid": bid, "x0": x0, "x1": x1, "storeys": maxf(st, smin - fu("roof_cut")), "material": "",
			"type": String(b.get("type", "")), "age": float(b.get("age", 0.5))})
	# an above-grade room stands in a building tall enough for it (an open lot under it takes its neighbour's building)
	for r: Dictionary in rin:
		if not bool(r["up"]):
			continue
		var rr: Rect2 = gr.room_rect(r)
		var need: float = float(int(r["row"])) + fu("up_room_storeys")
		var host: Dictionary = {}
		for b: Dictionary in out:
			if float(b["x0"]) <= rr.get_center().x and rr.get_center().x < float(b["x1"]):
				host = b
		if host.is_empty():
			var near: Dictionary = {}
			var best: float = INF
			for b: Dictionary in out:
				var dd: float = minf(absf(float(b["x0"]) - rr.get_center().x), absf(float(b["x1"]) - rr.get_center().x))
				if dd < best:
					best = dd
					near = b
			host = {"bid": "room%d" % int(r["id"]), "x0": rr.position.x - gr.f(gr.g, "gap") * 0.5,
				"x1": rr.end.x + gr.f(gr.g, "gap") * 0.5, "storeys": need, "material": "",
				"type": String(near.get("type", "walkup")), "age": float(near.get("age", 0.5))}
			_fit_into_gap(out, host)
			out.append(host)
		host["storeys"] = maxf(float(host["storeys"]), need)
	out.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return float(p["x0"]) < float(q["x0"]))
	_fill_lots(out, width)
	return out


## R2b (the proof's frontage): the buildings close up along the street; one open lot at most stays (the first no wider
## than zr_e_kit_c_under.open_lot_max px, the sky and a billboard through it). Every other lot (and the margins) takes
## a background building: its storeys the lower neighbour's less fill_drop (never under the storey floor), its type and
## age the left neighbour's (else the right's), its wall drawn by the composer's seeded material rule.
func _fill_lots(out: Array, width: float) -> void:
	if out.is_empty():
		return
	var lots: Array[Vector2] = []
	var x: float = 0.0
	for b: Dictionary in out:
		if float(b["x0"]) > x + 1.0:
			lots.append(Vector2(x, float(b["x0"])))
		x = maxf(x, float(b["x1"]))
	if width > x + 1.0:
		lots.append(Vector2(x, width))
	var keep: int = -1
	for i in lots.size():
		if lots[i].x > 0.0 and lots[i].y < width and lots[i].y - lots[i].x <= fu("open_lot_max"):
			keep = i
			break
	var smin: float = float((ud["storeys"] as Array)[0])
	var add: Array = []
	for i in lots.size():
		if i == keep:
			continue
		var lot: Vector2 = lots[i]
		var left: Dictionary = {}
		var right: Dictionary = {}
		for b: Dictionary in out:
			if is_equal_approx(float(b["x1"]), lot.x) or float(b["x1"]) <= lot.x:
				left = b
			elif right.is_empty() and float(b["x0"]) >= lot.y - 1.0:
				right = b
		var src: Dictionary = left if not left.is_empty() else right
		var sts: Array[float] = []
		for nb: Dictionary in [left, right]:
			if not nb.is_empty():
				sts.append(float(nb["storeys"]))
		var st: float = maxf(sts.min() - fu("fill_drop"), smin)
		add.append({"bid": "fill:%d" % int(lot.x), "x0": lot.x, "x1": lot.y, "storeys": st, "material": "",
			"type": String(src.get("type", "walkup")), "age": float(src.get("age", 0.5))})
	out.append_array(add)
	out.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return float(p["x0"]) < float(q["x0"]))


## Trims span `h` to the open ground between the spans of `out`.
func _fit_into_gap(out: Array, h: Dictionary) -> void:
	for b: Dictionary in out:
		var c: float = (float(h["x0"]) + float(h["x1"])) * 0.5
		if float(b["x1"]) <= c:
			h["x0"] = maxf(float(h["x0"]), float(b["x1"]))
		elif float(b["x0"]) >= c:
			h["x1"] = minf(float(h["x1"]), float(b["x0"]))


func _bld_at(blds: Array, x: float) -> Dictionary:
	for b: Dictionary in blds:
		if float(b["x0"]) <= x and x < float(b["x1"]):
			return b
	return {}


# ---------------------------------------------------------------- under grade

func _under(cols: int, width: float, rin: Array, links: Array, blds: Array, plan: Dictionary) -> Array:
	var out: Array = []
	var rows_n: int = int(ud["rows"])
	var strata: Array = plan.get("strata", [])
	var lots: int = maxi(int(plan.get("lots", 1)), 1)
	var lot_m: float = float(plan.get("lot_m", 1.0))
	var span_m: float = maxf(float(lots) * lot_m, 0.001)
	var taken: Dictionary = {}  # Vector2i(col, row) -> true
	for r: Dictionary in rin:
		if not bool(r["up"]) and bool(r.get("open", true)):
			taken[Vector2i(int(r["col"]), int(r["row"]))] = true
	var kinds_all: Dictionary = {}
	for s0: Variant in strata:
		var s: Dictionary = s0 as Dictionary
		if not bool(s.get("band", false)):
			kinds_all[String(s["kind"])] = true
	var roles: Array[String] = _roles(kinds_all)
	# the volumes of the lot under column c's centre, by kind (the first by id)
	var lot_kinds := func(c: int) -> Dictionary:
		var cx: float = gr.xc(c) + kit.col_w * 0.5
		var lot: int = clampi(int(cx / width * float(lots)), 0, lots - 1)
		var d: Dictionary = {}
		for s0: Variant in strata:
			var s: Dictionary = s0 as Dictionary
			if bool(s.get("band", false)) or lot < int(s["lot0"]) or lot > int(s["lot1"]):
				continue
			var k: String = "%s/%s" % [String(s["kind"]), String(s.get("form", ""))]
			if not d.has(k):
				d[k] = s
			if not d.has(String(s["kind"])):
				d[String(s["kind"])] = s
		return d
	# the left margin: risers down the band rows where the street has utilities
	if kinds_all.has("utility"):
		out.append(_vol("risers", "utility", "duct_bank", "", "risers", 0.0, fu("risers_w"),
			gr.feat_bottom(0) + fu("risers_top_dy"), gr.feat_bottom(rows_n - 1)))
	for c in cols:
		var lk: Dictionary = lot_kinds.call(c)
		var x: float = gr.xc(c)
		var bld: Dictionary = _bld_at(blds, x + kit.col_w * 0.5)
		for r in rows_n:
			var cell := Vector2i(c, r)
			if taken.has(cell):
				continue
			var ent: String = "cell/%d/%d" % [c, r]
			var fb: float = gr.feat_bottom(r)
			if r == 0 and lk.has("basement") and not bld.is_empty():
				var mat: String = String(BASEMENT_MAT.get(_mat_hint(bld), "concrete"))
				var bs: Dictionary = lk["basement"]
				var deep: bool = float(bs["z1"]) - float(bs["z0"]) >= fu("basement_deep_m") and rows_n > 1 and not taken.has(Vector2i(c, 1))
				out.append(_vol("bsm/%d" % c, "basement", "slab", mat, "", x, x + kit.col_w, fb - kit.band_h,
					gr.feat_bottom(1) if deep else fb))
				if deep:
					taken[Vector2i(c, 1)] = true
				taken[cell] = true
				continue
			if r == 0 and (lk.has("service_corridor/undercroft") or lk.has("service_corridor/sidewalk")):
				var t0: float = fb - fu("gallery_tall_dy")
				out.append(_vol("gal/%d" % c, "utility", "gallery", "concrete", "", x, x + kit.col_w, t0 - fu("gallery_tall_h"), t0))
				taken[cell] = true
				continue
			var opts: Array[String] = []
			if r == 1:
				if lk.has("data_vault"):
					opts = ["vault"]
				else:
					if lk.has("utility/gallery"):
						opts.append("gallery")
					if lk.has("utility/duct_bank"):
						opts.append("duct")
			elif r >= 2:
				for k: String in ud["section_kinds"]:
					if lk.has(k):
						opts.append("section:" + k)
			for ro: String in roles:
				opts.append("role:" + ro)
			if opts.is_empty():
				continue
			var pick: String = opts[clampi(int(u(ent, "dress") * float(opts.size())), 0, opts.size() - 1)]
			taken[cell] = true
			_dress(out, pick, ent, c, r, x)
	# the free stair gaps (no shaft through them): a valve chamber
	var shafts: Dictionary = {}
	var by_id: Dictionary = {}
	for r: Dictionary in rin:
		by_id[int(r["id"])] = r
	for l: Variant in links:
		var la: Array = l as Array
		var a: Dictionary = by_id.get(int(la[0]), {})
		var b: Dictionary = by_id.get(int(la[1]), {})
		if a.is_empty() or b.is_empty() or absi(int(a["col"]) - int(b["col"])) != 1:
			continue
		if bool(a["up"]) and bool(b["up"]):
			continue
		shafts[mini(int(a["col"]), int(b["col"]))] = true
	if kinds_all.has("utility"):
		for gi in cols - 1:
			if shafts.has(gi) or u("gap/%d" % gi, "valve") >= fu("valve_share"):
				continue
			var gx: float = gr.xc(gi) + kit.col_w + fu("valve_dx")
			out.append(_vol("valve/%d" % gi, "utility", "gallery", "concrete", "valve_chamber", gx, gx + fu("valve_w"), 0.0,
				fu("valve_floor")))
	# the metro band: the PG8a metro line along its lots, its station
	var line := Vector2(INF, -INF)
	var stn := Vector2(INF, -INF)
	for s0: Variant in strata:
		var s: Dictionary = s0 as Dictionary
		if String(s["kind"]) != "metro" or bool(s.get("band", false)):
			continue
		var x0: float = float(s["x0"]) / span_m * width
		var x1: float = float(s["x1"]) / span_m * width
		line = Vector2(minf(line.x, x0), maxf(line.y, x1))
		if String(s.get("form", "")) == "station":
			stn = Vector2(minf(stn.x, x0), maxf(stn.y, x1))
	if line.y > line.x:
		out.append(_vol("metro", "metro", "line", "tunnel_lining", "", line.x, line.y, fu("metro_top"), fu("metro_floor")))
		if stn.y > stn.x:
			out.append(_vol("metro_stn", "metro", "station", "tunnel_lining", "", stn.x, stn.y, fu("metro_top"), fu("metro_floor")))
	else:
		# no metro: the band holds the PG8a deep level under the carriageway (its service corridor, an undercity tunnel)
		var deep_ids: Array = []
		for s0: Variant in strata:
			var s: Dictionary = s0 as Dictionary
			var k: String = "%s/%s" % [String(s["kind"]), String(s.get("form", ""))]
			if (ud["deep_kinds"] as Array).has(k) and not bool(s.get("band", false)):
				deep_ids.append(s)
		deep_ids.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return String(p["id"]) < String(q["id"]))
		var yb: float = fu("metro_floor") - fu("deep_dy")
		for s: Dictionary in deep_ids:
			var x0: float = float(s["x0"]) / span_m * width
			var x1: float = float(s["x1"]) / span_m * width
			out.append(_vol("deep/" + String(s["id"]), String(s["kind"]), String(s.get("form", "")), String(s.get("material", "")), "",
				x0, x1, yb - fu("deep_h"), yb))
	return out


## A building's material hint for its basement: its own, else a draw of its type and age's walls (the composer's rule).
func _mat_hint(b: Dictionary) -> String:
	var m: String = String(b.get("material", ""))
	if m != "":
		return m
	var c: NetrunKitCompose = NetrunKitCompose.grid(kit, cfg)
	c.idx = NetrunKitIndex.new(kit)
	c.city_seed = city_seed
	c.site = site
	c.street = street
	return c.material_of(b)


## The dressing roles of the street: those its PG8a kinds bring, else the config table's (weighted, id order).
func _roles(kinds_all: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var ks: Array = ROLE_OF_KIND.keys()
	IdSort.sort_ids(ks)
	for k: String in ks:
		if kinds_all.has(k):
			for ro: String in ROLE_OF_KIND[k]:
				if not out.has(ro):
					out.append(ro)
	if out.is_empty():
		var tbl: Dictionary = ud["dressing"]
		var ts: Array = tbl.keys()
		IdSort.sort_ids(ts)
		for t: String in ts:
			if float(tbl[t]) > 0.0:
				out.append(t)
	return out


## Cell (c, r)'s volume by `pick`: vault, gallery tiers, duct tiers, a cross section with a run beside it, a role room.
func _dress(out: Array, pick: String, ent: String, c: int, r: int, x: float) -> void:
	var fb: float = gr.feat_bottom(r)
	if pick == "vault":
		out.append(_vol(ent, "data_vault", "vault", "reinforced_concrete", "", x, x + kit.col_w, fb - kit.band_h, fb))
	elif pick == "gallery" or pick == "duct":
		var dys: Array = ud["tier_dy"] if pick == "gallery" else ud["duct_dy"]
		var h: float = fu("tier_h") if pick == "gallery" else fu("duct_h")
		for k in dys.size():
			var yb: float = fb - float(dys[k])
			out.append(_vol("%s/%d" % [ent, k], "utility", "gallery" if pick == "gallery" else "duct_bank", "concrete", "", x,
				x + kit.col_w, yb - h, yb))
	elif pick.begins_with("section:"):
		var k2: String = pick.trim_prefix("section:")
		var sx: float = x + fu("section_dx")
		var yb2: float = fb - fu("section_dy")
		out.append({"id": ent + "/x", "kind": k2, "form": "", "material": "brick" if u(ent, "mat") < 0.5 else "concrete",
			"role": "", "view": "cross_section", "x0": sx, "x1": sx + fu("section_w"), "y0": yb2 - fu("section_w"), "y1": yb2})
		# the run beside it, to the next column: the street's duct bank tiers
		var rx0: float = x + fu("run_dx")
		var rx1: float = gr.xc(c + 1)
		for k in (ud["duct_dy"] as Array).size():
			var yb3: float = fb - float((ud["duct_dy"] as Array)[k])
			out.append(_vol("%s/run%d" % [ent, k], "utility", "duct_bank", "concrete", "", rx0, rx1, yb3 - fu("duct_h"), yb3))
	elif pick.begins_with("role:"):
		out.append(_vol(ent, "utility", "", "concrete", pick.trim_prefix("role:"), x, x + kit.col_w, fb - kit.band_h, fb))


static func _vol(id: String, kind: String, form: String, mat: String, role: String, x0: float, x1: float, y0: float, y1: float) -> Dictionary:
	return {"id": id, "kind": kind, "form": form, "material": mat, "role": role, "view": "", "x0": x0, "x1": x1, "y0": y0, "y1": y1}
