class_name NetrunKitCompose
extends RefCounted
## Netrun FASTPATH rev 2 (R1): the kit proof's composition (D:/rc_tmp/critic/alts/netrun_E/kit/src/kit_proof.py build())
## ported as RULES over the street's inputs, PURE (no Node): the same inputs and city seed give the same placements. It
## draws what kit_proof draws, in its order, through the same primitives (put / tile_h / tile_v / tile_hv, a stretched
## shade and the post rain), and returns them in the proof's recorded form (proof_layout.json: `calls` and `entries`,
## NetrunKitStage.show_entries draws them), so the E7 fixture's output is measured against the proof's record.
##
## Frame: kit px, x from the street's left edge, y down, grade at 0. Inputs (`inp`; the real run's adapter builds them,
## the golden test reads tests/fixtures/netrun/e7_street_input.json):
##   {"site_id", "street_id", "cols": int,
##    "rooms": [{"id": int, "col": int, "up": bool, "row": int (a storey over grade 0.. / a band under grade 0..),
##               "kind": kit room kind, "state": walked / current / next / ahead, "crew": bool}],
##    "links": [[from id, to id]],
##    "buildings": [{"bid", "x0", "x1" (px), "storeys": float, "material": String ("" = by type and age), "type", "age"}],
##    "under": [PG8a volumes in px: {"id", "kind" (pg8a kind), "form", "material", "role", "view", "x0", "x1", "y0",
##              "y1"}]}
## Every piece is looked up through NetrunKitIndex by the kit's fields (never by id); every choice is a seeded draw
## ArtSeed.derive(city_seed, NETRUN_KIT_STREAM, [site, street, entity, slot]). Ties: input order, which the adapter sorts
## by id.

const TAG_BACKDROP := "backdrop"
const TAG_ROOM := "room"
const TAG_UI := "ui"
## A link's state by rank: the colour of a gap's shaft is its brightest link's.
const LINK_RANK: Dictionary = {"ahead": 0, "walked": 1, "next": 2}
## The kit's width classes (tags.width) by the columns they span.
const WIDTHS: Dictionary = {"w1": 1.0, "w13": 1.3, "w2": 2.0}
## The strata a PG8a ground band draws (its kind -> the kit's stratum queries, top down; "deep" tiles to the floor).
const BAND_STACK: Dictionary = {"fill": [{"kind": "stratum", "role": "grade"}, {"kind": "stratum", "material": "fill"},
	{"kind": "stratum", "role": "soil"}], "water_table": [{"kind": "stratum", "pg8a_kind": "water_table"}],
	"rock": [{"kind": "stratum", "material": "rock", "depth": ""}]}

var inp: Dictionary
var kit: NetrunKitDef
var idx: NetrunKitIndex
var cfg: CityConfig
var city_seed: int
var g: Dictionary
var fc: Dictionary
var mt: Dictionary
var lk: Dictionary
var site: String = ""
var street: String = ""
var calls: Array[Dictionary] = []
var entries: Array[Dictionary] = []
var missed: PackedStringArray = PackedStringArray()
var width: float = 0.0
var _ctx: Dictionary = {"tag": TAG_UI, "band": ""}
var _call: int = -1
var _rooms_by_id: Dictionary = {}
var _chosen: Dictionary = {}  # "u|d/col/row" -> "kind/variant" of the room piece placed there
var _places: Dictionary = {}  # room id -> its piece's tags.e7_place (its plate)
var _picks: Dictionary = {}  # room id -> "kind/variant" of its room piece
var _kinds: Dictionary = {}  # room id -> the kit room kind its piece took
## R2b: the in-world name plates and band captions: [{"style": plate / caption, "text", "at": Vector2 (top-left px),
## "px": text size (px), "alpha"}] (the stage draws them over everything it composes).
var labels: Array[Dictionary] = []


## The street's placements: {"calls", "entries", "size": Vector2 (the frame: width x (depth - frame_top)), "origin":
## Vector2 (the frame's top-left in the composer's frame), "rooms": id -> Rect2, "missed": lookups that found nothing,
## "picks": id -> "kind/variant" of its room piece, "places": id -> that piece's e7_place, "labels": the plates and
## captions (see labels)}.
static func make(p_inp: Dictionary, p_kit: NetrunKitDef, p_cfg: CityConfig, p_seed: int) -> Dictionary:
	var c := NetrunKitCompose.new()
	c.inp = p_inp
	c.kit = p_kit
	c.idx = NetrunKitIndex.new(p_kit)
	c.cfg = p_cfg
	c.city_seed = p_seed
	c.g = p_cfg.zr_e_kit_c_grid
	c.fc = p_cfg.zr_e_kit_c_facade
	c.mt = p_cfg.zr_e_kit_c_metro
	c.lk = p_cfg.zr_e_kit_c_links
	c.site = String(p_inp.get("site_id", ""))
	c.street = String(p_inp.get("street_id", ""))
	c.build()
	var rr: Dictionary = {}
	for r: Dictionary in c.rooms_in():
		rr[int(r["id"])] = c.room_rect(r)
	var top: float = float(c.g["frame_top"])
	return {"calls": c.calls, "entries": c.entries, "size": Vector2(c.width, float(c.g["depth"]) - top),
		"origin": Vector2(0.0, top), "rooms": rr, "missed": c.missed, "picks": c._picks, "places": c._places,
		"labels": c.labels}


## A composer for its grid only (xc, row_bottom, feat_bottom, room_rect; nothing composed): the adapter's geometry.
static func grid(p_kit: NetrunKitDef, p_cfg: CityConfig) -> NetrunKitCompose:
	var c := NetrunKitCompose.new()
	c.kit = p_kit
	c.cfg = p_cfg
	c.g = p_cfg.zr_e_kit_c_grid
	c.fc = p_cfg.zr_e_kit_c_facade
	c.mt = p_cfg.zr_e_kit_c_metro
	c.lk = p_cfg.zr_e_kit_c_links
	return c


## The street's width (px) for `cols` columns.
func width_of(cols: int) -> float:
	return xc(cols) + f(g, "margin_r")


## A digest of a `make` result (determinism tests).
static func digest(res: Dictionary) -> String:
	return var_to_str(res["entries"]).sha256_text()


# ---------------------------------------------------------------- grid

func f(d: Dictionary, key: String) -> float:
	return float(d[key])


## Column `c`'s room x.
func xc(c: int) -> float:
	return f(g, "col_x0") + float(c) * (kit.col_w + f(g, "gap"))


## A band row's room floor (bottom) under grade.
func row_bottom(r: int) -> float:
	return f(g, "band0_y") + float(r) * kit.band_h + f(g, "room_floor")


## A band row's feature floor under grade.
func feat_bottom(r: int) -> float:
	return f(g, "band0_y") + float(r) * kit.band_h + f(g, "feature_floor")


func rooms_in() -> Array:
	return inp.get("rooms", [])


## Room `r`'s rect (its piece's w1 size on the grid).
func room_rect(r: Dictionary) -> Rect2:
	var x: float = xc(int(r["col"]))
	var yb: float = 0.0
	if bool(r["up"]):
		yb = f(g, "frontage_y") - f(g, "up_lift") - float(int(r["row"])) * kit.band_h
	else:
		yb = row_bottom(int(r["row"]))
	return Rect2(x, yb - kit.storey_h, kit.col_w, kit.storey_h)


# ---------------------------------------------------------------- draws

## A 0..1 draw for entity `ent`, slot `slot`.
func u(ent: String, slot: String) -> float:
	return ArtSeed.uniform(ArtSeed.derive(city_seed, String(RngStreams.NETRUN_KIT_STREAM), [site, street, ent, slot]))


## One of `pieces` by the draw (ent, slot); null (and a miss logged) when none.
func pick(pieces: Array[NetrunKitPiece], ent: String, slot: String) -> NetrunKitPiece:
	if pieces.is_empty():
		missed.append("%s %s" % [ent, slot])
		return null
	return NetrunKitIndex.choose(pieces, u(ent, slot))


func one(want: Dictionary, ent: String, slot: String, avoid: Dictionary = {}) -> NetrunKitPiece:
	return pick(idx.find(want, avoid), ent, slot)


# ---------------------------------------------------------------- primitives (kit_proof.Stage)

func mark(tag: String, band: String, meta: Dictionary = {}) -> void:
	_ctx = meta.duplicate()
	_ctx["tag"] = tag
	_ctx["band"] = band


func _begin(fn: String, pid: String, args: Dictionary) -> bool:
	if _call >= 0:
		return false
	var c: Dictionary = _ctx.duplicate()
	c.merge(args, true)
	c["call"] = calls.size()
	c["fn"] = fn
	c["pid"] = pid
	_call = calls.size()
	calls.append(c)
	return true


func _end(own: bool) -> void:
	if own:
		_call = -1


func _entry(e: Dictionary) -> void:
	var own: bool = _begin(String(e["op"]), String(e["pid"]), {"x": e["x"], "y": e["y"], "y_bottom": e["y_bottom"],
		"w": e["w"], "h": e["h"], "glow": e["glow"], "tint": e["tint"]})
	var d: Dictionary = _ctx.duplicate()
	d.merge(e, true)
	d["i"] = entries.size()
	d["call"] = _call
	entries.append(d)
	_end(own)


## Piece `pc` with its anchor (bottom-left) at (x, yb), cropped to its bottom-left `cw` x `ch` (0: whole), its glow at
## `glow` tinted `tint` (0..255 RGB; null: none).
func put(pc: NetrunKitPiece, x: float, yb: float, glow: float = 1.0, tint: Variant = null, cw: float = 0.0, ch: float = 0.0,
		op: String = "put") -> void:
	if pc == null:
		return
	var s0 := Vector2(pc.size)
	var sw: int = int(cw) if cw > 0.0 else int(s0.x)
	var sh: int = int(ch) if ch > 0.0 else int(s0.y)
	var ix: int = int(x)
	var iy: int = int(yb - float(sh))
	var e: Dictionary = {"op": op, "pid": pc.piece_id, "file": pc.file, "x": ix, "y": iy, "y_bottom": int(yb), "w": sw,
		"h": sh, "src": [0, int(s0.y) - sh, sw, sh], "glow": glow, "tint": tint, "crop": [cw if cw > 0.0 else null,
		ch if ch > 0.0 else null], "glow_rect": null}
	if pc.glow != "" and glow > 0.0:
		var pad: int = int(pc.glow_pad)
		var gs: int = maxi(pc.glow_scale, 1)
		var gw: int = sw + 2 * pad
		var gh: int = sh + 2 * pad
		var gh_full: float = s0.y + 2.0 * float(pad)
		e["glow_file"] = pc.glow
		e["glow_scale"] = gs
		e["glow_pad"] = pad
		e["glow_rect"] = [ix - pad, iy - pad, gw, gh]
		e["glow_src"] = [0, (gh_full - float(gh)) / float(gs), float(gw) / float(gs), float(gh) / float(gs)]
	_entry(e)


func tile_h(pc: NetrunKitPiece, x0: float, x1: float, yb: float, glow: float = 1.0, tint: Variant = null) -> void:
	if pc == null:
		return
	var own: bool = _begin("tile_h", pc.piece_id, {"x0": x0, "x1": x1, "y_bottom": yb, "glow": glow, "tint": tint})
	var w: float = pc.size.x
	var x: float = x0
	while x < x1:
		put(pc, x, yb, glow, tint, minf(w, x1 - x), 0.0)
		x += w
	_end(own)


func tile_v(pc: NetrunKitPiece, x: float, y_top: float, yb: float, glow: float = 1.0, tint: Variant = null) -> void:
	if pc == null:
		return
	var own: bool = _begin("tile_v", pc.piece_id, {"x0": x, "y_top": y_top, "y_bottom": yb, "glow": glow, "tint": tint})
	var h: float = pc.size.y
	var y: float = yb
	while y > y_top:
		put(pc, x, y, glow, tint, 0.0, minf(h, y - y_top))
		y -= h
	_end(own)


func tile_hv(pc: NetrunKitPiece, x0: float, x1: float, y_top: float, yb: float, glow: float = 1.0) -> void:
	if pc == null:
		return
	var own: bool = _begin("tile_hv", pc.piece_id, {"x0": x0, "x1": x1, "y_top": y_top, "y_bottom": yb, "glow": glow,
		"tint": null})
	var h: float = pc.size.y
	var w: float = pc.size.x
	var y: float = yb
	while y > y_top:
		var ch: float = minf(h, y - y_top)
		var x: float = x0
		while x < x1:
			put(pc, x, y, glow, null, minf(w, x1 - x), ch)
			x += w
		y -= h
	_end(own)


## Piece `pc` stretched over `r` (its left `r.size.x / col_w` share across, all of it down: the shade).
func stretch(pc: NetrunKitPiece, r: Rect2, full_w: float) -> void:
	if pc == null:
		return
	_entry({"op": "stretch", "pid": pc.piece_id, "file": pc.file, "x": int(r.position.x), "y": int(r.position.y),
		"y_bottom": int(r.end.y), "w": int(r.size.x), "h": int(r.size.y), "src": [0, 0, r.size.x * pc.size.x / full_w, pc.size.y],
		"glow": 0.0, "tint": null, "crop": null, "glow_rect": null, "resample": "bicubic"})


## Piece `pc` over the finished picture (after the light) at `r`, its top-left part.
func post(pc: NetrunKitPiece, r: Rect2) -> void:
	_entry({"op": "post", "pid": pc.piece_id, "file": pc.file, "x": int(r.position.x), "y": int(r.position.y),
		"y_bottom": int(r.end.y), "w": int(r.size.x), "h": int(r.size.y), "src": [0, 0, int(r.size.x), int(r.size.y)],
		"glow": 0.0, "tint": null, "crop": null, "glow_rect": null})


# ---------------------------------------------------------------- the street

func build() -> void:
	var cols: int = int(inp.get("cols", 1))
	width = width_of(cols)
	for r: Dictionary in rooms_in():
		_rooms_by_id[int(r["id"])] = r
	_sky()
	_facades()
	_signs()
	_clutter()
	mark(TAG_BACKDROP, "street")
	tile_h(one({"kind": "cut", "role": "street"}, "street", "piece"), 0.0, width, 0.0)
	_street_life()
	_strata()
	_features()
	mark(TAG_BACKDROP, "pipes")
	tile_h(one({"kind": "feature", "pg8a_kind": "utility", "pg8a_form": "gallery", "view": "cross_section"}, "pipes", "piece"),
		0.0, width, f(g, "pipes_y"))
	_metro()
	_rooms()
	_links()
	mark(TAG_BACKDROP, "grade")
	tile_h(one({"kind": "cut", "role": "grade_line"}, "grade", "piece"), 0.0, width, f(g, "grade_dy"))
	_rain()


## The above-grade rooms' rects (the facades leave their bays and signs clear of them).
func up_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for r: Dictionary in rooms_in():
		if bool(r["up"]):
			out.append(room_rect(r))
	return out


func _sky() -> void:
	mark(TAG_BACKDROP, "sky")
	var yf: float = f(g, "frontage_y")
	tile_h(one({"kind": "sky", "role": "far_city"}, "sky", "band"), 0.0, width, yf + f(g, "sky_band_dy"))
	tile_h(one({"kind": "sky", "role": "haze"}, "sky", "haze"), 0.0, width, yf + f(g, "haze_dy"))


## A building's wall material: its own, else a draw among the walls its type and age take.
func material_of(b: Dictionary) -> String:
	var m: String = String(b.get("material", ""))
	if m != "":
		return m
	var w: NetrunKitPiece = pick(idx.find_loose({"kind": "facade", "stem": String(cfg.zr_e_kit_elements.get("wall", "?")),
		"type": String(b.get("type", "")), "age": float(b.get("age", 0.5))}, ["age", "type"]), "b:" + String(b["bid"]), "material")
	return idx.tag(w, "material") if w != null else ""


func _facades() -> void:
	var yf: float = f(g, "frontage_y")
	var sh: float = kit.storey_h
	var rects: Array[Rect2] = up_rects()
	var pad: float = f(fc, "room_pad")
	var rows: Array = fc["win_rows"]
	var bl: Array = inp.get("buildings", [])
	for bi in bl.size():
		var b: Dictionary = bl[bi]
		var ent: String = "b:" + String(b["bid"])
		var x0: float = float(b["x0"])
		var x1: float = float(b["x1"])
		var nst: float = float(b["storeys"])
		var top: float = float(int(yf - nst * sh))
		var m: String = material_of(b)
		mark(TAG_BACKDROP, "facade", {"bldg": bi})
		tile_hv(one({"kind": "facade", "stem": String(cfg.zr_e_kit_elements.get("wall", "?")), "material": m}, ent, "wall"),
			x0, x1, top, yf)
		var lit: Array[NetrunKitPiece] = idx.find({"kind": "facade", "lit": "True", "stem": "facade_window"})
		var unlit: NetrunKitPiece = one({"kind": "facade", "lit": "False", "stem": "facade_window"}, ent, "unlit")
		var slab: NetrunKitPiece = one({"kind": "facade", "stem": String(cfg.zr_e_kit_elements.get("slab", "?")), "material": m},
			ent, "slab")
		var ft: Dictionary = cfg.zr_e_kit_c_frontage
		var typ: String = String(b.get("type", "")) if bool(ft.get("typed", false)) else ""
		var ground: NetrunKitPiece = null
		var ribbon: Array[NetrunKitPiece] = []
		var ribbon_off: NetrunKitPiece = null
		var cler: Array[NetrunKitPiece] = []
		if typ != "":
			var gfs: Array[NetrunKitPiece] = idx.find({"kind": "facade", "role": "ground_floor", "type": typ})
			if not gfs.is_empty():
				ground = NetrunKitIndex.choose(gfs, u(ent, "ground"))
			ribbon = idx.find({"kind": "facade", "stem": "facade_ribbon", "lit": "True", "type": typ})
			var offs: Array[NetrunKitPiece] = idx.find({"kind": "facade", "stem": "facade_ribbon", "lit": "False", "type": typ})
			if not offs.is_empty():  # only an office type has ribbons (no miss for the others)
				ribbon_off = NetrunKitIndex.choose(offs, u(ent, "ribbon"))
			cler = idx.find({"kind": "facade", "stem": "facade_clerestory", "type": typ})
		for s in int(ceil(nst)):
			var yb: float = yf - float(s) * sh
			if s == 0 and ground != null:
				_ground_floor(ground, ent, x0, x1, yf, rects, pad)
				continue
			if ribbon_off != null:
				_ribbons(ribbon, ribbon_off, "%s/r%d" % [ent, s], x0, x1, yb, top)
				if s > 0:
					tile_h(slab, x0, x1, yb)
				continue
			if not cler.is_empty():
				var cy: float = yb - sh + f(ft, "clerestory_dy")
				if cy - 30.0 > top:
					var cp: NetrunKitPiece = NetrunKitIndex.choose(cler, u("%s/c%d" % [ent, s], "lit"))
					tile_h(cp, x0, x1, cy, f(fc, "lit_glow") + f(fc, "lit_glow_span") * 0.5)
				if s > 0:
					tile_h(slab, x0, x1, yb)
				continue
			for ry: Variant in rows:
				var row_y: float = yb - float(ry)
				if row_y - unlit.size.y < top + f(fc, "win_top"):
					continue
				var xx: float = x0 + f(fc, "win_x0")
				while xx < x1 - f(fc, "win_x_end"):
					var clear: bool = true
					for rr: Rect2 in rects:
						if rr.position.x - pad < xx + unlit.size.x and xx < rr.end.x + pad and rr.position.y - pad < row_y \
								and row_y - unlit.size.y < rr.end.y + pad:
							clear = false
							break
					if clear:
						var we: String = "%s/w%d/%d/%d" % [ent, s, int(ry), int(xx - x0)]
						if u(we, "lit") < f(fc, "lit_share") and not lit.is_empty():
							var steps: int = int(fc["lit_glow_steps"])
							var gk: float = f(fc, "lit_glow") + float(int(u(we, "glow") * float(steps))) / float(steps) * f(fc, "lit_glow_span")
							put(NetrunKitIndex.choose(lit, u(we, "tint")), xx, row_y, gk)
						else:
							put(unlit, xx, row_y)
					xx += f(fc, "win_pitch")
			if s > 0:
				tile_h(slab, x0, x1, yb)
		tile_h(one({"kind": "facade", "role": "roof_crown", "stem": String(cfg.zr_e_kit_elements.get("parapet", "facade_parapet")),
			"material": m}, ent, "parapet"), x0, x1, top + f(fc, "parapet_dy"))
		var fo: NetrunKitPiece = one({"kind": "facade", "role": "shade"}, ent, "shade")
		if fo != null:
			var xx2: float = x0
			while xx2 < x1:
				stretch(fo, Rect2(xx2, top, minf(kit.col_w, x1 - xx2), yf - top), kit.col_w)
				xx2 += kit.col_w


## R2c: a building's ground floor (its type's kit piece) along storey 0 from x0 to x1, a column (col_w) at a time, a
## bay that would meet an above-grade room (grown by pad) left as plain wall.
func _ground_floor(gp: NetrunKitPiece, ent: String, x0: float, x1: float, yf: float, rects: Array[Rect2], pad: float) -> void:
	var xx: float = x0
	while xx < x1 - 1.0:
		var w: float = minf(gp.size.x, x1 - xx)
		var bay := Rect2(xx, yf - gp.size.y, w, gp.size.y)
		var clear: bool = true
		for rr: Rect2 in rects:
			if rr.grow(pad).intersects(bay):
				clear = false
		if clear:
			var ft: Dictionary = cfg.zr_e_kit_c_frontage
			put(gp, xx, yf, f(ft, "ground_glow") * (0.5 + 0.5 * u("%s/g%d" % [ent, int(xx)], "glow")), null, w)
		xx += gp.size.x


## R2c: an office storey's two ribbon windows (win_rows), each lit (a seeded lit ribbon) at lit_share, else dark.
func _ribbons(lit: Array[NetrunKitPiece], off: NetrunKitPiece, ent: String, x0: float, x1: float, yb: float, top: float) -> void:
	for ry: Variant in fc["win_rows"]:
		var row_y: float = yb - float(ry)
		if row_y - off.size.y < top + f(fc, "win_top"):
			continue
		var re: String = "%s/%d" % [ent, int(ry)]
		if u(re, "lit") < f(fc, "lit_share") * 1.5 and not lit.is_empty():
			tile_h(NetrunKitIndex.choose(lit, u(re, "tint")), x0, x1, row_y, f(fc, "lit_glow") + f(fc, "lit_glow_span") * u(re, "glow"))
		else:
			tile_h(off, x0, x1, row_y)


## R2c: the street's life (zr_e_kit_c_frontage.street_life): people on the pavement in front of the buildings, kerb
## clutter, puddles on the road; each at its pitch with seeded jitter, the kit's non-metro figures and props.
func _street_life() -> void:
	var ft: Dictionary = cfg.zr_e_kit_c_frontage
	if not bool(ft.get("street_life", false)):
		return
	mark(TAG_BACKDROP, "life")
	var yf: float = f(g, "frontage_y")
	var props: Array[NetrunKitPiece] = []
	for rl: Variant in ft["prop_roles"]:
		props.append_array(idx.find({"kind": "prop", "role": String(rl)}))
	var np: int = int(floor(width / f(ft, "prop_pitch")))
	for i in np:
		var pe: String = "life/prop%d" % i
		var pp: NetrunKitPiece = pick(props, pe, "piece")
		if pp != null:
			var px: float = (float(i) + 0.5) * width / float(np) + (u(pe, "x") - 0.5) * f(ft, "jit")
			put(pp, float(int(clampf(px, 0.0, width - pp.size.x))), yf)
	var puddles: Array[NetrunKitPiece] = idx.find({"kind": "prop", "role": "puddle"})
	var nq: int = int(floor(width / f(ft, "puddle_pitch")))
	for i in nq:
		var qe: String = "life/puddle%d" % i
		var qp: NetrunKitPiece = pick(puddles, qe, "piece")
		if qp != null:
			var qx: float = (float(i) + 0.3) * width / float(nq) + (u(qe, "x") - 0.5) * f(ft, "jit")
			put(qp, float(int(clampf(qx, 0.0, width - qp.size.x))), -f(ft, "puddle_dy"))
	var figs: Array[NetrunKitPiece] = idx.find({"kind": "prop", "role": "figure"}, {"pg8a_kind": "metro"})
	var nf: int = int(floor(width / f(ft, "figure_pitch")))
	for i in nf:
		var fe: String = "life/figure%d" % i
		var fp: NetrunKitPiece = pick(figs, fe, "piece")
		if fp != null:
			var fx: float = (float(i) + 0.75) * width / float(nf) + (u(fe, "x") - 0.5) * f(ft, "jit")
			put(fp, float(int(clampf(fx, 0.0, width - fp.size.x))), yf + 3.0, 0.6)


## The open lots between the buildings (and past them) along the street: [x0, x1] each.
func open_lots() -> Array[Vector2]:
	var spans: Array[Vector2] = []
	for b: Dictionary in inp.get("buildings", []):
		spans.append(Vector2(float(b["x0"]), float(b["x1"])))
	spans.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var out: Array[Vector2] = []
	var x: float = 0.0
	for s: Vector2 in spans:
		if s.x > x + 1.0:
			out.append(Vector2(x, s.x))
		x = maxf(x, s.y)
	if width > x + 1.0:
		out.append(Vector2(x, width))
	return out


## The signs: one per sign_pitch px of each building's frontage (one billboard over an open lot), its kind by the weights,
## at a free spot (clear of the rooms over grade and of the other signs) on the building's face.
func _signs() -> void:
	mark(TAG_BACKDROP, "sign")
	var yf: float = f(g, "frontage_y")
	var taken: Array[Rect2] = []
	for rr: Rect2 in up_rects():
		taken.append(rr.grow(f(fc, "room_pad")))
	var hosts: Array[Dictionary] = []
	for b: Dictionary in inp.get("buildings", []):
		hosts.append({"ent": "b:" + String(b["bid"]), "x0": float(b["x0"]), "x1": float(b["x1"]),
			"top": float(int(yf - float(b["storeys"]) * kit.storey_h)), "open": false})
	for lot: Vector2 in open_lots():
		hosts.append({"ent": "lot:%d" % int(lot.x), "x0": lot.x, "x1": lot.y, "top": yf - float((fc["sign_y"] as Array)[1]), "open": true})
	var kinds: Dictionary = fc["sign_kinds"]
	var names: Array = kinds.keys()
	IdSort.sort_ids(names)
	var mg: float = f(fc, "sign_margin")
	var ys: Array = fc["sign_y"]
	for h: Dictionary in hosts:
		var w: float = float(h["x1"]) - float(h["x0"])
		var n: int = 1 if bool(h["open"]) else maxi(1, int(round(w / f(fc, "sign_pitch"))))
		for k in n:
			var se: String = "%s/sign%d" % [String(h["ent"]), k]
			var detail: String = "billboard_wall"
			if not bool(h["open"]):
				var tot: float = 0.0
				for nm: String in names:
					tot += float(kinds[nm])
				var t: float = u(se, "kind") * tot
				for nm: String in names:
					t -= float(kinds[nm])
					if t <= 0.0:
						detail = nm
						break
			var pc: NetrunKitPiece = one({"kind": "facade", "detail": detail}, se, "piece")
			if pc == null:
				continue
			for tr in int(fc["sign_tries"]):
				var lo_y: float = yf - float(ys[0])
				var hi_y: float = maxf(yf - float(ys[1]), float(h["top"]) + mg + pc.size.y)
				if hi_y > lo_y:
					break
				var x: float = float(h["x0"]) + mg + u(se, "x%d" % tr) * maxf(w - pc.size.x - 2.0 * mg, 0.0)
				var yb: float = float(int(lerpf(lo_y, hi_y, u(se, "y%d" % tr))))
				var r := Rect2(float(int(x)), yb - pc.size.y, pc.size.x, pc.size.y)
				var free: bool = true
				for o: Rect2 in taken:
					if o.intersects(r):
						free = false
						break
				if free:
					taken.append(r.grow(mg))
					put(pc, r.position.x, yb)
					break


## The roof clutter: one per clutter_pitch px of each roof, at its slot (seeded within it), by the building's age.
func _clutter() -> void:
	mark(TAG_BACKDROP, "clutter")
	var yf: float = f(g, "frontage_y")
	for b: Dictionary in inp.get("buildings", []):
		var ent: String = "b:" + String(b["bid"])
		var x0: float = float(b["x0"])
		var w: float = float(b["x1"]) - x0
		var top: float = float(int(yf - float(b["storeys"]) * kit.storey_h))
		var cands: Array[NetrunKitPiece] = []
		for p: NetrunKitPiece in idx.find({"kind": "facade", "role": "roof_clutter", "age": float(b.get("age", 0.5))}):
			if p.tile == "none":
				cands.append(p)
		var n: int = maxi(1, int(floor(w / f(fc, "clutter_pitch"))))
		for k in n:
			var ce: String = "%s/clutter%d" % [ent, k]
			var pc: NetrunKitPiece = pick(cands, ce, "piece")
			if pc == null:
				continue
			var slot: float = w / float(n)
			var x: float = x0 + slot * float(k) + u(ce, "x") * maxf(slot - pc.size.x, 0.0)
			put(pc, float(int(x)), top + f(fc, "clutter_dy"))


## The ground: every PG8a ground band in order (`bands`: fill, water_table, rock; the fixture's default fill, rock) as the
## kit's strata at their nominal heights (fill: grade paving, fill, soil), the deep rock tiled to the section's floor.
func _strata() -> void:
	mark(TAG_BACKDROP, "strata")
	var y: float = 0.0
	var stack: Array = []
	for bk: Variant in inp.get("bands", ["fill", "rock"]):
		stack.append_array(BAND_STACK.get(String(bk), []))
	var pl: Dictionary = cfg.zr_e_kit_c_plates
	var steps: Array = pl["depth_steps"]
	var si: int = 0
	for qv: Variant in stack:
		var q: Dictionary = qv as Dictionary
		var pc: NetrunKitPiece = one(q, "strata/%s" % str(q.values()), "variant")
		if pc == null:
			continue
		var nh: float = pc.nominal_h if pc.nominal_h > 0.0 else pc.size.y
		var e0: int = entries.size()
		tile_h(pc, 0.0, width, y + nh)
		_value(e0, float(steps[mini(si, steps.size() - 1)]))
		var cap: String = String((pl["strata"] as Dictionary).get(idx.tag(pc, "material"), ""))
		if cap != "" and nh >= f(pl, "caption_px") + f(pl, "caption_pad") * 2.0:
			_label("caption", cap, Vector2(f(pl, "caption_x"), y + f(pl, "caption_pad")), f(pl, "caption_px"), f(pl, "dim"))
		y += nh
		si += 1
	var e1: int = entries.size()
	tile_hv(one({"kind": "stratum", "depth": "deep"}, "strata/deep", "variant"), 0.0, width, y, f(g, "depth"))
	_value(e1, float(steps[mini(si, steps.size() - 1)]))


## R2b: entries from index from_i on drawn at value k (the stage multiplies their colour): the strata step darker with depth.
func _value(from_i: int, k: float) -> void:
	for i in range(from_i, entries.size()):
		entries[i]["value"] = k


## R2b: a plate or caption (see labels). A caption names its band or volume once along the street (its first).
func _label(style: String, text: String, at: Vector2, px: float, alpha: float) -> void:
	if style == "caption":
		for l: Dictionary in labels:
			if String(l["style"]) == "caption" and String(l["text"]) == text:
				return
	labels.append({"style": style, "text": text, "at": at, "px": px, "alpha": alpha})


func under() -> Array:
	return inp.get("under", [])


## The PG8a volumes (metro lines and stations aside: _metro), in input order: each as its kit piece by its fields.
func _features() -> void:
	mark(TAG_BACKDROP, "feature")
	for v: Dictionary in under():
		if String(v["kind"]) == "metro" and String(v.get("view", "")) != "cross_section":
			continue
		_volume(v)


func _volume(v: Dictionary) -> void:
	var ent: String = "v:" + String(v["id"])
	var kd: String = String(v["kind"])
	var x0: float = float(v["x0"])
	var x1: float = float(v["x1"])
	var y0: float = float(v["y0"])
	var y1: float = float(v["y1"])
	var pl: Dictionary = cfg.zr_e_kit_c_plates
	var vcap: String = String((pl["volumes"] as Dictionary).get(kd, ""))
	if vcap != "" and String(v.get("role", "")) == "" and x1 - x0 >= f(pl, "volume_min_w"):
		_label("caption", vcap, Vector2(x0 + f(pl, "caption_pad"), y0 + f(pl, "caption_pad")), f(pl, "caption_px"), f(pl, "dim"))
	var role: String = String(v.get("role", ""))
	var mat: String = String(v.get("material", ""))
	if String(v.get("view", "")) == "cross_section":
		var q: Dictionary = {"kind": "feature", "pg8a_kind": kd, "view": "cross_section"}
		if mat != "":
			q["material"] = mat
		put(pick(idx.find_loose(q, ["material"]), ent, "piece"), x0, y1)
		return
	if role != "":
		var pc: NetrunKitPiece = one({"kind": "feature", "role": role}, ent, "piece")
		if pc != null and pc.tile == "v":
			tile_v(pc, x0, y0, y1)
		else:
			put(pc, x0, y1)
		return
	if kd == "basement":
		var wc: String = width_for((x1 - x0) / kit.col_w)
		var bp: NetrunKitPiece = one({"kind": "feature", "pg8a_kind": "basement", "material": mat, "width": wc, "role": ""}, ent, "piece")
		if bp == null:
			return
		var levels: int = maxi(1, int(round((y1 - y0) / bp.size.y)))
		for l in levels:
			put(bp, x0, y1 - float(levels - 1 - l) * bp.size.y)
		var raft: NetrunKitPiece = one({"kind": "feature", "pg8a_kind": "basement", "material": mat, "width": wc,
			"role": "raft_and_piles"}, ent, "raft")
		if raft != null:
			put(raft, x0, y1 + raft.size.y)
		return
	if kd == "data_vault":
		put(one({"kind": "feature", "pg8a_kind": kd, "role": "closed_wall"}, ent, "piece"), x0, y1)
		return
	# a run: its middle tiled along it (the variant whose height is the volume's), its ends when it is a column long
	var h: float = y1 - y0
	var ms: Array[NetrunKitPiece] = []
	var best: float = INF
	for p: NetrunKitPiece in idx.find({"kind": "feature", "pg8a_kind": kd, "pg8a_form": String(v.get("form", "")), "part": "m"}):
		var dh: float = absf(p.size.y - h)
		if dh < best - 0.5:
			best = dh
			ms.clear()
		if dh <= best + 0.5:
			ms.append(p)
	var m: NetrunKitPiece = pick(ms, ent, "piece")
	if m == null:
		return
	var ends: bool = x1 - x0 >= kit.col_w - 0.5
	if ends:
		put(_part(m, "l"), x0 - _part_w(m, "l"), y1)
	tile_h(m, x0, x1, y1)
	if ends:
		put(_part(m, "r"), x1, y1)
	if (cfg.zr_e_kit_c_under["deep_kinds"] as Array).has("%s/%s" % [kd, String(v.get("form", ""))]):
		_dress_deep(ent, x0, x1, y0, y1)


## R2b: a deep-level run (the metro band of a street without a metro) dressed at the metro band's density
## (zr_e_kit_c_deep): hanging lamps under its ceiling every lamp_pitch, floor props (by role, seeded) every prop_pitch
## and the street's people (the kit's non-metro figures) every figure_pitch, each with seeded jitter.
func _dress_deep(ent: String, x0: float, x1: float, y0: float, y1: float) -> void:
	var dd: Dictionary = cfg.zr_e_kit_c_deep
	var floor_y: float = y1 - f(dd, "floor_inset")
	var lamp: NetrunKitPiece = one({"kind": "prop", "role": "lamp", "light": String(dd["lamp_light"])}, ent, "lamp")
	if lamp != null:
		var lx: float = x0 + f(dd, "lamp_pitch") * 0.5
		while lx + lamp.size.x <= x1:
			put(lamp, float(int(lx - lamp.size.x * 0.5)), y0 + f(dd, "ceil_inset") + lamp.size.y)
			lx += f(dd, "lamp_pitch")
	var props: Array[NetrunKitPiece] = []
	for rl: Variant in dd["prop_roles"]:
		props.append_array(idx.find({"kind": "prop", "role": String(rl)}))
	var np: int = int(floor((x1 - x0) / f(dd, "prop_pitch")))
	for i in np:
		var pe: String = "%s/prop%d" % [ent, i]
		var pp: NetrunKitPiece = pick(props, pe, "piece")
		if pp == null:
			continue
		var px: float = x0 + (float(i) + 0.5) * (x1 - x0) / float(np) - pp.size.x * 0.5 + (u(pe, "x") - 0.5) * f(dd, "jit")
		put(pp, float(int(clampf(px, x0, x1 - pp.size.x))), floor_y)
	var figs: Array[NetrunKitPiece] = idx.find({"kind": "prop", "role": "figure"}, {"pg8a_kind": "metro"})
	var nf: int = int(floor((x1 - x0) / f(dd, "figure_pitch")))
	for i in nf:
		var fe: String = "%s/figure%d" % [ent, i]
		var fp: NetrunKitPiece = pick(figs, fe, "piece")
		if fp == null:
			continue
		var fx: float = x0 + (float(i) + 0.25) * (x1 - x0) / float(nf) - fp.size.x * 0.5 + (u(fe, "x") - 0.5) * f(dd, "jit")
		put(fp, float(int(clampf(fx, x0, x1 - fp.size.x))), floor_y + f(dd, "figure_dy"))


## The run end (part `part`: l or r) matching run middle `m` (its kind, form, height and variant).
func _part(m: NetrunKitPiece, part: String) -> NetrunKitPiece:
	for p: NetrunKitPiece in idx.find({"kind": "feature", "pg8a_kind": idx.tag(m, "pg8a_kind"), "pg8a_form": idx.tag(m, "pg8a_form"),
			"part": part}):
		if is_equal_approx(p.size.y, m.size.y) and p.variant == m.variant:
			return p
	return null


func _part_w(m: NetrunKitPiece, part: String) -> float:
	var p: NetrunKitPiece = _part(m, part)
	return p.size.x if p != null else 0.0


## The metro: its line's shell (the station's when it has one) along it, the platform, columns, benches and figures of
## the station, the cars on the line past the platform, the station sign.
func _metro() -> void:
	mark(TAG_BACKDROP, "metro")
	var line: Dictionary = {}
	var stn: Dictionary = {}
	for v: Dictionary in under():
		if String(v["kind"]) != "metro" or String(v.get("view", "")) == "cross_section":
			continue
		if String(v.get("form", "")) == "station":
			stn = v
		elif line.is_empty():
			line = v
	if line.is_empty():
		return
	var ent: String = "v:" + String(line["id"])
	var lx0: float = float(line["x0"])
	var lx1: float = float(line["x1"])
	var ys: float = float(line["y1"])
	var form: String = "station" if not stn.is_empty() else "line"
	var plat_stem: String = String(cfg.zr_e_kit_elements.get("platform", "?"))
	var shell: NetrunKitPiece = null
	for p: NetrunKitPiece in idx.find({"kind": "feature", "pg8a_kind": "metro", "pg8a_form": form, "part": "m"}):
		if not p.family.begins_with(plat_stem) and (shell == null or p.size.y > shell.size.y):
			shell = p
	if shell == null:
		return
	if lx0 > 0.0:
		var lp: NetrunKitPiece = _shell_end(shell, form, "l")
		if lp != null:
			put(lp, lx0 - lp.size.x, ys)
	tile_h(shell, lx0, lx1, ys)
	put(_shell_end(shell, form, "r"), lx1, ys)
	var car_x: float = lx0 + f(mt, "car_lead")
	var plat_b: float = ys - f(mt, "platform_dy")
	if not stn.is_empty():
		var sx0: float = float(stn["x0"])
		var sx1: float = float(stn["x1"])
		var plat: NetrunKitPiece = one({"kind": "feature", "stem": plat_stem}, ent, "platform")
		tile_h(plat, sx0, sx1, plat_b)
		var floor_y: float = plat_b - (plat.size.y if plat != null else 0.0)
		var col: NetrunKitPiece = one({"kind": "feature", "stem": String(cfg.zr_e_kit_elements.get("column", "?"))}, ent, "column")
		var bench: NetrunKitPiece = one({"kind": "prop", "pg8a_kind": "metro", "pg8a_form": "station"}, ent, "bench")
		var cx: float = sx0 + f(mt, "column_x0")
		var k: int = 0
		var bxs: Array[float] = []
		while cx < sx1:
			put(col, cx, floor_y)
			if k % 2 == 0:
				bxs.append(cx + f(mt, "bench_dx"))
			cx += f(mt, "column_pitch")
			k += 1
		for bx: float in bxs:
			put(bench, bx, floor_y)
		var figs: Array[NetrunKitPiece] = idx.find({"kind": "prop", "pg8a_kind": "metro", "role": "figure"})
		var n: int = int(floor((sx1 - sx0) / f(mt, "figure_pitch")))
		for i in n:
			var fe: String = "%s/figure%d" % [ent, i]
			var fp: NetrunKitPiece = pick(figs, fe, "piece")
			if fp == null:
				continue
			var fx: float = sx0 + (float(i) + 0.5) * (sx1 - sx0) / float(n) - fp.size.x * 0.5 + (u(fe, "x") - 0.5) * f(mt, "figure_jit")
			put(fp, float(int(fx)), floor_y + f(mt, "figure_dy"))
		car_x = sx1 + f(mt, "car_lead")
	var car: NetrunKitPiece = one({"kind": "feature", "pg8a_kind": "metro", "light": "train_interior"}, ent, "car")
	if car != null:
		while car_x + car.size.x <= lx1:
			put(car, car_x, plat_b - f(mt, "car_dy"))
			car_x += f(mt, "car_pitch")
	if not stn.is_empty():
		put(one({"kind": "feature", "stem": String(cfg.zr_e_kit_elements.get("metro_sign", "?"))}, ent, "sign"),
			float(stn["x0"]) + f(mt, "sign_x"), ys - f(mt, "sign_dy"))


func _shell_end(shell: NetrunKitPiece, form: String, part: String) -> NetrunKitPiece:
	for p: NetrunKitPiece in idx.find({"kind": "feature", "pg8a_kind": "metro", "pg8a_form": form, "part": part}):
		if is_equal_approx(p.size.y, shell.size.y):
			return p
	return null


## The rooms: each its kind's plain room (the lowest variant; a figure-free twin preferred) on its cell, its glow by its
## state; a crewed room's figure (the room's pose) on the room's figure slot.
func _rooms() -> void:
	var rg: Dictionary = lk["room_glow"]
	for r: Dictionary in rooms_in():
		var kd: String = String(r["kind"])
		mark(TAG_ROOM, "room", {"key": String(r.get("key", "")), "col": int(r["col"]), "row": int(r["row"]), "up": bool(r["up"]),
			"kind": kd, "state": String(r["state"]), "id": int(r["id"])})
		if not bool(r.get("open", true)):
			continue  # a cut-off room: the earth and its dressing show (its rect still lays the route's marks)
		var crew: bool = bool(r.get("crew", false))
		var pc: NetrunKitPiece = _room_piece(r, crew)
		if pc == null:
			missed.append("room %s" % kd)
			continue
		var rr: Rect2 = room_rect(r)
		var gk: float = float(rg.get(String(r["state"]), 0.0))
		put(pc, rr.position.x, rr.end.y, gk)
		_plate(r, rr)
		if crew and idx.tag(pc, "figure") == "False":
			var ent: String = "node/%d" % int(r["id"])
			var fp: NetrunKitPiece = pick(idx.find_loose({"kind": "prop", "role": "figure", "pose": idx.tag(pc, "figure_pose")},
				["pose"], {"pg8a_kind": "metro"}), ent, "figure")
			if fp != null:
				var slot: Array = pc.slots.get("figure", [pc.size.x * 0.4, pc.size.y * 0.9])
				# over the light: the figure-free room's glow would wash the figure out (the proof's figured rooms bake
				# the figure into the room and its glow)
				put(fp, float(int(rr.position.x + float(slot[0]) - fp.size.x * 0.5)), rr.position.y + float(slot[1]), gk, null,
					0.0, 0.0, "over")


## The kit room kind of room `r`: the one its piece took (see _room_piece), else its node type's first
## (zr_e_kit_c_rooms.kinds; every node type the game has), else its own.
func room_kind_of(r: Dictionary) -> String:
	if _kinds.has(int(r["id"])):
		return String(_kinds[int(r["id"])])
	var ks: Array = kinds_of(r)
	return String(ks[0])


## The kit room kinds room `r` may take: its node type's list (the first its own), else its own kind alone.
func kinds_of(r: Dictionary) -> Array:
	var typ: String = String(r.get("type", ""))
	var kinds: Dictionary = cfg.zr_e_kit_c_rooms["kinds"]
	if typ != "" and kinds.has(typ):
		return kinds[typ]
	return [String(r["kind"])]


## Room `r`'s piece: its kind's plain room first, else (a neighbour on its row or column already shows that room) the
## next of its row's host variants (zr_e_kit_c_rooms.places: the kit's tags.e7_place by zone and band row) in a seeded
## order, so no two neighbouring rooms are the same room. A crewed room at its plain variant draws the figured room.
func _room_piece(r: Dictionary, crew: bool) -> NetrunKitPiece:
	var places: Dictionary = cfg.zr_e_kit_c_rooms["places"]
	var key: String = "up" if bool(r["up"]) else "row%d" % int(r["row"])
	var allowed: Array = places.get(key, [])
	var near: Array[String] = []
	var c: int = int(r["col"])
	var row: int = int(r["row"])
	var side: String = "u" if bool(r["up"]) else "d"
	for k: String in ["%s/%d/%d" % [side, c - 1, row], "%s/%d/%d" % [side, c + 1, row], "%s/%d/%d" % [side, c, row - 1],
			"%s/%d/%d" % [side, c, row + 1]]:
		if _chosen.has(k):
			near.append(String(_chosen[k]))
	# the kind: the node type's own first, else (a neighbour shows it) the next of its kinds in a seeded order
	var ks: Array = kinds_of(r)
	var ent: String = "node/%d" % int(r["id"])
	var rest: Array = ks.slice(1)
	rest.sort_custom(func(a: Variant, b: Variant) -> bool:
		var ua: float = u(ent, "kind/" + String(a))
		var ub: float = u(ent, "kind/" + String(b))
		return ua < ub or (ua == ub and String(a) < String(b)))
	var kd: String = String(ks[0])
	for kv: Variant in [ks[0]] + rest:
		var taken: bool = false
		for nk: String in near:
			if nk.begins_with(String(kv) + "/"):
				taken = true
		if not taken:
			kd = String(kv)
			break
	_kinds[int(r["id"])] = kd
	var plain: NetrunKitPiece = null
	var vars: Array[NetrunKitPiece] = []
	for p: NetrunKitPiece in idx.find({"kind": "room", "width": "w1", "room_kind": kd, "figure": "False"}):
		if p.variant == 0:
			plain = p
		elif allowed.has(idx.tag(p, "e7_place")):
			vars.append(p)
	if plain == null:
		var any: Array[NetrunKitPiece] = idx.find({"kind": "room", "width": "w1", "room_kind": kd})
		for p: NetrunKitPiece in any:
			if plain == null or p.variant < plain.variant:
				plain = p
	if plain == null:
		return null
	vars.sort_custom(func(a: NetrunKitPiece, b: NetrunKitPiece) -> bool:
		var ua: float = u(ent, "variant/" + a.piece_id)
		var ub: float = u(ent, "variant/" + b.piece_id)
		return ua < ub or (ua == ub and a.piece_id < b.piece_id))
	var seq: Array[NetrunKitPiece] = [plain]
	seq.append_array(vars)
	var pc: NetrunKitPiece = seq[0]
	for p: NetrunKitPiece in seq:
		if not near.has("%s/%d" % [p.room_kind, p.variant]):
			pc = p
			break
	_chosen["%s/%d/%d" % [side, c, row]] = "%s/%d" % [pc.room_kind, pc.variant]
	_places[int(r["id"])] = idx.tag(pc, "e7_place")
	_picks[int(r["id"])] = "%s/%d" % [pc.room_kind, pc.variant]
	if crew and pc.variant == 0:
		for p: NetrunKitPiece in idx.find({"kind": "room", "width": "w1", "room_kind": kd, "figure": "True"}):
			if p.variant == 0:
				return p
	return pc


## R2b / A-210 / R2c: room r's in-world name plate inside its top-left corner: the current room's reads YOU, any other
## its node's name (r.name: the hover card's title), else the vault's name, else its host's place name (its piece's
## e7_place), else its kit kind. Only YOU, the next rooms (the 1 / 2) and the vault always show; every other room's
## plate is a hover plate ("hover": the stage shows it while that room is hovered). Plain: no frame, no ring.
func _plate(r: Dictionary, rr: Rect2) -> void:
	var pl: Dictionary = cfg.zr_e_kit_c_plates
	var st: String = String(r["state"])
	var kd: String = room_kind_of(r)
	var place: String = String(_places.get(int(r["id"]), ""))
	var nm: String = String(r.get("name", ""))
	var row_places: Array = (cfg.zr_e_kit_c_rooms["places"] as Dictionary).get("up" if bool(r["up"]) else "row%d" % int(r["row"]), [])
	if not row_places.has(place):
		place = ""  # a plain room whose host belongs elsewhere: its kind names it
	var text: String = String((pl["places"] as Dictionary).get(place, ""))
	if text == "":
		text = String((pl["kinds"] as Dictionary).get(kd, kd.to_upper().replace("_", " ")))
	if place == "office" and bool(r["up"]):
		var fl: Array = pl["floors"]
		text = String(fl[mini(int(r["row"]), fl.size() - 1)])
	if kd == "vault":
		text = String(pl["vault"])
	if nm != "":
		text = nm  # the node's own name (the hover card's title): plate and card agree
	var always: bool = st == "current" or st == "next" or kd == "vault"
	if st == "current":
		text = String(pl["you"])
	_label("plate", text, rr.position + Vector2(f(pl, "plate_dx"), f(pl, "plate_dy")), f(pl, "plate_px"), 1.0)
	# R2c (restraint): only YOU, the next rooms and the vault are named; any other room only while hovered
	labels[labels.size() - 1]["id"] = int(r["id"])
	labels[labels.size() - 1]["hover"] = not always


## Whether room `r` is the street's secure target (a vault kind or a boss node): its link is a lift.
func _secure(r: Dictionary) -> bool:
	return room_kind_of(r) == "vault" or String(r.get("type", "")) == StreetNodeState.T_BOSS


## The widest kit width class (WIDTHS) that fits `cols_free` columns (w1 at least). Pure.
static func width_for(cols_free: float) -> String:
	var best: String = "w1"
	var bw: float = 0.0
	var keys: Array = WIDTHS.keys()
	IdSort.sort_ids(keys)
	for k: String in keys:
		var w: float = float(WIDTHS[k])
		if w <= cols_free + 0.01 and w > bw:
			best = k
			bw = w
	return best


## The one of `pieces` a band row tall (a shaft tiles down the band rows), by the draw (ent, slot).
func band_tall(pieces: Array[NetrunKitPiece], ent: String, slot: String) -> NetrunKitPiece:
	var out: Array[NetrunKitPiece] = []
	for p: NetrunKitPiece in pieces:
		if is_equal_approx(p.size.y, kit.band_h):
			out.append(p)
	return pick(out, ent, slot)


## A link's state: walked between walked / current rooms, next from the current room to a next one, else ahead.
func link_state(a: Dictionary, b: Dictionary) -> String:
	var sa: String = String(a["state"])
	var sb: String = String(b["state"])
	if (sa == "walked" or sa == "current") and (sb == "walked" or sb == "current"):
		return "walked"
	if sa == "current" and sb == "next":
		return "next"
	return "ahead"


func _col(st: String) -> Variant:
	var c: Array = (lk["cols"] as Dictionary).get(st, [255, 255, 255])
	return [int(c[0]), int(c[1]), int(c[2])]


## The links between columns: per stair gap, a same-row passage under grade (unlit), a lift into a vault, else the
## stair core spanning the linked rows under grade (from grade when an end stands over it), lit by its brightest link;
## a door at each under-grade arrival of a link leaving the lit route (walked, current, next) that is not a passage.
func _links() -> void:
	var cols: int = int(inp.get("cols", 1))
	var by_gap: Dictionary = {}
	for l: Variant in inp.get("links", []):
		var la: Array = l as Array
		var a: Dictionary = _rooms_by_id.get(int(la[0]), {})
		var b: Dictionary = _rooms_by_id.get(int(la[1]), {})
		if a.is_empty() or b.is_empty():
			continue
		if int(a["col"]) > int(b["col"]):
			var t: Dictionary = a
			a = b
			b = t
		if int(b["col"]) != int(a["col"]) + 1:
			continue
		var gi: int = int(a["col"])
		if not by_gap.has(gi):
			by_gap[gi] = []
		(by_gap[gi] as Array).append([a, b])
	var gaps: Array = by_gap.keys()
	IdSort.sort_ids(gaps)
	var lights: Dictionary = lk["glow"]
	var core: NetrunKitPiece = band_tall(idx.find({"kind": "stair", "role": "stair_core"}), "links", "core")
	var lift: NetrunKitPiece = band_tall(idx.find({"kind": "stair", "role": "lift_shaft"}), "links", "lift")
	var cab: NetrunKitPiece = one({"kind": "stair", "role": "lift_cab"}, "links", "cab")
	var door: NetrunKitPiece = one({"kind": "cut", "role": "link_door"}, "links", "door")
	var cores: Array[Dictionary] = []
	var lifts: Array[Dictionary] = []
	var passages: Array[Dictionary] = []
	var doors: Array[Dictionary] = []
	for gi: int in gaps:
		var span := {"core": [INF, -INF, false, -1, 0.0], "lift": [INF, -INF, false, -1, 0.0]}
		var shaft: bool = false  # a link across rows (or grade) here: the gap has a shaft the same-row links ride
		for pr0: Variant in by_gap[gi]:
			var a0: Dictionary = (pr0 as Array)[0]
			var b0: Dictionary = (pr0 as Array)[1]
			if bool(a0["up"]) != bool(b0["up"]) or (not bool(a0["up"]) and int(a0["row"]) != int(b0["row"])):
				shaft = true
		for pr: Variant in by_gap[gi]:
			var a: Dictionary = (pr as Array)[0]
			var b: Dictionary = (pr as Array)[1]
			if bool(a["up"]) and bool(b["up"]):
				continue
			var st: String = link_state(a, b)
			if not shaft and not bool(a["up"]) and not bool(b["up"]) and int(a["row"]) == int(b["row"]):
				passages.append({"gap": gi, "row": int(a["row"])})
				continue
			var which: String = "lift" if _secure(a) or _secure(b) else "core"
			var sp: Array = span[which]
			for e: Dictionary in [a, b]:
				if bool(e["up"]):
					sp[2] = true
					sp[4] = minf(float(sp[4]), room_rect(e).position.y)  # the up room's floor top (up_shaft)
				else:
					sp[0] = minf(float(sp[0]), row_bottom(int(e["row"])) - kit.storey_h)
					sp[1] = maxf(float(sp[1]), row_bottom(int(e["row"])))
			sp[3] = maxi(int(sp[3]), int(LINK_RANK[st]))
			if String(a["state"]) != "ahead" and not bool(b["up"]):
				doors.append({"gap": gi, "row": int(b["row"]), "st": st})
		for which: String in ["core", "lift"]:
			var sp2: Array = span[which]
			if float(sp2[1]) <= -INF:
				continue
			var st2: String = "ahead"
			for k: String in LINK_RANK:
				if int(LINK_RANK[k]) == int(sp2[3]):
					st2 = k
			var top: float = float(sp2[0])
			if bool(sp2[2]):
				top = float(sp2[4]) if bool(lk.get("up_shaft", false)) else 0.0
			var d: Dictionary = {"gap": gi, "top": top, "bottom": float(sp2[1]), "st": st2}
			if which == "core":
				cores.append(d)
			else:
				lifts.append(d)
	mark(TAG_UI, "stair")
	for d: Dictionary in cores:
		var st3: String = String(d["st"])
		tile_v(core, xc(int(d["gap"])) + kit.col_w, float(d["top"]), float(d["bottom"]), float(lights[st3]), _col(st3))
	for d: Dictionary in lifts:
		var st4: String = String(d["st"])
		var gx: float = xc(int(d["gap"])) + kit.col_w
		tile_v(lift, gx + f(lk, "lift_dx"), float(d["top"]), float(d["bottom"]), float(lights[st4]), _col(st4))
		put(cab, gx + f(lk, "cab_dx"), float(d["bottom"]), float(lights[st4]), _col(st4))
	var tun: NetrunKitPiece = one({"kind": "feature", "pg8a_kind": "tunnel", "part": "m"}, "links", "passage")
	for d: Dictionary in passages:
		put(tun, xc(int(d["gap"])) + kit.col_w, row_bottom(int(d["row"])) + f(lk, "tunnel_dy"), 0.0, null, f(g, "gap"),
			f(lk, "tunnel_h"))
	doors.sort_custom(func(p: Dictionary, q: Dictionary) -> bool:
		return int(p["gap"]) < int(q["gap"]) or (int(p["gap"]) == int(q["gap"]) and int(p["row"]) < int(q["row"])))
	var seen: Dictionary = {}
	for d: Dictionary in doors:
		var key: String = "%d/%d" % [int(d["gap"]), int(d["row"])]
		if seen.has(key) or door == null:
			continue
		seen[key] = true
		mark(TAG_UI, "door", {"gap": int(d["gap"])})
		var st5: String = String(d["st"])
		put(door, xc(int(d["gap"]) + 1) - door.size.x, row_bottom(int(d["row"])), float(lights[st5]), _col(st5))


## The rain over the frontage (from the frame's top to grade), over the finished picture.
func _rain() -> void:
	mark(TAG_BACKDROP, "rain")
	var rn: NetrunKitPiece = one({"kind": "sky", "role": "rain"}, "sky", "rain")
	if rn == null:
		return
	var y: float = f(g, "frame_top")
	while y < 0.0:
		var x: float = 0.0
		while x < width:
			post(rn, Rect2(x, y, minf(rn.size.x, width - x), minf(rn.size.y, -y)))
			x += rn.size.x
		y += rn.size.y
