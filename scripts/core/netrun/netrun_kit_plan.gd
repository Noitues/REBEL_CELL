class_name NetrunKitPlan
extends RefCounted
## Netrun E13 (the 2D E7 kit, KIT_SPEC "Procgen compatibility" 3): the PURE placement stage of the netrun kit street. From
## the real run layout (NetrunSectionLayout, shaped: columns, rows, the kind zones, the room shapes), the run's frontage
## buildings (NetrunKitBuildings, S5 fields), the run's PG8a underground plan (BCityMap.underground_of(run).to_dict()), the
## kit (NetrunKitDef) and the rooms' light, it places every piece of the picture: a sorted list of placements
##   {"piece_id", "variant", "x", "y", "w", "h", "layer", "order", "group", "light_state", "slots", "tile", "col", "ent",
##    "glow", "glow_pad", "glow_k", "glow_col", "blend"}
## in kit px (x along the street: a layout column is the kit's col_w; y down, grade at 0; an above-grade storey the kit's
## storey_h per zr_e_stage_up_pitch_m, a band row under grade its band_h per the band rows' pitch). Stacking by the kit's
## own `layer` per piece. Every piece is picked through NetrunKitIndex by the kit's fields (kind, zone, room_kind, part,
## family, tags: type, age, material, pg8a_kind / form, role, width, lit, node_types, view), never by id, so a renamed or
## added piece needs no code change; the few elements no field tells apart are family stems in config
## (zr_e_kit_elements). Every choice is seeded from procgen identities: ArtSeed.derive(city_seed,
## RngStreams.NETRUN_KIT_STREAM, [site_id, street_id, entity, slot]); no loop-index hash, no global RNG. Ties by content id
## (piece id) then entity (node / building / stratum id). No Node dependency: the 2D view (NetrunKitStage) only draws.

## Light states of a placement (the room's route ring: lead = NEXT, you = YOU, side = AHEAD, off = walked or cut off).
const LIGHT_NONE := ""
const LIGHT_LEAD := "lead"
const LIGHT_YOU := "you"
const LIGHT_SIDE := "side"
const LIGHT_OFF := "off"
## The light states by rank (a stair takes its brighter end's).
const LIGHT_RANK: Array[String] = ["", "off", "side", "you", "lead"]
## The sky's colour field (no piece) and its layer; the placements' groups (what a placement is to the tests and the
## view; the stacking is the kit's layer).
const SKY_FILL := "sky_fill"
const SKY_LAYER := -1
const G_SKY := "sky"
const G_FACADE := "facade"
const G_STRATUM := "stratum"
const G_FEATURE := "feature"
const G_DRESS := "dress"
const G_FILL := "fill"
const G_STAIR := "stair"
const G_CUT := "cut"
const G_ROOM := "room"
## Buildings past the first and last column each side; the sky's height over grade (px); the depth past the section (m).
const PAST_COLS := 3
const SKY_PX := 2400.0
const DEPTH_PAD_M := 2.0
## A room's poché frame past its opening (px).
const CUT_PX := 12.0
## Taller than TALL_K storeys: a tall room.
const TALL_K := 1.5
## The window bays: the bay pitch (share of a window's width) and the sill (share of a storey); a lit element at least
## BAND_K of a column wide is a band (a ribbon, a clerestory) along its storey, not a bay window.
const BAY_K := 2.0
const SILL_K := 0.3
## With two or more window rows a storey: the lowest and highest row's sill (share of a storey; the kit proof's rows).
const SILL_LO_K := 0.12
const SILL_HI_K := 0.62
const BAND_K := 0.5
## The metro's cars: the first one this share of a car in, then one slot every CAR_PITCH_K car lengths.
const CAR_LEAD_K := 0.3
const CAR_PITCH_K := 1.35
## The least width (share of a column) of a free stretch that takes a feature or a fill pocket.
const MIN_SPAN_K := 0.25
## The kit's width classes (tags.width) by the columns they span.
const WIDTHS: Dictionary = {"w1": 1.0, "w13": 1.3, "w2": 2.0}


## The placements of the street (see the class doc). `lay`: NetrunSectionLayout.lay, shaped; `ctx`: {"site_id",
## "street_id", "open_ids": Array[int], "links": [[a, b]], "plan": PG8a to_dict ({} none), "buildings": NetrunKitBuildings
## list (one per run cell), "light": id -> {"state", "col", "k"}, "kinds": id -> room kind, "types": id -> node type};
## `kit`: the kit; `city_seed`.
static func make(lay: Dictionary, ctx: Dictionary, kit: NetrunKitDef, cfg: CityConfig, city_seed: int) -> Array[Dictionary]:
	var p := _Builder.new(lay, ctx, kit, cfg, city_seed)
	p.run()
	var out: Array[Dictionary] = p.out
	out.sort_custom(less)
	return out


## The lookups of `make` (same inputs) that found no piece: "group entity" each, in the order made (nothing is drawn for
## them). The view logs them (zr_e_kit_log_misses).
static func misses(lay: Dictionary, ctx: Dictionary, kit: NetrunKitDef, cfg: CityConfig, city_seed: int) -> PackedStringArray:
	var p := _Builder.new(lay, ctx, kit, cfg, city_seed)
	p.run()
	return p.missed


## The placements' order: layer, then order (a stratum's depth rank), then piece id (content id), then entity, x, y.
static func less(a: Dictionary, b: Dictionary) -> bool:
	if int(a["layer"]) != int(b["layer"]):
		return int(a["layer"]) < int(b["layer"])
	if int(a["order"]) != int(b["order"]):
		return int(a["order"]) < int(b["order"])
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


## The widest kit width class (WIDTHS) that fits `cols_free` columns (w1 at least). Pure.
static func width_for(cols_free: float) -> String:
	var best: String = "w1"
	var bw: float = 0.0
	var keys: Array = WIDTHS.keys()
	keys.sort()
	for k: String in keys:
		var w: float = float(WIDTHS[k])
		if w <= cols_free + 0.01 and w > bw:
			best = k
			bw = w
	return best


class _Builder:
	extends RefCounted
	var lay: Dictionary
	var ctx: Dictionary
	var kit: NetrunKitDef
	var idx: NetrunKitIndex
	var cfg: CityConfig
	var city_seed: int
	var out: Array[Dictionary] = []
	var rooms: Dictionary = {}  # id -> {rect, open, up, tall}
	var taken: Dictionary = {}  # group -> Array[Rect2] (no overlap within a group)
	var site: String = ""
	var street: String = ""
	var el: Dictionary = {}
	var deep_y: float = -1.0  # the next free depth (px) under the room rows for a run the rooms would hide (-1: unset)
	var vol_px: Array[Dictionary] = []
	var missed: PackedStringArray = PackedStringArray()  # the plan's volumes in px: {"kind", "rect"} (the rooms' hosts)

	func _init(p_lay: Dictionary, p_ctx: Dictionary, p_kit: NetrunKitDef, p_cfg: CityConfig, p_seed: int) -> void:
		lay = p_lay
		ctx = p_ctx
		kit = p_kit
		idx = NetrunKitIndex.new(p_kit)
		cfg = p_cfg
		city_seed = p_seed
		site = String(ctx.get("site_id", ""))
		street = String(ctx.get("street_id", ""))
		el = cfg.zr_e_kit_elements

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

	## One piece of `pieces` for `ent`: first its family (a variant group) by the draw `slot`/family, then its variant.
	func pick(pieces: Array[NetrunKitPiece], ent: String, slot: String) -> NetrunKitPiece:
		if pieces.is_empty():
			return null
		var fams: Dictionary = idx.families(pieces)
		var names: Array[String] = NetrunKitIndex.names(fams)
		var fam: String = names[clampi(int(u(ent, slot + "/family") * float(names.size())), 0, names.size() - 1)]
		return NetrunKitIndex.choose(fams[fam], u(ent, slot + "/variant"))

	## The family stem of element `name` (zr_e_kit_elements; an unknown element matches nothing).
	func stem(name: String) -> String:
		return String(el.get(name, "?"))

	func put(p: NetrunKitPiece, r: Rect2, group: String, ent: String, extra: Dictionary = {}) -> void:
		if p == null:
			missed.append("%s %s" % [group, ent])
			return
		if r.size.x <= 0.0 or r.size.y <= 0.0:
			return
		var d: Dictionary = {"piece_id": p.piece_id, "variant": p.variant, "x": r.position.x, "y": r.position.y, "w": r.size.x,
			"h": r.size.y, "layer": p.layer, "order": 0, "group": group, "light_state": NetrunKitPlan.LIGHT_NONE,
			"slots": p.slots, "tile": p.tile, "col": Color.WHITE, "ent": ent, "glow": p.glow, "glow_pad": p.glow_pad,
			"glow_k": cfg.zr_e_kit_glow_piece_k if p.glow != "" else 0.0, "glow_col": Color.WHITE, "blend": idx.tag(p, "blend")}
		d.merge(extra, true)
		out.append(d)

	## The parts of `r` along x not overlapping what group `group` already holds nor the room shells (`avoid`).
	func free_parts(r: Rect2, group: String, avoid: Array[Rect2]) -> Array[Rect2]:
		var cuts: Array[Vector2] = []
		var held: Array = taken.get(group, [])
		for s in held + avoid:
			var sr: Rect2 = s
			if sr.end.y > r.position.y and sr.position.y < r.end.y:
				cuts.append(Vector2(sr.position.x, sr.end.x))
		cuts.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x or (a.x == b.x and a.y < b.y))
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

	func hold(group: String, r: Rect2) -> void:
		if not taken.has(group):
			taken[group] = []
		(taken[group] as Array).append(r)

	func shells() -> Array[Rect2]:
		var out_s: Array[Rect2] = []
		var ids: Array = rooms.keys()
		IdSort.sort_ids(ids)
		for id in ids:
			if not bool((rooms[id] as Dictionary)["up"]) and bool((rooms[id] as Dictionary)["open"]):
				out_s.append(((rooms[id] as Dictionary)["rect"] as Rect2).grow(NetrunKitPlan.CUT_PX))
		return out_s

	## The frontage building over street x `x` (kit px): the run's frontage spread over the layout's columns.
	func bld_at(x: float) -> Dictionary:
		var blds: Array = ctx.get("buildings", [])
		if blds.is_empty():
			return {}
		var cols: int = int(lay.get("cols", 1))
		var li: float = x / kit.col_w + float(cols - 1) * 0.5
		var bi: int = clampi(int(floor((li + 0.5) / maxf(float(cols), 1.0) * float(blds.size()))), 0, blds.size() - 1)
		return blds[bi]

	# ------------------------------------------------------------ the sky and the frontage

	## The sky: its colour field, the far city band (role far_city) standing zr_e_kit_sky_base_storeys over grade, the haze (role haze)
	## over it and the rain (role rain, at zr_e_kit_rain_k) over the street.
	func _sky(xa: float, xb: float) -> void:
		out.append({"piece_id": NetrunKitPlan.SKY_FILL, "variant": 0, "x": xa, "y": -NetrunKitPlan.SKY_PX, "w": xb - xa,
			"h": NetrunKitPlan.SKY_PX, "layer": NetrunKitPlan.SKY_LAYER, "order": 0, "group": NetrunKitPlan.G_SKY,
			"light_state": "", "slots": {}, "tile": "none", "col": cfg.zr_e_stage_sky_col, "ent": "sky", "glow": "",
			"glow_pad": 0.0, "glow_k": 0.0, "glow_col": Color.WHITE, "blend": ""})
		var low: float = -kit.storey_h * cfg.zr_e_kit_sky_base_storeys
		var sb: NetrunKitPiece = pick(idx.find({"kind": "sky", "role": "far_city"}), "sky", "band")
		if sb != null:
			put(sb, Rect2(xa, low - sb.size.y, xb - xa, sb.size.y), NetrunKitPlan.G_SKY, "sky/band")
			var g: NetrunKitPiece = pick(idx.find({"kind": "sky", "role": "haze"}), "sky", "haze")
			if g != null:
				put(g, Rect2(xa, low - sb.size.y, xb - xa, g.size.y), NetrunKitPlan.G_SKY, "sky/haze")
		var rn: NetrunKitPiece = pick(idx.find({"kind": "sky", "role": "rain"}), "sky", "rain")
		if rn != null and cfg.zr_e_kit_rain_k > 0.0:
			put(rn, Rect2(xa, -NetrunKitPlan.SKY_PX, xb - xa, NetrunKitPlan.SKY_PX), NetrunKitPlan.G_SKY, "sky/rain",
				{"col": Color(1.0, 1.0, 1.0, cfg.zr_e_kit_rain_k)})

	## The frontage: a building per column from the run's frontage (NetrunKitBuildings: S5 type, age, storeys, retail
	## ground), PAST_COLS more each side; an open lot leaves the sky. Its wall by its type and age (the kit's per-material
	## type lists and age ranges; a material drawn among the matches), the piers, slabs and coping of that material, its
	## ground floor by type and retail ground, its lit elements by type (bay windows, ribbons or clerestories: whichever
	## the kit lists for the type, zr_e_stage_win_lit of them lit) and the shade over it.
	func _frontage() -> void:
		var cols: int = int(lay.get("cols", 1))
		var cw: float = kit.col_w
		for li in range(-NetrunKitPlan.PAST_COLS, cols + NetrunKitPlan.PAST_COLS):
			var xc: float = _px(NetrunSectionLayout.col_x(cfg, cols, li), 0.0).x
			var bd: Dictionary = bld_at(xc)
			var bid: String = "%s#%d" % [String(bd.get("bid", "")), li]  # a column of the run's frontage
			var typ: String = String(bd.get("type", ""))
			if typ == "" and not bd.is_empty():
				continue  # an open lot
			var ent: String = "b:" + bid
			var age: float = float(bd.get("age", 0.5))
			var x0: float = xc - cw * 0.5
			var st: int = clampi(int(bd.get("storeys", cfg.zr_e_kit_storeys.x)), cfg.zr_e_kit_storeys.x, cfg.zr_e_kit_storeys.y)
			var hgt: float = float(st) * kit.storey_h
			var g: String = NetrunKitPlan.G_FACADE
			var wall: NetrunKitPiece = pick(idx.find_loose({"kind": "facade", "stem": stem("wall"), "type": typ, "age": age},
				["age", "type"]), ent, "wall")
			if wall == null:
				continue
			put(wall, Rect2(x0, -hgt, cw, hgt), g, ent)
			var mat: String = idx.tag(wall, "material")
			var pier: NetrunKitPiece = pick(idx.find({"kind": "facade", "stem": stem("pier"), "material": mat}), ent, "pier")
			if pier != null:
				put(pier, Rect2(x0, -hgt, pier.size.x, hgt), g, ent + "/pier_l")
				put(pier, Rect2(x0 + cw - pier.size.x, -hgt, pier.size.x, hgt), g, ent + "/pier_r")
			var slab: NetrunKitPiece = pick(idx.find({"kind": "facade", "stem": stem("slab"), "material": mat}), ent, "slab")
			if slab != null:
				for s2 in range(1, st):
					put(slab, Rect2(x0, -float(s2) * kit.storey_h - slab.size.y * 0.5, cw, slab.size.y), g, "%s/slab%d" % [ent, s2])
			var crown: NetrunKitPiece = pick(idx.find({"kind": "facade", "role": "roof_crown", "material": mat}), ent, "crown")
			if crown == null:
				crown = pick(idx.find({"kind": "facade", "stem": stem("coping"), "material": mat}), ent, "coping")
			var roof_y: float = -hgt
			if crown != null:
				put(crown, Rect2(x0, -hgt - crown.size.y, cw, crown.size.y), g, ent + "/crown")
				roof_y -= crown.size.y
			_clutter(ent, typ, age, x0, roof_y)
			_signs(ent, typ, age, x0, st)
			var retail: String = "True" if bool(bd.get("retail_ground", false)) else "False"
			var gf: NetrunKitPiece = null
			if retail == "True":
				gf = pick(idx.find_loose({"kind": "facade", "role": "ground_floor", "type": typ, "retail_ground": retail}, ["type"]),
					ent, "ground")
			if gf != null:
				put(gf, Rect2(x0, -kit.storey_h, cw, kit.storey_h), g, ent + "/ground", {"glow_k": cfg.zr_e_kit_glow_win_k})
			_lit(ent, typ, x0, 1 if gf != null else 0, st)
			var sh: NetrunKitPiece = pick(idx.find({"kind": "facade", "role": "shade"}), ent, "shade")
			if sh != null:
				put(sh, Rect2(x0, -hgt, cw, hgt), g, ent + "/shade")

	## A building's roof clutter (role roof_clutter, by its type and age): up to zr_e_kit_clutter_max pieces along the roof
	## line at `roof_y`, each on its base slot, seated by the draw.
	func _clutter(ent: String, typ: String, age: float, x0: float, roof_y: float) -> void:
		var pool: Array[NetrunKitPiece] = idx.find_loose({"kind": "facade", "role": "roof_clutter", "type": typ, "age": age},
			["age", "type"])
		if pool.is_empty():
			return
		var n: int = int(u(ent, "clutter/n") * float(cfg.zr_e_kit_clutter_max + 1))
		var cw: float = kit.col_w
		for i in n:
			var ce: String = "%s/clutter%d" % [ent, i]
			var p: NetrunKitPiece = NetrunKitIndex.choose(pool, u(ce, "piece"))
			if p.size.x >= cw:
				continue
			var x: float = x0 + (cw - p.size.x) * (float(i) + u(ce, "x")) / float(maxi(n, 1))
			var by: float = float((p.slots["base"] as Array)[1]) if p.slots.has("base") else p.size.y
			put(p, Rect2(x, roof_y - by, p.size.x, p.size.y), NetrunKitPlan.G_FACADE, ce)

	## A building's signs and boards: for each seat of zr_e_kit_detail_seats (a kit tags.detail -> fascia, blade or high),
	## the kit's pieces of that detail for its type and age, seated by the draw under the seat's share (zr_e_kit_detail_share):
	## a fascia over the ground floor, a blade at a side from the first floor, a high board on the top storey.
	func _signs(ent: String, typ: String, age: float, x0: float, st: int) -> void:
		var seats: Dictionary = cfg.zr_e_kit_detail_seats
		var keys: Array = seats.keys()
		keys.sort()
		var cw: float = kit.col_w
		var sh: float = kit.storey_h
		for d: String in keys:
			var seat: String = String(seats[d])
			var se: String = "%s/%s" % [ent, d]
			if u(se, "on") >= float(cfg.zr_e_kit_detail_share.get(seat, 0.0)):
				continue
			var p: NetrunKitPiece = pick(idx.find({"kind": "facade", "detail": d, "type": typ, "age": age}), se, "piece")
			if p == null or p.size.x > cw:
				continue
			var r := Rect2()
			match seat:
				"fascia":
					r = Rect2(x0 + (cw - p.size.x) * 0.5, -sh - p.size.y * 0.5, p.size.x, p.size.y)
				"blade":
					if st < 2:
						continue
					var right: bool = u(se, "side") < 0.5
					r = Rect2(x0 + cw - p.size.x if right else x0, -sh * 2.0 + (sh * 2.0 - p.size.y) * 0.5, p.size.x, p.size.y)
				"high":
					if st < 3:
						continue
					r = Rect2(x0 + (cw - p.size.x) * 0.5, -float(st) * sh + (sh - p.size.y) * 0.5, p.size.x, p.size.y)
				_:
					continue
			put(p, r, NetrunKitPlan.G_FACADE, se, {"glow_k": cfg.zr_e_kit_glow_piece_k})

	## A building's lit elements from storey `s0` to `st`: the kit's lit / unlit pieces for type `typ`; a narrow one as bay
	## windows, a wide one as a band per storey; each lit by its draw under zr_e_stage_win_lit.
	func _lit(ent: String, typ: String, x0: float, s0: int, st: int) -> void:
		var lit: Array[NetrunKitPiece] = idx.find({"kind": "facade", "type": typ, "lit": "True"})
		var dark: Array[NetrunKitPiece] = idx.find({"kind": "facade", "type": typ, "lit": "False"})
		var narrow := func(q: NetrunKitPiece) -> bool: return q.size.x < kit.col_w * NetrunKitPlan.BAND_K
		if lit.is_empty() or dark.is_empty() or not narrow.call(lit[0]):
			# k6: no bay windows for the type (an office ribbon, a glass tower): the kit's narrow lit pieces, as its proof does
			lit.assign(idx.find({"kind": "facade", "lit": "True"}).filter(narrow))
			dark.assign(idx.find({"kind": "facade", "lit": "False"}).filter(narrow))
		if lit.is_empty() or dark.is_empty():
			return
		var cw: float = kit.col_w
		var band: bool = lit[0].size.x >= cw * NetrunKitPlan.BAND_K
		var bays: int = 1 if band else maxi(int(cw / (lit[0].size.x * NetrunKitPlan.BAY_K)), 1)
		var pitch: float = cw / float(bays)
		var rows: int = 1 if band else maxi(cfg.zr_e_kit_win_rows, 1)
		for s in range(s0, st):
			for row in rows:
				for b in bays:
					var we: String = "%s/w%d.%d.%d" % [ent, s, row, b]
					var on: bool = u(we, "lit") < cfg.zr_e_stage_win_lit
					var p: NetrunKitPiece = pick(lit if on else dark, we, "piece")
					var sill: float = kit.storey_h * (NetrunKitPlan.SILL_K if rows == 1 else lerpf(NetrunKitPlan.SILL_LO_K,
						NetrunKitPlan.SILL_HI_K, float(row) / float(rows - 1)))
					var wy: float = -float(s) * kit.storey_h - sill - p.size.y
					var w: float = cw if band else p.size.x
					var r := Rect2(x0 + pitch * (float(b) + 0.5) - w * 0.5, wy, w, p.size.y)
					put(p, r, NetrunKitPlan.G_FACADE, we, {"glow_k": cfg.zr_e_kit_glow_win_k * lerpf(0.6, 1.2, u(we, "glow"))})

	# ------------------------------------------------------------ the section (PG8a)

	## The section from the run's PG8a plan: the street and the grade course; its ground bands (fill, water table, rock) as
	## the kit's strata of that pg8a_kind at their depths (the deeper over the shallower, its ragged top per slots.top and
	## nominal_h); its volumes (utility, sewer, storm, basement, service corridor, metro, tunnel, data vault) as the kit's
	## runs of that pg8a_kind and pg8a_form at their stretch along the street and their depth, cut round the rooms; a kind
	## the kit has no piece for is not drawn. Cross-section pockets of the plan's kinds in the room rows' empty stretches.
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
		# the street at the facades' feet over the grade line, then the grade course under it
		var sp: NetrunKitPiece = pick(idx.find({"kind": "cut", "role": "street"}), "street", "piece")
		var y: float = 0.0
		if sp != null:
			put(sp, Rect2(xa, -sp.size.y, xb - xa, sp.size.y), NetrunKitPlan.G_STRATUM, "street")
		var pv: NetrunKitPiece = pick(idx.find({"kind": "stratum", "role": "grade"}), "paving", "piece")
		if pv != null:
			_stratum(pv, Rect2(xa, y, xb - xa, pv.size.y), "stratum/paving", 0)
			y += pv.size.y
		var bands: Array[Dictionary] = []
		for s2: Dictionary in strata:
			if bool(s2.get("band", false)):
				bands.append(s2)
		bands.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return float(a["z0"]) < float(b["z0"]) or (float(a["z0"]) == float(b["z0"]) and String(a["id"]) < String(b["id"])))
		if bands.is_empty():
			bands.append({"id": "ground", "kind": "fill", "z0": 0.0})  # no plan: the kit's generic fill to the bottom
		# k7: each band its own thickness (z0..z1; the last to the bottom), the ground between two bands the kit's soil
		# (pg8a_kind fill, role soil: PG8a has no soil band)
		for i in bands.size():
			var bk: String = String(bands[i]["kind"])
			var y0: float = maxf(_px(0.0, -float(bands[i]["z0"]) * kz).y, y)
			var next_y: float = bottom if i == bands.size() - 1 else maxf(_px(0.0, -float(bands[i + 1]["z0"]) * kz).y, y0)
			var be: String = "stratum/" + String(bands[i]["id"])
			var bp: Array[NetrunKitPiece] = idx.find({"kind": "stratum", "pg8a_kind": bk}, {"role": "grade"})
			var hard: Array = bp.filter(func(q: NetrunKitPiece) -> bool: return idx.tag(q, "role") != "soil")
			if not hard.is_empty():
				bp.assign(hard)
			var p: NetrunKitPiece = pick(bp, be, "piece")
			var own: float = next_y if i == bands.size() - 1 else minf(maxf(_px(0.0, -float(bands[i].get("z1", bands[i]["z0"])) * kz).y,
				y0 + (p.nominal_h if p != null and p.nominal_h > 0.0 else 0.0)), next_y)
			if p != null and own > y0:
				_stratum(p, Rect2(xa, y0, xb - xa, own - y0), be, i * 2 + 1)
			if next_y > own + 1.0:
				var soil: NetrunKitPiece = pick(idx.find({"kind": "stratum", "role": "soil"}), be + "/soil", "piece")
				if soil != null:
					_stratum(soil, Rect2(xa, own, xb - xa, next_y - own), be + "/soil", i * 2 + 2)
		var gl: NetrunKitPiece = pick(idx.find({"kind": "cut", "role": "grade_line"}), "grade", "piece")
		if gl != null:
			put(gl, Rect2(xa, -gl.size.y * 0.5, xb - xa, gl.size.y), NetrunKitPlan.G_STRATUM, "grade")
		# the volumes, by kind then id (ties by content id), cut round the room shells and each other
		var vols: Array[Dictionary] = []
		var kinds_here: Dictionary = {}
		for s3: Dictionary in strata:
			if not bool(s3.get("band", false)):
				vols.append(s3)
				kinds_here[String(s3["kind"])] = true
		vols.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return String(a["kind"]) < String(b["kind"]) or (String(a["kind"]) == String(b["kind"]) and String(a["id"]) < String(b["id"])))
		var avoid: Array[Rect2] = shells()
		for v: Dictionary in vols:
			var r0: Vector2 = _px(gx0 + float(v["x0"]) * kx, -float(v["z0"]) * kz)
			var r1: Vector2 = _px(gx0 + float(v["x1"]) * kx, -float(v["z1"]) * kz)
			var vr := Rect2(r0, r1 - r0).abs()
			if vr.position.y < y:
				vr = Rect2(vr.position.x, y, vr.size.x, maxf(vr.end.y - y, 0.0))
			vol_px.append({"kind": String(v["kind"]), "form": String(v.get("form", "")), "rect": vr})
			_volume(v, vr, avoid)
		_fill(avoid, xa, xb, kinds_here)

	## A stratum band `r` (its piece scaled so its nominal height is the band's; its ragged top above the band's top).
	func _stratum(p: NetrunKitPiece, r: Rect2, ent: String, order: int) -> void:
		var nh: float = p.nominal_h if p.nominal_h > 0.0 else p.size.y
		var top: float = float((p.slots["top"] as Array)[1]) if p.slots.has("top") else 0.0
		var k: float = r.size.y / maxf(nh, 1.0)
		put(p, Rect2(r.position.x, r.position.y - top * k, r.size.x, maxf(p.size.y * k, r.size.y + top * k)),
			NetrunKitPlan.G_STRATUM, ent, {"order": order})

	## The plan's volume `v` over `vr`: the kit's pieces of its pg8a_kind and form (no cross sections), as a capped run (l,
	## m and r parts of one finish, form and height, each part's family its variants; of the building's age over it when one is: the one whose height is nearest the
	## volume's, at its own height, centred in the volume) or as width pieces (tags.width by the span, no role; their
	## finish by the age); each free part its own run, held so no two overlap.
	func _volume(v: Dictionary, vr: Rect2, avoid: Array[Rect2]) -> void:
		var vk: String = String(v["kind"])
		var ent: String = "vol/" + String(v["id"])
		var cands: Array[NetrunKitPiece] = idx.find({"kind": "feature", "pg8a_kind": vk, "pg8a_form": String(v.get("form", ""))},
			{"view": "cross_section"})
		if cands.is_empty():
			cands = idx.find({"kind": "feature", "pg8a_kind": vk}, {"view": "cross_section"})
		# a run: the l, m and r pieces (kit families group a part's variants) of one finish, form and height
		var fams: Dictionary = {}
		var widths: Array[NetrunKitPiece] = []
		for p in cands:
			if p.part == "l" or p.part == "m" or p.part == "r":
				var key: String = "%s|%s|%d" % [idx.tag(p, "finish"), ",".join(idx.tag_values(p, "pg8a_form")), int(p.size.y)]
				if not fams.has(key):
					var arr: Array[NetrunKitPiece] = []
					fams[key] = arr
				(fams[key] as Array[NetrunKitPiece]).append(p)
			elif idx.tag(p, "width") != "" and idx.tag(p, "role") == "":
				widths.append(p)
		var runs: Array[String] = []
		for f in NetrunKitIndex.names(fams):
			var parts: Dictionary = {}
			for p2: NetrunKitPiece in fams[f]:
				parts[p2.part] = true
			if parts.has("l") and parts.has("m") and parts.has("r"):
				runs.append(f)
		var age: float = float(bld_at(vr.get_center().x).get("age", 0.5))
		if not runs.is_empty():
			_capped(runs, fams, vr, avoid, ent, age, vk, String(v.get("form", "")))
			return
		if widths.is_empty():
			return
		# k6 (the kit proof fills the free cells): a tall width volume (a basement) goes row by row through the room rows'
		# free cells, the rest of it as one band
		var bands: Array[Rect2] = []
		var wt: float = cfg.zr_e_stage_cell_wall_m
		for row: int in [-1, -2]:
			var rs: Vector2 = NetrunSectionLayout.row_span(cfg, row)
			var ry0: float = maxf(_px(0.0, rs.y + wt).y, vr.position.y)
			var ry1: float = minf(_px(0.0, rs.x - wt).y, vr.end.y)
			if ry1 - ry0 > kit.band_h * NetrunKitPlan.MIN_SPAN_K:
				bands.append(Rect2(vr.position.x, ry0, vr.size.x, ry1 - ry0))
		if bands.is_empty():
			bands.append(vr)
		var cells: Array[Rect2] = []
		for bd in bands:
			cells.append_array(free_parts(bd, NetrunKitPlan.G_FEATURE, avoid))
		for part2 in cells:
			var pe2: String = "%s/%d" % [ent, int(round(part2.position.x))]
			var x: float = part2.position.x
			while x < part2.end.x - kit.col_w * NetrunKitPlan.MIN_SPAN_K:
				var wc: String = NetrunKitPlan.width_for((part2.end.x - x) / kit.col_w)
				var pool: Array[NetrunKitPiece] = []
				for p3 in widths:
					if idx.tag(p3, "width") == wc and idx.age_ok(p3, age):
						pool.append(p3)
				if pool.is_empty():
					for p4 in widths:
						if idx.tag(p4, "width") == wc:
							pool.append(p4)
				var we: String = "%s/%d" % [pe2, int(round(x))]
				var p5: NetrunKitPiece = pick(pool, we, "piece")
				if p5 == null:
					break
				var w: float = minf(p5.size.x, part2.end.x - x)
				put(p5, Rect2(x, part2.position.y, w, minf(p5.size.y, part2.size.y)), NetrunKitPlan.G_FEATURE, we)
				x += w
			hold(NetrunKitPlan.G_FEATURE, part2)

	## The capped runs of a volume (see _volume); a run the room rows would hide (under zr_e_kit_run_seen_k of it free)
	## drops to its own course under them, the deeper runs stacked in plan order.
	func _capped(runs: Array[String], fams: Dictionary, vr: Rect2, avoid: Array[Rect2], ent: String, age: float, vk: String,
			form: String) -> void:
		var aged: Array[String] = []
		for f2 in runs:
			if idx.age_ok(_part(fams[f2], "m"), age):
				aged.append(f2)
		if not aged.is_empty():
			runs = aged
		var best: float = INF
		var near: Array[String] = []
		for f3 in runs:
			var d: float = absf(_part(fams[f3], "m").size.y - vr.size.y)
			if d < best - 0.5:
				best = d
				near.clear()
				near.append(f3)
			elif d < best + 0.5:
				near.append(f3)
		var fam: Array[NetrunKitPiece] = fams[near[clampi(int(u(ent, "family") * float(near.size())), 0, near.size() - 1)]]
		var h: float = _part(fam, "m").size.y
		var rr := Rect2(vr.position.x, maxf(vr.get_center().y - h * 0.5, vr.position.y), vr.size.x, h)
		var parts: Array[Rect2] = free_parts(rr, NetrunKitPlan.G_FEATURE, avoid)
		var seen: float = 0.0
		for p0 in parts:
			seen += p0.size.x
		if seen < rr.size.x * cfg.zr_e_kit_run_seen_k:
			# the room rows would hide it: the run drops to its own course under them (E7: the metro under the rooms)
			if deep_y < 0.0:
				deep_y = 0.0
				for sh in avoid:
					deep_y = maxf(deep_y, sh.end.y)
				deep_y += NetrunKitPlan.CUT_PX
			rr.position.y = deep_y
			parts = free_parts(rr, NetrunKitPlan.G_FEATURE, avoid)
			deep_y += h + NetrunKitPlan.CUT_PX
		for part in parts:
			var pe: String = "%s/%d" % [ent, int(round(part.position.x))]
			_run(fam, part, pe)
			hold(NetrunKitPlan.G_FEATURE, part)
			if cfg.zr_e_kit_dress_kinds.has(vk):
				_course_dress(vk, part, pe)
			if vk == String(Underground.K_METRO):
				_metro_dress(form, part, pe)

	## A run `r` of kind `vk` dressed with the kit's props (by role): a pipe along its crown, a lamp string under it,
	## puddles, crates and drums on its floor (seeded per slot), and a sewer's or storm drain's water line (the kit's water
	## stratum as a thin strip, zr_e_kit_water_px) along its floor.
	func _course_dress(vk: String, r: Rect2, ent: String) -> void:
		var g: String = NetrunKitPlan.G_DRESS
		var floor_y: float = r.end.y - r.size.y * cfg.zr_e_kit_course_floor_k
		# k9: only a pipe that runs along (tile h): a riser (tile v) stretched along the crown was the teal block over the
		# courses (the k8 judge's "haze" with hard edges)
		var pipes: Array[NetrunKitPiece] = idx.find({"kind": "prop", "role": "pipe", "part": "m"})
		pipes.assign(pipes.filter(func(q: NetrunKitPiece) -> bool: return q.tile == "h"))
		var pipe: NetrunKitPiece = pick(pipes, ent, "pipe")
		if pipe != null:
			put(pipe, Rect2(r.position.x, r.position.y + r.size.y * cfg.zr_e_kit_course_crown_k, r.size.x, pipe.size.y), g, ent + "/pipe")
		var ls: NetrunKitPiece = pick(idx.find({"kind": "prop", "role": "lamp", "part": "m"}), ent, "lamps")
		if ls != null:
			put(ls, Rect2(r.position.x, r.position.y + r.size.y * cfg.zr_e_kit_course_crown_k * 2.0 + ls.size.y, r.size.x, ls.size.y), g,
				ent + "/lamps")
		if vk == String(Underground.K_SEWER) or vk == String(Underground.K_STORM):
			var wl: NetrunKitPiece = pick(idx.find({"kind": "stratum", "material": "water"}), ent, "water")
			if wl != null:
				put(wl, Rect2(r.position.x, floor_y - cfg.zr_e_kit_water_px, r.size.x, cfg.zr_e_kit_water_px), g, ent + "/water")
		var props: Array[NetrunKitPiece] = []
		for role: String in cfg.zr_e_kit_floor_props:
			props.append_array(idx.find({"kind": "prop", "role": role}, {"part": "m"}))
		var x: float = r.position.x + kit.col_w * 0.2
		while x < r.end.x - kit.col_w * 0.2 and not props.is_empty():
			var pe: String = "%s/prop/%d" % [ent, int(round(x))]
			if u(pe, "on") < cfg.zr_e_kit_prop_share:
				var pr: NetrunKitPiece = pick(props, pe, "piece")
				if x + pr.size.x < r.end.x:
					put(pr, Rect2(x, floor_y - pr.size.y, pr.size.x, pr.size.y), g, pe)
			x += kit.col_w * lerpf(0.25, 0.7, u(pe, "gap"))

	## The piece of `fam` with run part `part` (its variant by the draw `ent`/`slot`; the first without one; null none).
	func _part(fam: Array[NetrunKitPiece], part: String, ent: String = "", slot: String = "") -> NetrunKitPiece:
		var hits: Array[NetrunKitPiece] = []
		for p in fam:
			if p.part == part:
				hits.append(p)
		if hits.is_empty():
			return null
		return NetrunKitIndex.choose(hits, u(ent, slot) if ent != "" else 0.0)

	## A capped run over `r`: its family's left cap, its mid tiled along, its right cap (variants by the draw per part).
	func _run(fam: Array[NetrunKitPiece], r: Rect2, ent: String) -> void:
		var l: NetrunKitPiece = _part(fam, "l", ent, "l")
		var m: NetrunKitPiece = _part(fam, "m", ent, "m")
		var rr: NetrunKitPiece = _part(fam, "r", ent, "r")
		var g: String = NetrunKitPlan.G_FEATURE
		var ex: Dictionary = {"glow_k": cfg.zr_e_kit_run_glow_k}  # k8: a run's light pool is scenery (the kit proof: off)
		if r.size.x > l.size.x + rr.size.x:
			put(l, Rect2(r.position.x, r.position.y, l.size.x, r.size.y), g, ent + "/l", ex)
			put(m, Rect2(r.position.x + l.size.x, r.position.y, r.size.x - l.size.x - rr.size.x, r.size.y), g, ent + "/m", ex)
			put(rr, Rect2(r.end.x - rr.size.x, r.position.y, rr.size.x, r.size.y), g, ent + "/r", ex)
		else:
			put(m, r, g, ent + "/m", ex)

	## The plan's metro run `r` dressed by its form: a station's platform along its floor, its columns, its sign and figures
	## on the platform (zr_e_kit_figure_share of the slots); lit cars on the floor (zr_e_kit_car_share of the car slots);
	## seeded per slot.
	func _metro_dress(form: String, r: Rect2, ent: String) -> void:
		var mk: String = String(Underground.K_METRO)
		var g: String = NetrunKitPlan.G_DRESS
		if form == "station":
			var floor_y: float = r.end.y
			var pl: NetrunKitPiece = pick(idx.find({"kind": "feature", "stem": stem("platform"), "pg8a_kind": mk}), ent, "platform")
			if pl != null:
				put(pl, Rect2(r.position.x, r.end.y - pl.size.y, r.size.x, pl.size.y), g, ent + "/platform")
				floor_y = r.end.y - pl.size.y
			var col: NetrunKitPiece = pick(idx.find({"kind": "feature", "stem": stem("column"), "pg8a_kind": mk}), ent, "column")
			if col != null:
				var cx: float = r.position.x + kit.col_w * 0.5
				while cx + col.size.x < r.end.x:
					put(col, Rect2(cx, floor_y - col.size.y, col.size.x, col.size.y), g, "%s/col/%d" % [ent, int(round(cx))])
					cx += kit.col_w
			var sg: NetrunKitPiece = pick(idx.find({"kind": "feature", "stem": stem("metro_sign"), "pg8a_kind": mk}), ent, "sign")
			if sg != null and sg.size.x < r.size.x:
				put(sg, Rect2(r.get_center().x - sg.size.x * 0.5, r.position.y + sg.size.y, sg.size.x, sg.size.y), g, ent + "/sign")
			var figs: Array[NetrunKitPiece] = idx.find({"pg8a_kind": mk, "role": "figure"})
			var fx: float = r.position.x + kit.col_w * 0.3
			while fx + kit.col_w * 0.3 < r.end.x and not figs.is_empty():
				var fe: String = "%s/fig/%d" % [ent, int(round(fx))]
				if u(fe, "on") < cfg.zr_e_kit_figure_share:
					var fp: NetrunKitPiece = pick(figs, fe, "piece")
					put(fp, Rect2(fx, floor_y - fp.size.y, fp.size.x, fp.size.y), g, fe)
				fx += kit.col_w * lerpf(0.3, 0.8, u(fe, "gap"))
		var cars: Array[NetrunKitPiece] = idx.find({"kind": "feature", "pg8a_kind": mk, "light": "train_interior"})
		if cars.is_empty():
			return
		var cw: float = cars[0].size.x
		var x: float = r.position.x + cw * NetrunKitPlan.CAR_LEAD_K
		while x + cw < r.end.x:
			var ce: String = "%s/car/%d" % [ent, int(round(x))]
			if u(ce, "on") < cfg.zr_e_kit_car_share:
				var car: NetrunKitPiece = pick(cars, ce, "piece")
				put(car, Rect2(x, r.end.y - car.size.y, car.size.x, car.size.y), g, ce)
			x += cw * NetrunKitPlan.CAR_PITCH_K

	## Pockets of the kit's cross-section pieces (view cross_section) of the plan's kinds (all kinds when none match) at
	## their own size in the room rows' stretches (xa..xb) no volume or room holds.
	func _fill(avoid: Array[Rect2], xa: float, xb: float, kinds_here: Dictionary) -> void:
		var fill: Array[NetrunKitPiece] = []
		for p in idx.find({"kind": "feature"}):
			if not kinds_here.has(idx.tag(p, "pg8a_kind")):
				continue  # KIT_SPEC rule 5: only the kinds this run's PG8a plan has
			if idx.tag(p, "view") == "cross_section" or cfg.zr_e_kit_fill_roles.has(idx.tag(p, "role")):
				fill.append(p)
		if fill.is_empty():
			return
		var wt: float = cfg.zr_e_stage_cell_wall_m
		for row: int in [-1, -2]:
			var sp: Vector2 = NetrunSectionLayout.row_span(cfg, row)
			var y0: float = _px(0.0, sp.y + wt).y
			var y1: float = _px(0.0, sp.x - wt).y
			var band := Rect2(xa, y0, xb - xa, y1 - y0)
			for part in free_parts(band, NetrunKitPlan.G_FEATURE, avoid):
				var x: float = part.position.x
				while x < part.end.x:
					var ent: String = "fill/%d/%d" % [row, int(round(x))]
					var p2: NetrunKitPiece = pick(fill, ent, "piece")
					if p2.size.x > part.end.x - x:
						var fit: Array[NetrunKitPiece] = []
						for q in fill:
							if q.size.x * minf(1.0, part.size.y / maxf(q.size.y, 1.0)) <= part.end.x - x:
								fit.append(q)
						if fit.is_empty():
							break
						p2 = pick(fit, ent, "fit")
					var hh: float = minf(p2.size.y, part.size.y)
					var w: float = p2.size.x * hh / maxf(p2.size.y, 1.0)
					if x + w > part.end.x:
						break
					if u(ent, "ground") >= cfg.zr_e_kit_ground_share:
						var fy: float = part.end.y - hh  # on the cell's floor
						# k8 (the kit proof): a second row over it where the cell has the height
						var room_up: float = fy - part.position.y
						if u(ent, "row2") < cfg.zr_e_kit_fill_row2_k:
							var over: Array[NetrunKitPiece] = []
							for q in fill:
								if q.size.y <= room_up and q.size.x <= w:
									over.append(q)
							var q2: NetrunKitPiece = pick(over, ent + "/row2", "piece")
							if q2 != null:
								put(q2, Rect2(x + (w - q2.size.x) * u(ent, "row2/x"), fy - q2.size.y, q2.size.x, q2.size.y),
									NetrunKitPlan.G_FILL, ent + "/row2")
						put(p2, Rect2(x, fy, w, hh), NetrunKitPlan.G_FILL, ent)
					x += w + kit.col_w * lerpf(0.05, 0.5, u(ent, "gap"))

	# ------------------------------------------------------------ stairs and rooms

	## The light state of room `id` (side when the view gave none).
	func state_of(id: int) -> String:
		var lt: Dictionary = (ctx.get("light", {}) as Dictionary).get(id, {})
		return String(lt.get("state", NetrunKitPlan.LIGHT_SIDE))

	## A stair core for each link between open rooms of neighbouring columns (the column line, floor to floor and a head
	## over the upper one): the kit's stair core of each zone (role stair_core) above and under grade, its glow tinted by
	## the route state of its brighter end (zr_e_kit_route_cols, zr_e_kit_glow_k).
	func _stairs() -> void:
		var cells: Dictionary = lay.get("cells", {})
		var boxes: Dictionary = lay.get("boxes", {})
		var open_ids: Array = ctx.get("open_ids", [])
		for ln: Array in ctx.get("links", []):
			var a: int = int(ln[0])
			var b: int = int(ln[1])
			if not cells.has(a) or not cells.has(b) or not open_ids.has(a) or not open_ids.has(b):
				continue
			var ca: Vector2i = cells[a]
			var cb: Vector2i = cells[b]
			var dx: int = absi(ca.x - cb.x)
			if dx > 1:
				continue
			var ent: String = "stair/%d-%d" % [a, b]
			var sa: String = state_of(a)
			var sb: String = state_of(b)
			var st: String = sa if NetrunKitPlan.LIGHT_RANK.find(sa) >= NetrunKitPlan.LIGHT_RANK.find(sb) else sb
			var xm: float = NetrunSectionLayout.col_x(cfg, int(lay.get("cols", 1)), mini(ca.x, cb.x)) + cfg.zr_e_stage_col_m * 0.5
			var ex: Dictionary = {"light_state": st, "glow_k": float(cfg.zr_e_kit_glow_k.get(st, 0.0)),
				"glow_col": cfg.zr_e_kit_route_cols.get(st, Color.WHITE)}
			_doors(a, b, xm, ent, ex)
			if dx == 0:
				_lift(a, b, xm, ent, ex)
				continue
			var ya: float = float((boxes[a] as Dictionary)["base"])
			var yb: float = float((boxes[b] as Dictionary)["base"])
			var top: Vector2 = _px(xm, maxf(ya, yb) + cfg.zr_e_stage_room_m.y * NetrunSectionLayout.SHAFT_HEAD_K)
			var bot: Vector2 = _px(xm, minf(ya, yb))
			var extra: Dictionary = {"light_state": st, "glow_k": float(cfg.zr_e_kit_glow_k.get(st, 0.0)),
				"glow_col": cfg.zr_e_kit_route_cols.get(st, Color.WHITE)}
			for zone: String in ["above", "below"]:
				var y0: float = top.y if zone == "above" else maxf(top.y, 0.0)
				var y1: float = minf(bot.y, 0.0) if zone == "above" else bot.y
				if y1 <= y0:
					continue
				var core: NetrunKitPiece = pick(idx.find({"kind": "stair", "role": "stair_core", "zone": zone}), ent, "core/" + zone)
				if core != null:
					put(core, Rect2(top.x - core.size.x * 0.5, y0, core.size.x, y1 - y0), NetrunKitPlan.G_STAIR, ent + "/" + zone, extra)

	## The link doors (role link_door, by the zone) at each room's end toward the shaft at street x `xm_m` (m), on its floor.
	func _doors(a: int, b: int, xm_m: float, ent: String, ex: Dictionary) -> void:
		var xs: float = _px(xm_m, 0.0).x
		for id: int in [a, b]:
			var rm: Dictionary = rooms.get(id, {})
			if rm.is_empty():
				continue
			var r: Rect2 = rm["rect"]
			var door: NetrunKitPiece = pick(idx.find({"kind": "cut", "role": "link_door", "zone": "above" if bool(rm["up"]) else "below"}),
				"%s/door%d" % [ent, id], "piece")
			if door == null:
				continue
			var x: float = r.end.x - door.size.x * 0.5 if xs >= r.get_center().x else r.position.x - door.size.x * 0.5
			put(door, Rect2(x, r.end.y - door.size.y, door.size.x, door.size.y), NetrunKitPlan.G_STAIR, "%s/door%d" % [ent, id], ex)

	## A lift (role lift_shaft, its cab, role lift_cab, on the lower room's floor) for a link between rooms of one column, in
	## the shaft at street x `xm_m` (m), from the upper room's ceiling to the lower one's floor.
	func _lift(a: int, b: int, xm_m: float, ent: String, ex: Dictionary) -> void:
		if not rooms.has(a) or not rooms.has(b):
			return
		var ra: Rect2 = (rooms[a] as Dictionary)["rect"]
		var rb: Rect2 = (rooms[b] as Dictionary)["rect"]
		var y0: float = minf(ra.position.y, rb.position.y)
		var y1: float = maxf(ra.end.y, rb.end.y)
		var x: float = _px(xm_m, 0.0).x
		var sh: NetrunKitPiece = pick(idx.find({"kind": "stair", "role": "lift_shaft"}), ent, "lift")
		if sh == null:
			return
		put(sh, Rect2(x - sh.size.x * 0.5, y0, sh.size.x, y1 - y0), NetrunKitPlan.G_STAIR, ent + "/lift", ex)
		var cab: NetrunKitPiece = pick(idx.find({"kind": "stair", "role": "lift_cab"}), ent, "cab")
		if cab != null:
			put(cab, Rect2(x - cab.size.x * 0.5, y1 - cab.size.y, cab.size.x, cab.size.y), NetrunKitPlan.G_STAIR, ent + "/cab", ex)

	## The plan volume room rect `r` overlaps most ({} none).
	func _host_vol(r: Rect2) -> Dictionary:
		var best: float = 0.0
		var hit: Dictionary = {}
		for v: Dictionary in vol_px:
			var o: Rect2 = r.intersection(v["rect"])
			var a: float = o.get_area() if o.has_area() else 0.0
			if a > best + 0.01:
				best = a
				hit = v
		return hit

	## The PG8a kinds of the plan volumes room rect `r` overlaps, most overlap first (ties by kind).
	func _hosts(r: Rect2) -> Array[String]:
		var area: Dictionary = {}
		for v: Dictionary in vol_px:
			var o: Rect2 = r.intersection(v["rect"])
			if o.has_area():
				area[String(v["kind"])] = float(area.get(String(v["kind"]), 0.0)) + o.get_area()
		var out_h: Array[String] = []
		for k: String in area:
			out_h.append(k)
		out_h.sort_custom(func(a: String, b: String) -> bool:
			return float(area[a]) > float(area[b]) or (float(area[a]) == float(area[b]) and a < b))
		return out_h

	## The cut pieces (`want` plus kind cut) for room rect `r`: the ones whose tags.arch is its host volume's kind or form
	## (a sewer's or an undercity tunnel's arch) when the kit has them, else the ones with no arch.
	func _cuts(want: Dictionary, avoid: Dictionary, r: Rect2, up: bool) -> Array[NetrunKitPiece]:
		var w: Dictionary = want.duplicate()
		w["kind"] = "cut"
		if not up:
			var hv: Dictionary = _host_vol(r)
			for a: String in [String(hv.get("kind", "")), String(hv.get("form", ""))]:
				if a == "":
					continue
				w["arch"] = a
				var hits: Array[NetrunKitPiece] = idx.find(w, avoid)
				if not hits.is_empty():
					return hits
		w["arch"] = ""
		return idx.find(w, avoid)

	## A room piece of `cands`: its family (a room kind and width) by the draw, then the family's variant whose tags.host is
	## the first of `hosts` it has (the PG8a kinds it stands in, most overlap first, or above), else the family's utility
	## variant, else its lowest variant not hosted in the metro (a metro room only where PG8a has a metro volume).
	func _hosted(cands: Array[NetrunKitPiece], ent: String, hosts: Array[String]) -> NetrunKitPiece:
		if cands.is_empty():
			return null
		var fams: Dictionary = idx.families(cands)
		var names: Array[String] = NetrunKitIndex.names(fams)
		var fam: Array[NetrunKitPiece] = fams[names[clampi(int(u(ent, "room/family") * float(names.size())), 0, names.size() - 1)]]
		for h in hosts:
			var hits: Array[NetrunKitPiece] = []
			for p in fam:
				if idx.tag(p, "host") == h:
					hits.append(p)
			if not hits.is_empty():
				return NetrunKitIndex.choose(hits, u(ent, "room/finish"))  # its finish (plain, panel, brick, tile) by the draw
		# no host matched: the family's utility variant (S8: under the road is utility where no rail runs), else its lowest
		# variant not hosted in the metro (a metro look only over a real metro volume: PG8a's, from metro_lots > 0)
		var v0: NetrunKitPiece = null  # the lowest non-metro variant
		var vu: NetrunKitPiece = null  # the lowest utility variant
		for p2 in fam:
			var h2: String = idx.tag(p2, "host")
			if h2 == String(Underground.K_METRO):
				continue
			if v0 == null or p2.variant < v0.variant:
				v0 = p2
			if h2 == String(Underground.K_UTILITY) and (vu == null or p2.variant < vu.variant):
				vu = p2
		if vu != null:
			return vu
		if v0 == null:
			return null  # a family hosted only in the metro, with no metro here: not drawn (never a made-up metro)
		return v0

	## Whether room `id` (node type `typ`, light state `state`) has someone in it: the runner in YOU; nobody in a walked or
	## cut-off room; else a node type of zr_e_kit_crew_types (real game state only: no figure at an empty post).
	func _crewed(id: int, typ: String, state: String) -> bool:
		if state == NetrunKitPlan.LIGHT_YOU:
			return true
		if state == NetrunKitPlan.LIGHT_OFF:
			return false
		return cfg.zr_e_kit_crew_types.has(typ)

	## The figure (kind prop, role figure, the room's tags.figure_pose when the kit has it) on the room piece's figure slot,
	## scaled with the room, its glow tinted by the room's light, mirrored when the slot lies in the room's right half (the
	## figures' rim light comes from the right).
	func _figure(room: NetrunKitPiece, r: Rect2, ent: String, state: String, gk: float, dim: float) -> void:
		var figs: Array[NetrunKitPiece] = idx.find_loose({"kind": "prop", "role": "figure", "pose": idx.tag(room, "figure_pose")},
			["pose"], {"pg8a_kind": "metro"})
		var f: NetrunKitPiece = pick(figs, ent + "/figure", "piece")
		if f == null:
			return
		var k := Vector2(r.size.x / maxf(room.size.x, 1.0), r.size.y / maxf(room.size.y, 1.0))
		var slot: Array = room.slots.get("figure", [room.size.x * 0.4, room.size.y * 0.9])
		var foot := Vector2(r.position.x + float(slot[0]) * k.x, r.position.y + float(slot[1]) * k.y)
		var fs: Vector2 = f.size * k.y
		var lt: Dictionary = (ctx.get("light", {}) as Dictionary).get(int(ent.trim_prefix("node/")), {})
		put(f, Rect2(foot.x - fs.x * 0.5, foot.y - fs.y, fs.x, fs.y), NetrunKitPlan.G_ROOM, ent + "/figure",
			{"light_state": state, "col": Color(dim, dim, dim, 1.0), "glow_k": gk, "glow_col": lt.get("col", Color.WHITE),
			"flip": float(slot[0]) > room.size.x * 0.5})

	## The rooms: an open room's piece (kind room with its node type in tags.node_types, else its room kind; its width
	## class when the kit has it, else stretched; its host variant by the stratum it stands in) in its light state, its glow by the state (zr_e_kit_glow_k), a walked or
	## cut-off room dimmed (zr_e_kit_off_k); its cut frame (tags.in earth under grade, facade above; an arch of its host's kind or form). A cut-off room
	## under grade the kit's closed cut (role closed); above grade the plain facade shows.
	func _rooms() -> void:
		var ids: Array = rooms.keys()
		IdSort.sort_ids(ids)
		var kinds: Dictionary = ctx.get("kinds", {})
		var types: Dictionary = ctx.get("types", {})
		for id in ids:
			var rm: Dictionary = rooms[id]
			var r: Rect2 = rm["rect"]
			var ent: String = "node/%d" % int(id)
			var up: bool = bool(rm["up"])
			if not bool(rm["open"]):
				continue  # k6: a cut-off room is not drawn (the street's earth, strata and runs show through)
			var wc: String = "tall" if bool(rm["tall"]) else NetrunKitPlan.width_for(r.size.x / kit.col_w)
			var cands: Array[NetrunKitPiece] = idx.find_loose({"kind": "room", "node_types": String(types.get(id, "")),
				"width": wc, "figure": "False"}, ["figure", "width"])
			if cands.is_empty():
				cands = idx.find_loose({"kind": "room", "room_kind": String(kinds.get(id, "")), "width": wc}, ["width", "room_kind"])
			var hosts: Array[String] = _hosts(r)
			if up:
				hosts = ["above"]
			if u(ent, "room/flavour") < cfg.zr_e_kit_room_flavour_k:
				# k6: some rooms take a kit room kind with no node type of its own that stands in the same host (cache,
				# workshop, tunnel room ...): the look varies, the card still names the node type
				var fl: Array[NetrunKitPiece] = []
				for fp in idx.find_loose({"kind": "room", "node_types": "", "width": wc}, ["width"]):
					if hosts.has(idx.tag(fp, "host")):
						fl.append(fp)
				if not fl.is_empty():
					cands = fl
			var p: NetrunKitPiece = _hosted(cands, ent, hosts)
			var state: String = state_of(int(id))
			var dim: float = cfg.zr_e_kit_off_k if state == NetrunKitPlan.LIGHT_OFF else 1.0
			var cut: NetrunKitPiece = pick(_cuts({"in": "facade" if up else "earth"}, {"role": "closed"}, r, up), ent, "cut")
			if cut != null:
				put(cut, r.grow(NetrunKitPlan.CUT_PX), NetrunKitPlan.G_CUT, ent, {"light_state": state})
			if state == NetrunKitPlan.LIGHT_SIDE:
				dim = cfg.zr_e_kit_side_k  # k8 hierarchy: the rooms ahead step back
			var gk: float = float(cfg.zr_e_kit_glow_k.get(state, 0.0))
			put(p, r, NetrunKitPlan.G_ROOM, ent, {"light_state": state, "col": Color(dim, dim, dim, 1.0), "glow_k": gk, "k": dim})
			if p != null and idx.tag(p, "figure") == "False" and _crewed(int(id), String(types.get(id, "")), state):
				_figure(p, r, ent, state, gk, dim)
