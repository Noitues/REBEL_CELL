class_name NetrunKitPlan
extends RefCounted
## Netrun E13 (the 2D E7 kit, KIT_SPEC "Procgen compatibility" 3): the PURE placement stage of the netrun kit street. From
## the real run layout (NetrunSectionLayout, shaped: columns, rows, the kind zones, the room shapes), the run's frontage
## buildings (NetrunKitBuildings, S5 fields), the run's PG8a underground plan (BCityMap.underground_for(run).to_dict()), the
## kit (NetrunKitDef) and the rooms' light, it places every piece of the picture: a sorted list of placements
##   {"piece_id", "variant", "x", "y", "w", "h", "layer", "light_state", "slots", "tile", "col", "ent"}
## in kit px (x along the street: a layout column is the kit's col_w; y down, grade at 0; an above-grade storey the kit's
## storey_h per zr_e_stage_up_pitch_m, a band row under grade its band_h per the band rows' pitch). Stacking by `layer`
## (KIT_SPEC: sky, facades, strata, features, rooms, glow). Every choice is seeded from procgen identities:
## ArtSeed.derive(city_seed, RngStreams.NETRUN_KIT_STREAM, [site_id, street_id, entity, slot]); no loop-index hash, no
## global RNG. Ties by content id (piece id) then entity (node / building / stratum id). No Node dependency: the 2D view
## (NetrunKitStage) only draws the list.

## The stacking layers (KIT_SPEC order; the marks are the view's, over everything).
enum Layer { SKY = 0, SKYLINE = 1, FACADE = 10, WINDOW = 11, SLAB = 12, SIGN = 13, STRATA = 20, GRADE = 25, FEATURE = 30,
	FILL = 31, CAR = 32, STAIR = 35, CUT = 39, ROOM = 40, GLOW = 60 }
## Light states of a placement.
const LIGHT_NONE := ""
const LIGHT_LEAD := "lead"
const LIGHT_YOU := "you"
const LIGHT_SIDE := "side"
const LIGHT_OFF := "off"
## Buildings past the first and last column each side; the sky's height over grade (px); the depth past the section (m).
const PAST_COLS := 3
const SKY_PX := 2400.0
const DEPTH_PAD_M := 2.0
## A room's poché frame (px) and its glow past its opening (px); a window / sign / car glow's reach (share of its size).
const CUT_PX := 12.0
const GLOW_PX := 26.0
const SMALL_GLOW_K := 0.6
## The room width classes (share of a column): under W13_K w1, under W2_K w13, else w2; taller than TALL_K storeys: tall.
const W13_K := 1.15
const W2_K := 1.65
const TALL_K := 1.5
## The window bays: the bay pitch (share of a window's width) and the sill (share of a storey).
const BAY_K := 2.0
const SILL_K := 0.3
## The metro's cars: the first one this share of a car in, then one slot every CAR_PITCH_K car lengths.
const CAR_LEAD_K := 0.3
const CAR_PITCH_K := 1.35
## The least width (share of a column) of a free stretch that takes a feature or a fill pocket.
const MIN_SPAN_K := 0.25
## The PG8a kinds drawn as a ground band (strata) and the generic top course; the tag a piece carries for a PG8a kind.
const BAND_KINDS: Array[String] = ["fill", "water_table", "rock"]


## The placements of the street (see the class doc). `lay`: NetrunSectionLayout.lay, shaped; `ctx`: {"site_id",
## "street_id", "open_ids": Array[int], "links": [[a, b]], "plan": PG8a to_dict ({} none), "buildings": NetrunKitBuildings
## list (one per run cell), "light": id -> {"state", "col", "k"}, "kinds": id -> room kind}; `kit`: the kit; `city_seed`.
static func make(lay: Dictionary, ctx: Dictionary, kit: NetrunKitDef, cfg: CityConfig, city_seed: int) -> Array[Dictionary]:
	var p := _Builder.new(lay, ctx, kit, cfg, city_seed)
	p.run()
	var out: Array[Dictionary] = p.out
	out.sort_custom(less)
	return out


## The placements' order: layer, then piece id (content id), then entity, then x, then y.
static func less(a: Dictionary, b: Dictionary) -> bool:
	if int(a["layer"]) != int(b["layer"]):
		return int(a["layer"]) < int(b["layer"])
	if String(a["piece_id"]) != String(b["piece_id"]):
		return String(a["piece_id"]) < String(b["piece_id"])
	if String(a["ent"]) != String(b["ent"]):
		return String(a["ent"]) < String(b["ent"])
	if float(a["x"]) != float(b["x"]):
		return float(a["x"]) < float(b["x"])
	return float(a["y"]) < float(b["y"])


## A digest of placements (determinism tests).
static func digest(pl: Array[Dictionary]) -> String:
	return var_to_str(pl).sha256_text()


## The kit px of stage metres (x along, y up from grade) for `kit` and `cfg`. Pure.
static func m2px(cfg: CityConfig, kit: NetrunKitDef, x: float, y: float) -> Vector2:
	var kx: float = kit.col_w / maxf(cfg.zr_e_stage_col_m, 0.001)
	var ky_up: float = kit.storey_h / maxf(cfg.zr_e_stage_up_pitch_m, 0.001)
	var tops: PackedFloat32Array = cfg.zr_e_stage_under_tops_m
	var pitch: float = tops[1] - tops[0] if tops.size() >= 2 else cfg.zr_e_stage_room_m.y
	var ky_dn: float = kit.band_h / maxf(pitch, 0.001)
	return Vector2(x * kx, -y * (ky_up if y >= 0.0 else ky_dn))


## The kit px rect of a layout box (its front face). Pure.
static func box_px(cfg: CityConfig, kit: NetrunKitDef, b: Dictionary) -> Rect2:
	var c: Vector3 = b["centre"]
	var h: Vector3 = b["half"]
	var a: Vector2 = m2px(cfg, kit, c.x - h.x, float(b["top"]))
	var z: Vector2 = m2px(cfg, kit, c.x + h.x, float(b["base"]))
	return Rect2(a, z - a)


class _Builder:
	extends RefCounted
	var lay: Dictionary
	var ctx: Dictionary
	var kit: NetrunKitDef
	var cfg: CityConfig
	var city_seed: int
	var out: Array[Dictionary] = []
	var rooms: Dictionary = {}  # id -> {rect, open, up, tall}
	var taken: Dictionary = {}  # layer -> Array[Rect2] (no overlap within a layer)
	var site: String = ""
	var street: String = ""

	func _init(p_lay: Dictionary, p_ctx: Dictionary, p_kit: NetrunKitDef, p_cfg: CityConfig, p_seed: int) -> void:
		lay = p_lay
		ctx = p_ctx
		kit = p_kit
		cfg = p_cfg
		city_seed = p_seed
		site = String(ctx.get("site_id", ""))
		street = String(ctx.get("street_id", ""))

	func run() -> void:
		var boxes: Dictionary = lay.get("boxes", {})
		var up: Dictionary = lay.get("up", {})
		var open_ids: Array = ctx.get("open_ids", [])
		var ids: Array = boxes.keys()
		IdSort.sort_ids(ids)
		for id in ids:
			var b: Dictionary = boxes[id]
			rooms[id] = {"rect": NetrunKitPlan.box_px(cfg, kit, b), "open": open_ids.has(id), "up": bool(up.get(id, true)),
				"tall": float(b["top"]) - float(b["base"]) > cfg.zr_e_stage_up_pitch_m * NetrunKitPlan.TALL_K}
		var span: float = float(lay.get("x1", 10.0)) - float(lay.get("x0", -10.0))
		var xa: float = _px(float(lay.get("x0", -10.0)) - span, 0.0).x
		var xb: float = _px(float(lay.get("x1", 10.0)) + span, 0.0).x
		_sky(xa, xb)
		_frontage()
		_section(xa, xb)
		_stairs()
		_rooms()

	# ------------------------------------------------------------ helpers

	func _px(x: float, y: float) -> Vector2:
		return NetrunKitPlan.m2px(cfg, kit, x, y)

	## A 0..1 draw for entity `ent`, slot `slot` (ArtSeed.derive on the procgen identities).
	func u(ent: String, slot: String) -> float:
		return ArtSeed.uniform(ArtSeed.derive(city_seed, String(RngStreams.NETRUN_KIT_STREAM), [site, street, ent, slot]))

	## The variant of family `prefix` (tags filtered when `tag` is set; the family when none carries it) for `ent`.
	func pick(prefix: String, ent: String, slot: String, tag: String = "") -> NetrunKitPiece:
		var fam: Array[NetrunKitPiece] = kit.family(prefix)
		if tag != "":
			var tagged: Array[NetrunKitPiece] = []
			for p in fam:
				if p.tags.has(tag):
					tagged.append(p)
			if not tagged.is_empty():
				fam = tagged
		if fam.is_empty():
			return null
		return fam[mini(int(u(ent, slot) * float(fam.size())), fam.size() - 1)]

	## The family piece whose tags carry `tag` (null none: a PG8a kind the kit has no piece for is not drawn).
	func tagged(prefix: String, tag: String, ent: String) -> NetrunKitPiece:
		var hits: Array[NetrunKitPiece] = []
		for p in kit.family(prefix):
			if p.tags.has(tag):
				hits.append(p)
		if hits.is_empty():
			return null
		return hits[mini(int(u(ent, "variant") * float(hits.size())), hits.size() - 1)]

	func put(p: NetrunKitPiece, r: Rect2, layer: int, ent: String, extra: Dictionary = {}) -> void:
		if p == null or r.size.x <= 0.0 or r.size.y <= 0.0:
			return
		var d: Dictionary = {"piece_id": p.piece_id, "variant": p.variant, "x": r.position.x, "y": r.position.y, "w": r.size.x,
			"h": r.size.y, "layer": layer, "light_state": NetrunKitPlan.LIGHT_NONE, "slots": p.slots, "tile": p.tile != "none",
			"col": Color.WHITE, "ent": ent}
		d.merge(extra, true)
		out.append(d)

	## A glow placement (no piece: the drawer's soft light) over `r` in `col`.
	func glow(r: Rect2, col: Color, ent: String, state: String = NetrunKitPlan.LIGHT_NONE) -> void:
		out.append({"piece_id": "glow", "variant": 0, "x": r.position.x, "y": r.position.y, "w": r.size.x, "h": r.size.y,
			"layer": NetrunKitPlan.Layer.GLOW, "light_state": state, "slots": {}, "tile": false, "col": col, "ent": ent})

	## The parts of `r` along x not overlapping what layer `layer` already holds nor the room shells (`avoid`).
	func free_parts(r: Rect2, layer: int, avoid: Array[Rect2]) -> Array[Rect2]:
		var cuts: Array[Vector2] = []
		var held: Array = taken.get(layer, [])
		for s in held + avoid:
			var sr: Rect2 = s
			if sr.end.y > r.position.y and sr.position.y < r.end.y:
				cuts.append(Vector2(sr.position.x, sr.end.x))
		cuts.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
		var parts: Array[Rect2] = []
		var x: float = r.position.x
		var min_w: float = kit.col_w * NetrunKitPlan.MIN_SPAN_K
		for c in cuts:
			if c.y <= x:
				continue
			if c.x > x + min_w and c.x > r.position.x:
				parts.append(Rect2(x, r.position.y, minf(c.x, r.end.x) - x, r.size.y))
			x = maxf(x, c.y)
			if x >= r.end.x:
				break
		if r.end.x > x + min_w:
			parts.append(Rect2(x, r.position.y, r.end.x - x, r.size.y))
		return parts

	func hold(layer: int, r: Rect2) -> void:
		if not taken.has(layer):
			taken[layer] = []
		(taken[layer] as Array).append(r)

	func shells() -> Array[Rect2]:
		var out_s: Array[Rect2] = []
		var ids: Array = rooms.keys()
		IdSort.sort_ids(ids)
		for id in ids:
			if not bool((rooms[id] as Dictionary)["up"]):
				out_s.append(((rooms[id] as Dictionary)["rect"] as Rect2).grow(NetrunKitPlan.CUT_PX))
		return out_s

	# ------------------------------------------------------------ the sky and the frontage

	func _sky(xa: float, xb: float) -> void:
		var top: float = -kit.storey_h * float(cfg.zr_e_kit_storeys.y)
		out.append({"piece_id": "sky_fill", "variant": 0, "x": xa, "y": -NetrunKitPlan.SKY_PX, "w": xb - xa, "h": NetrunKitPlan.SKY_PX,
			"layer": NetrunKitPlan.Layer.SKY, "light_state": "", "slots": {}, "tile": false, "col": cfg.zr_e_stage_sky_col, "ent": "sky"})
		var g: NetrunKitPiece = kit.piece("sky_glow")
		if g != null:
			put(g, Rect2(xa, top - g.size.y, xb - xa, g.size.y), NetrunKitPlan.Layer.SKY, "sky/glow")
		var sb: NetrunKitPiece = pick("sky_band", "sky", "band")
		if sb != null:
			put(sb, Rect2(xa, top - sb.size.y + kit.storey_h, xb - xa, sb.size.y), NetrunKitPlan.Layer.SKYLINE, "sky/band")

	## The frontage: a building per column from the run's frontage (NetrunKitBuildings: type, material, storeys, retail
	## ground, lit seed), PAST_COLS more each side from the run's ends; its wall module by its material, windows by bay lit
	## from its lit seed (zr_e_stage_win_lit of them), the shop band on a retail ground, a slab at every storey line, piers,
	## the roof crown, a sign on some (zr_e_stage_sign_share).
	func _frontage() -> void:
		var cols: int = int(lay.get("cols", 1))
		var blds: Array = ctx.get("buildings", [])
		var cw: float = kit.col_w
		for li in range(-NetrunKitPlan.PAST_COLS, cols + NetrunKitPlan.PAST_COLS):
			var bi: int = clampi(int(floor((float(li) + 0.5) / maxf(float(cols), 1.0) * float(blds.size()))), 0, maxi(blds.size() - 1, 0))
			var bd: Dictionary = blds[bi] if not blds.is_empty() else {}
			var bid: String = "%s#%d" % [String(bd.get("bid", "")), li]  # a column of the run's frontage
			var xc: float = _px(NetrunSectionLayout.col_x(cfg, cols, li), 0.0).x
			var x0: float = xc - cw * 0.5
			var st: int = clampi(int(bd.get("storeys", cfg.zr_e_kit_storeys.x)), cfg.zr_e_kit_storeys.x, cfg.zr_e_kit_storeys.y)
			if String(bd.get("type", "x")) == "":
				st = cfg.zr_e_kit_storeys.x  # an open lot: the low wall behind it
			var hgt: float = -float(st) * kit.storey_h
			var mat: String = String(bd.get("material", ""))
			put(pick("facade_wall", bid, "wall", mat), Rect2(x0, hgt, cw, -hgt), NetrunKitPlan.Layer.FACADE, "b:" + bid)
			var win: NetrunKitPiece = kit.piece("facade_window_unlit")
			var lit: NetrunKitPiece = kit.piece("facade_window_lit")
			if win != null and lit != null:
				var bays: int = maxi(int(cw / (win.size.x * NetrunKitPlan.BAY_K)), 1)
				var pitch: float = cw / float(bays)
				var s0: int = 1 if bool(bd.get("retail_ground", false)) else 0
				for s in range(s0, st):
					var wy: float = -float(s) * kit.storey_h - kit.storey_h * NetrunKitPlan.SILL_K - win.size.y
					for b in bays:
						var on: bool = u("b:" + bid, "win/%d/%d" % [s, b]) < cfg.zr_e_stage_win_lit
						var r := Rect2(x0 + pitch * (float(b) + 0.5) - win.size.x * 0.5, wy, win.size.x, win.size.y)
						put(lit if on else win, r, NetrunKitPlan.Layer.WINDOW, "b:%s/w%d.%d" % [bid, s, b])
						if on:
							glow(r.grow(win.size.x * NetrunKitPlan.SMALL_GLOW_K), cfg.zr_e_stage_win_lit_col, "b:%s/w%d.%d" % [bid, s, b])
				if s0 == 1:
					var shop: NetrunKitPiece = kit.piece("facade_shop")
					if shop != null:
						put(shop, Rect2(x0, -shop.size.y, cw, shop.size.y), NetrunKitPlan.Layer.WINDOW, "b:%s/shop" % bid)
						glow(Rect2(x0, -shop.size.y, cw, shop.size.y).grow(shop.size.y * 0.3), cfg.zr_e_stage_win_lit_col, "b:%s/shop" % bid)
			var slab: NetrunKitPiece = kit.piece("facade_slab")
			if slab != null:
				for s2 in range(1, st):
					put(slab, Rect2(x0, -float(s2) * kit.storey_h - slab.size.y * 0.5, cw, slab.size.y), NetrunKitPlan.Layer.SLAB,
						"b:%s/slab%d" % [bid, s2])
			var pier: NetrunKitPiece = kit.piece("facade_pier")
			if pier != null:
				put(pier, Rect2(x0, hgt, pier.size.x, -hgt), NetrunKitPlan.Layer.SLAB, "b:%s/pier_l" % bid)
				put(pier, Rect2(x0 + cw - pier.size.x, hgt, pier.size.x, -hgt), NetrunKitPlan.Layer.SLAB, "b:%s/pier_r" % bid)
			var roof: NetrunKitPiece = kit.piece("facade_roof")
			if roof != null:
				put(roof, Rect2(x0, hgt - roof.size.y, cw, roof.size.y), NetrunKitPlan.Layer.SLAB, "b:%s/roof" % bid)
			if u("b:" + bid, "sign") < cfg.zr_e_stage_sign_share:
				var sg: NetrunKitPiece = pick("facade_sign", bid, "sign_kind")
				if sg != null:
					var sx: float = x0 + 6.0 if u("b:" + bid, "sign_side") < 0.5 else x0 + cw - sg.size.x - 6.0
					var sr := Rect2(sx, hgt + kit.storey_h * 0.4, sg.size.x, sg.size.y)
					put(sg, sr, NetrunKitPlan.Layer.SIGN, "b:%s/sign" % bid)
					glow(sr.grow(sg.size.x * NetrunKitPlan.SMALL_GLOW_K), cfg.zr_e_kit_sign_glow_col, "b:%s/sign" % bid)

	# ------------------------------------------------------------ the section (PG8a)

	## The section from the run's PG8a plan: its ground bands (fill, water table, rock) as strata at their depths (the paving
	## course over them), its volumes (utility, sewer, storm, basement, service corridor, metro, tunnel, data vault) as the
	## kit's features tagged with their kind, placed at their stretch along the street and their depth, cut round the rooms;
	## a kind the kit has no piece for is not drawn. Generic fill only in the room rows' empty stretches.
	func _section(xa: float, xb: float) -> void:
		var plan: Dictionary = ctx.get("plan", {})
		var strata: Array = plan.get("strata", [])
		var cols: int = int(lay.get("cols", 1))
		var gx0: float = -float(cols) * cfg.zr_e_stage_col_m * 0.5
		var length_m: float = maxf(float(plan.get("lots", 0)) * float(plan.get("lot_m", 0.0)), 0.0)
		var zmax: float = 0.0
		for s: Dictionary in strata:
			length_m = maxf(length_m, float(s.get("x1", 0.0)))
			if not bool(s.get("band", false)):
				zmax = maxf(zmax, float(s.get("z1", 0.0)))
		var kx: float = float(cols) * cfg.zr_e_stage_col_m / maxf(length_m, 0.001)
		var kz: float = cfg.zr_e_stage_depth_m / maxf(zmax, 0.001)
		var bottom: float = _px(0.0, -cfg.zr_e_stage_depth_m - NetrunKitPlan.DEPTH_PAD_M).y
		# the paving course, then the plan's bands (each from its top to the next band's top or the bottom)
		var pv: NetrunKitPiece = pick("stratum_paving", "paving", "variant")
		var pave_y: float = _px(0.0, -cfg.zr_e_stage_bands_m[0]).y if not cfg.zr_e_stage_bands_m.is_empty() else 0.0
		put(pv, Rect2(xa, 0.0, xb - xa, pave_y), NetrunKitPlan.Layer.STRATA, "stratum/paving")
		var bands: Array[Dictionary] = []
		for s2: Dictionary in strata:
			if bool(s2.get("band", false)):
				bands.append(s2)
		bands.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return float(a["z0"]) < float(b["z0"]) or (float(a["z0"]) == float(b["z0"]) and String(a["id"]) < String(b["id"])))
		if bands.is_empty():
			# no plan: the kit's generic ground (fill to rock) under the paving, empty space only
			put(pick("stratum_fill", "ground", "variant"), Rect2(xa, pave_y, xb - xa, bottom - pave_y), NetrunKitPlan.Layer.STRATA, "stratum/ground")
		for i in bands.size():
			var bk: String = String(bands[i]["kind"])
			var y0: float = maxf(_px(0.0, -float(bands[i]["z0"]) * kz).y, pave_y)
			var y1: float = bottom if i == bands.size() - 1 else _px(0.0, -float(bands[i + 1]["z0"]) * kz).y
			var sp: NetrunKitPiece = tagged("stratum", bk, "stratum/" + String(bands[i]["id"]))
			put(sp, Rect2(xa, y0, xb - xa, y1 - y0), NetrunKitPlan.Layer.STRATA, "stratum/" + String(bands[i]["id"]))
		var g: NetrunKitPiece = kit.piece("cut_grade")
		if g != null:
			put(g, Rect2(xa, -g.size.y * 0.5, xb - xa, g.size.y), NetrunKitPlan.Layer.GRADE, "grade")
		# the volumes, by kind then id (ties by content id), cut round the room shells and each other
		var vols: Array[Dictionary] = []
		for s3: Dictionary in strata:
			if not bool(s3.get("band", false)):
				vols.append(s3)
		vols.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return String(a["kind"]) < String(b["kind"]) or (String(a["kind"]) == String(b["kind"]) and String(a["id"]) < String(b["id"])))
		var avoid: Array[Rect2] = shells()
		for v: Dictionary in vols:
			var vk: String = String(v["kind"])
			var ent: String = "vol/" + String(v["id"])
			var l: NetrunKitPiece = tagged("feature", vk, ent)
			if l == null:
				continue
			var fam: String = l.piece_id.trim_suffix("_l").trim_suffix("_m").trim_suffix("_r")
			var r0: Vector2 = _px(gx0 + float(v["x0"]) * kx, -float(v["z0"]) * kz)
			var r1: Vector2 = _px(gx0 + float(v["x1"]) * kx, -float(v["z1"]) * kz)
			var vr := Rect2(r0, r1 - r0).abs()
			for part in free_parts(vr, NetrunKitPlan.Layer.FEATURE, avoid):
				_run(fam, part, "%s/%d" % [ent, int(round(part.position.x))])
				hold(NetrunKitPlan.Layer.FEATURE, part)
				if vk == String(Underground.K_METRO):
					_metro_dress(part, "%s/%d" % [ent, int(round(part.position.x))])
		_fill(avoid, xa, xb)

	## A feature run over `r`: its family's left cap, mid tile and right cap when it has them, else its one piece stretched.
	func _run(fam: String, r: Rect2, ent: String) -> void:
		var l: NetrunKitPiece = kit.piece(fam + "_l")
		var m: NetrunKitPiece = kit.piece(fam + "_m")
		var rr: NetrunKitPiece = kit.piece(fam + "_r")
		if l != null and m != null and rr != null and r.size.x > l.size.x + rr.size.x:
			put(l, Rect2(r.position.x, r.position.y, l.size.x, r.size.y), NetrunKitPlan.Layer.FEATURE, ent + "/l")
			put(m, Rect2(r.position.x + l.size.x, r.position.y, r.size.x - l.size.x - rr.size.x, r.size.y), NetrunKitPlan.Layer.FEATURE, ent + "/m")
			put(rr, Rect2(r.end.x - rr.size.x, r.position.y, rr.size.x, r.size.y), NetrunKitPlan.Layer.FEATURE, ent + "/r")
			return
		var one: NetrunKitPiece = kit.piece(fam)
		if one == null:
			one = m if m != null else l
		put(one, r, NetrunKitPlan.Layer.FEATURE, ent)

	## The plan's metro run `r` dressed: the platform along its floor, lit cars on it (zr_e_kit_car_share of the car slots,
	## each its own glow), seeded per car slot.
	func _metro_dress(r: Rect2, ent: String) -> void:
		var pl: NetrunKitPiece = kit.piece("feature_metro_platform")
		var ph: float = pl.size.y if pl != null else 0.0
		if pl != null:
			put(pl, Rect2(r.position.x, r.end.y - ph, r.size.x, ph), NetrunKitPlan.Layer.CAR, ent + "/platform")
		var car: NetrunKitPiece = kit.piece("feature_metro_car")
		if car == null:
			return
		var x: float = r.position.x + car.size.x * NetrunKitPlan.CAR_LEAD_K
		while x + car.size.x < r.end.x:
			var ce: String = "%s/car/%d" % [ent, int(round(x))]
			if u(ce, "on") < cfg.zr_e_kit_car_share:
				var cr := Rect2(x, r.end.y - ph - car.size.y, car.size.x, car.size.y)
				put(car, cr, NetrunKitPlan.Layer.CAR, ce)
				glow(cr.grow(car.size.y * NetrunKitPlan.SMALL_GLOW_K * 0.5), cfg.zr_e_kit_car_glow_col, ce)
			x += car.size.x * NetrunKitPlan.CAR_PITCH_K

	## Generic fill (pockets of the kit's untagged features) in the room rows' stretches (xa..xb) no volume or room holds.
	func _fill(avoid: Array[Rect2], xa: float, xb: float) -> void:
		var wt: float = cfg.zr_e_stage_cell_wall_m
		var fill: Array[NetrunKitPiece] = []
		for p in kit.family("feature"):
			if p.tags.is_empty() and not p.piece_id.ends_with("_l") and not p.piece_id.ends_with("_m") and not p.piece_id.ends_with("_r") \
					and p.piece_id != "feature_rider":
				fill.append(p)
		if fill.is_empty():
			return
		for row: int in [-1, -2]:
			var sp: Vector2 = NetrunSectionLayout.row_span(cfg, row)
			var y0: float = _px(0.0, sp.y + wt).y
			var y1: float = _px(0.0, sp.x - wt).y
			var band := Rect2(xa, y0, xb - xa, y1 - y0)
			for part in free_parts(band, NetrunKitPlan.Layer.FEATURE, avoid):
				var x: float = part.position.x
				while x < part.end.x:
					var ent: String = "fill/%d/%d" % [row, int(round(x))]
					var p: NetrunKitPiece = fill[mini(int(u(ent, "piece") * float(fill.size())), fill.size() - 1)]
					var hh: float = minf(p.size.y, part.size.y)
					var w: float = p.size.x * hh / maxf(p.size.y, 1.0)
					if x + w > part.end.x:
						break
					if u(ent, "ground") >= cfg.zr_e_kit_ground_share:
						var r := Rect2(x, part.end.y - hh, w, hh)
						put(p, r, NetrunKitPlan.Layer.FILL, ent)
					x += w + kit.col_w * lerpf(0.05, 0.5, u(ent, "gap"))

	# ------------------------------------------------------------ stairs and rooms

	## A stair core in its building for each link between open rooms of neighbouring columns (the column line, floor to
	## floor and a head over the upper one).
	func _stairs() -> void:
		var cells: Dictionary = lay.get("cells", {})
		var boxes: Dictionary = lay.get("boxes", {})
		var open_ids: Array = ctx.get("open_ids", [])
		var core: NetrunKitPiece = kit.piece("stair_core")
		if core == null:
			return
		for ln: Array in ctx.get("links", []):
			var a: int = int(ln[0])
			var b: int = int(ln[1])
			if not cells.has(a) or not cells.has(b) or not open_ids.has(a) or not open_ids.has(b):
				continue
			var ca: Vector2i = cells[a]
			var cb: Vector2i = cells[b]
			if absi(ca.x - cb.x) != 1:
				continue
			var xm: float = NetrunSectionLayout.col_x(cfg, int(lay.get("cols", 1)), mini(ca.x, cb.x)) + cfg.zr_e_stage_col_m * 0.5
			var ya: float = float((boxes[a] as Dictionary)["base"])
			var yb: float = float((boxes[b] as Dictionary)["base"])
			var top: Vector2 = _px(xm, maxf(ya, yb) + cfg.zr_e_stage_room_m.y * NetrunSectionLayout.SHAFT_HEAD_K)
			var bot: Vector2 = _px(xm, minf(ya, yb))
			put(core, Rect2(top.x - core.size.x * 0.5, top.y, core.size.x, bot.y - top.y), NetrunKitPlan.Layer.STAIR,
				"stair/%d-%d" % [a, b])

	## The rooms: an open room's piece (its kind, its width class, tall for two storeys) in its light state with its cut
	## frame and its glow; a cut-off room under grade a built wall (above grade the plain facade shows).
	func _rooms() -> void:
		var ids: Array = rooms.keys()
		IdSort.sort_ids(ids)
		var light: Dictionary = ctx.get("light", {})
		var kinds: Dictionary = ctx.get("kinds", {})
		for id in ids:
			var rm: Dictionary = rooms[id]
			var r: Rect2 = rm["rect"]
			var ent: String = "node/%d" % int(id)
			if not bool(rm["open"]):
				if not bool(rm["up"]):
					put(pick("feature_built_wall", ent, "variant"), r, NetrunKitPlan.Layer.ROOM, ent, {"light_state": NetrunKitPlan.LIGHT_OFF})
				continue
			var kind: String = String(kinds.get(id, ""))
			var wk: float = r.size.x / kit.col_w
			var wc: String = "tall" if bool(rm["tall"]) else ("w1" if wk < NetrunKitPlan.W13_K else ("w13" if wk < NetrunKitPlan.W2_K else "w2"))
			var p: NetrunKitPiece = pick("room_%s_%s" % [kind, wc], ent, "variant")
			if p == null:
				p = pick("room_server_rack_%s" % wc, ent, "variant")
			var lt: Dictionary = light.get(id, {})
			var state: String = String(lt.get("state", NetrunKitPlan.LIGHT_SIDE))
			var k: float = float(lt.get("k", cfg.zr_e_stage_dim_k))
			var lc: Color = lt.get("col", cfg.zr_e_stage_side_cool)
			var cut: NetrunKitPiece = kit.piece("cut_frame")
			if cut != null:
				put(cut, r.grow(NetrunKitPlan.CUT_PX), NetrunKitPlan.Layer.CUT, ent)
			put(p, r, NetrunKitPlan.Layer.ROOM, ent, {"light_state": state, "col": Color(lc * k, 1.0), "k": k})
			glow(r.grow(NetrunKitPlan.GLOW_PX), Color(lc * k * cfg.zr_e_kit_room_glow, 1.0), ent, state)
