class_name CityZoomPlan
extends RefCounted
## ART per-zoom layers (art/netrun-zoom): the street-level detail of the real procedural city as emissive quads, view only. Pure and seeded: every choice is a hash of the
## building's prism key (never an RNG stream), so a building keeps the same shop fronts, signs and neon at every zoom and on every rebuild; the camera only decides WHICH
## buildings are dressed (a rect), never WHAT they get. Classes fade in by screen scale in the shader (city_zoom_layer.gdshader), see CityConfig zl_*.
## Quads are the CityNeonKit format: {"pts": 4 x Vector3, "cols": 4 x Color (emission), "mode": 0 solid / 2 additive glow, "cls": Cls, "own": prism index}.

## The layer classes (the fade table order).
enum Cls { STRIP, ROOF, STORE, BLADE, PROPS, WET, HAZE }
const CLASS_COUNT := 8
const SALT := 9700
## A wall's kind.
enum Wall { BLANK, SHOP, SHUTTER }
const SHOP_HUES: Array[Color] = [Color(1.0, 0.60, 0.22), Color(0.55, 0.88, 1.0), Color(1.0, 0.18, 0.60), Color(1.0, 0.88, 0.62), Color(0.10, 0.90, 1.0), Color(0.25, 1.0, 0.40)]
const SHOP_W: Array[float] = [0.34, 0.2, 0.14, 0.14, 0.12, 0.06]
const BOARD := Color(0.02, 0.015, 0.04)
const STEEL := Color(0.10, 0.10, 0.17)
const PAVE_K := 0.45


## True when building `key` carries neon (the selective share, 1 in 3 by default).
static func is_neon(cfg: CityConfig, key: int) -> bool:
	return CityMeshKit.hash01(key, SALT + 1, 0) < cfg.zl_neon_share


## The kind of wall `e` of building `key` (only walls that face a street are asked).
static func wall_kind(cfg: CityConfig, key: int, e: int) -> int:
	var u := CityMeshKit.hash01(key, SALT + 2, e)
	if u >= cfg.zl_store_share:
		return Wall.BLANK
	return Wall.SHUTTER if CityMeshKit.hash01(key, SALT + 3, e) < cfg.zl_shutter_share else Wall.SHOP


## True when wall `e` of building `key` carries a blade sign.
static func blade_on(cfg: CityConfig, key: int, e: int) -> bool:
	return CityMeshKit.hash01(key, SALT + 4, e) < cfg.zl_blade_share


## True when building `key` of roof height `h` (BU over its base) carries a roof sign.
static func roof_on(cfg: CityConfig, key: int, h: float) -> bool:
	return h >= cfg.zl_roof_min_h and CityMeshKit.hash01(key, SALT + 5, 0) < cfg.zl_roof_share


## The shop hue of bay `bay` of wall `e` of building `key`.
static func shop_hue(key: int, e: int, bay: int) -> Color:
	var u := CityMeshKit.hash01(key, SALT + 6, e * 16 + bay)
	for i in SHOP_W.size():
		if u < SHOP_W[i]:
			return SHOP_HUES[i]
		u -= SHOP_W[i]
	return SHOP_HUES[0]


## The sign colour of building `key` wall `e`: its corporation colour (or the complement), else a neon palette colour.
static func sign_hue(cfg: CityConfig, key: int, e: int) -> Color:
	var pal := CityNeonKit.PALETTE[int(CityMeshKit.hash01(key, SALT + 7, e) * float(CityNeonKit.PALETTE.size())) % CityNeonKit.PALETTE.size()]
	return CityCorpColor.sign_color(cfg, key, CityMeshKit.hash01(key, SALT + 8, e), pal)


## The fade table for the shader, indexed by Cls (8 entries).
static func fades(cfg: CityConfig) -> PackedVector4Array:
	var f := PackedVector4Array()
	f.resize(CLASS_COUNT)
	f[Cls.STRIP] = cfg.zl_fade_strip
	f[Cls.ROOF] = cfg.zl_fade_roof
	f[Cls.STORE] = cfg.zl_fade_store
	f[Cls.BLADE] = cfg.zl_fade_blade
	f[Cls.PROPS] = cfg.zl_fade_props
	f[Cls.WET] = cfg.zl_fade_wet
	f[Cls.HAZE] = cfg.zl_fade_haze
	return f


## The fade of class `cls` at screen scale `ppb` (the shader's formula, for the CPU side and the tests).
static func fade_at(f: Vector4, ppb: float) -> float:
	var k := smoothstep(f.x, f.y, ppb)
	if f.w > f.z:
		k *= 1.0 - smoothstep(f.z, f.w, ppb)
	return k


## Street lots (streets and plazas) as a lookup, lot (Vector2i) -> true.
static func street_set(streets: Array, plazas: Array) -> Dictionary:
	var s := {}
	for st: Dictionary in streets:
		s[st["lot"]] = true
	for pz in plazas:
		s[pz["lot"] if pz is Dictionary else pz] = true
	return s


## The walls of prism `pr` that face a street lot and are wide enough: [{e, a, t, n, lw}] (a: start point, t: unit along, n: outward unit, lw: length), world X/Z.
static func street_walls(cfg: CityConfig, pr: Dictionary, street_at: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var poly: PackedVector2Array = pr["poly"]
	if poly.size() != 4:
		return out
	var c := (poly[0] + poly[1] + poly[2] + poly[3]) * 0.25
	var cell: Rect2i = pr["cell"]
	for e in 4:
		var a := poly[e]
		var b := poly[(e + 1) % 4]
		var lw := a.distance_to(b)
		if lw < cfg.zl_min_wall:
			continue
		var t := (b - a) / lw
		var n := t.orthogonal()
		if n.dot((a + b) * 0.5 - c) < 0.0:
			n = -n
		var w := (a + b) * 0.5 + n * cfg.lot_bu * 0.55
		var lot := CityIsoCamera.world_to_lot(cfg, Vector3(w.x, 0.0, w.y))
		var across := Vector2i(floori(lot.x), floori(lot.y))
		if cell.has_point(across) or not street_at.has(across):
			continue
		out.append({"e": e, "a": a, "t": t, "n": n, "lw": lw})
	return out


## The quads for the buildings of `prisms` whose centre lies in `area` (the far classes: strip, roof sign) and in `near` (the near classes: shop bays, blade signs, props, wet streaks, haze).
## `ground(lot: Vector2) -> float` is the terrain height. Deterministic: the same prisms give the same quads whatever the rects (a rect only selects).
static func plan(cfg: CityConfig, prisms: Array[Dictionary], street_at: Dictionary, ground: Callable, area: Rect2, near: Rect2) -> Array[Dictionary]:
	var quads: Array[Dictionary] = []
	for n in prisms.size():
		var pr: Dictionary = prisms[n]
		var ctr: Vector2 = pr["centre"]
		var in_area := area.has_point(ctr)
		var in_near := near.has_point(ctr)
		if not in_area and not in_near:
			continue
		var key := int(pr["key"])
		if key >= 7919 and key < 7919 + 64:
			continue
		if bool(pr.get("hq", false)):
			continue
		var walls := street_walls(cfg, pr, street_at)
		var neon := is_neon(cfg, key)
		var y0 := float(pr["y0"])
		var h := float(pr["h"])
		var first := true
		for w: Dictionary in walls:
			var e := int(w["e"])
			var kind := wall_kind(cfg, key, e)
			if in_area and kind == Wall.SHOP and first:
				_strip(cfg, quads, w, key, y0, n)
				first = false
			if in_near:
				_wall(cfg, quads, w, key, neon, y0, h, kind, n)
		if in_area and roof_on(cfg, key, h):
			_roof_sign(cfg, quads, pr, walls, key, neon, y0 + h, n)
	return quads


## The lit ground-floor strip of the first shop wall (the district zoom).
static func _strip(cfg: CityConfig, out: Array[Dictionary], w: Dictionary, key: int, y0: float, own: int) -> void:
	var e := int(w["e"])
	var hue := shop_hue(key, e, 0)
	var c := _em(hue, cfg.zl_gain_strip)
	var o := _wall_o(w, y0, cfg.zl_lift)
	_rect(out, o, _du(w), Vector3.UP, 0.25, float(w["lw"]) - 0.25, 0.25, 0.25 + cfg.zl_floor_h * 0.5, c, c * 0.5, Cls.STRIP, own)


## One street wall's near layer: shop bays or a shutter, the sign, an awning, a blade sign, the pavement, kerb, a lamp and the wet streaks.
static func _wall(cfg: CityConfig, out: Array[Dictionary], w: Dictionary, key: int, neon: bool, y0: float, h: float, kind: int, own: int) -> void:
	var e := int(w["e"])
	var lw := float(w["lw"])
	var o := _wall_o(w, y0, cfg.zl_lift)
	var du := _du(w)
	var nv := _nv(w)
	var fh := cfg.zl_floor_h
	var bays := maxi(1, int(lw / lerpf(cfg.zl_bay_w.x, cfg.zl_bay_w.y, CityMeshKit.hash01(key, SALT + 9, e))))
	var bw := lw / float(bays)
	var sign_c := sign_hue(cfg, key, e)
	var sc := _em(sign_c, cfg.zl_gain_neon) if neon else _em(sign_c, cfg.zl_gain_dim)
	var frame_c := sc if neon else _em(sign_c, cfg.zl_gain_dim * 0.7)
	for b in bays:
		var u0 := float(b) * bw + 0.1
		var u1 := float(b + 1) * bw - 0.1
		_rect(out, o, du, Vector3.UP, u0, u1, 0.0, fh, BOARD, BOARD, Cls.STORE, own)
		if kind == Wall.SHUTTER:
			var gc := Color(0.07, 0.07, 0.11)
			for r in 6:
				var v := 0.1 + float(r) * (fh - 0.2) / 6.0
				_rect(out, o, du, Vector3.UP, u0 + 0.05, u1 - 0.05, v, v + 0.07, gc, gc, Cls.STORE, own)
		elif kind == Wall.SHOP:
			var hue := shop_hue(key, e, b)
			var lit := _em(hue, cfg.zl_gain_window * (1.0 if neon else 0.7))
			var dim := lit * 0.45
			_rect(out, o + Vector3.UP * 0.0, du, Vector3.UP, u0 + 0.15, u1 - 0.15, 0.3, fh - 0.4, lit, dim, Cls.STORE, own)
			# Goods on two shelves: dark bars, with bright blocks in another hue on them.
			var alt := SHOP_HUES[int(CityMeshKit.hash01(key, SALT + 10, e * 16 + b) * 6.0) % 6]
			for sh in 2:
				var v := 0.55 + float(sh) * 0.55
				_rect(out, o, du, Vector3.UP, u0 + 0.15, u1 - 0.15, v, v + 0.07, dim * 0.4, dim * 0.4, Cls.STORE, own)
				for g in 3:
					var gu := u0 + 0.3 + float(g) * (u1 - u0 - 0.6) / 3.0 + CityMeshKit.hash01(key, SALT + 11, e * 256 + b * 16 + sh * 4 + g) * 0.15
					var gh := 0.15 + CityMeshKit.hash01(key, SALT + 12, e * 256 + b * 16 + sh * 4 + g) * 0.25
					_rect(out, o, du, Vector3.UP, gu, gu + 0.2, v + 0.07, v + 0.07 + gh, _em(alt, cfg.zl_gain_window * 0.8), _em(alt, cfg.zl_gain_window * 0.5), Cls.STORE, own)
			# Awning on every other bay: a slanted two-tone quad out over the window.
			if CityMeshKit.hash01(key, SALT + 13, e * 16 + b) < 0.5:
				var ac := _em(frame_c if neon else hue, cfg.zl_gain_awning)
				var ac2 := ac * 0.5
				var half := (u0 + u1) * 0.5
				_slant(out, o, du, nv, u0, half, fh - 0.35, fh - 0.75, cfg.zl_awning_d, ac, ac2, own)
				_slant(out, o, du, nv, half, u1, fh - 0.35, fh - 0.75, cfg.zl_awning_d, ac2, ac, own)
		# The sign board over the bay: dark board, a frame (neon or dim), a few glyph bars.
		var v0 := fh + 0.05
		var v1 := fh + cfg.zl_sign_h
		_rect(out, o, du, Vector3.UP, u0, u1, v0, v1, BOARD, BOARD, Cls.STORE, own)
		var fw := 0.06
		_rect(out, o, du, Vector3.UP, u0, u1, v0, v0 + fw, frame_c, frame_c, Cls.STORE, own)
		_rect(out, o, du, Vector3.UP, u0, u1, v1 - fw, v1, frame_c, frame_c, Cls.STORE, own)
		_rect(out, o, du, Vector3.UP, u0, u0 + fw, v0, v1, frame_c, frame_c, Cls.STORE, own)
		_rect(out, o, du, Vector3.UP, u1 - fw, u1, v0, v1, frame_c, frame_c, Cls.STORE, own)
		_glyphs(out, o, du, u0 + 0.2, u1 - 0.2, v0 + 0.15, v1 - 0.15, sc, key, e * 16 + b, Cls.STORE, own)
	# Blade sign: a board in the plane of the wall's normal, read along the street.
	if blade_on(cfg, key, e) and lw > cfg.zl_blade_size.x * 2.0:
		var bu := lw * (0.12 + 0.76 * CityMeshKit.hash01(key, SALT + 14, e))
		var bo := o + du * bu + Vector3.UP * cfg.zl_blade_foot
		var bdu := nv
		var bs := cfg.zl_blade_size
		var bc := _em(sign_c, cfg.zl_gain_neon) if neon else _em(sign_c, cfg.zl_gain_dim)
		_rect(out, bo, bdu, Vector3.UP, 0.0, bs.z, 0.0, bs.y, BOARD, BOARD, Cls.BLADE, own)
		var f2 := 0.07
		_rect(out, bo, bdu, Vector3.UP, 0.0, bs.z, 0.0, f2, bc, bc, Cls.BLADE, own)
		_rect(out, bo, bdu, Vector3.UP, 0.0, bs.z, bs.y - f2, bs.y, bc, bc, Cls.BLADE, own)
		_rect(out, bo, bdu, Vector3.UP, 0.0, f2, 0.0, bs.y, bc, bc, Cls.BLADE, own)
		_rect(out, bo, bdu, Vector3.UP, bs.z - f2, bs.z, 0.0, bs.y, bc, bc, Cls.BLADE, own)
		for g in 4:
			var gv := 0.3 + float(g) * (bs.y - 0.6) / 4.0
			var gw := bs.z * (0.35 + 0.45 * CityMeshKit.hash01(key, SALT + 15, e * 8 + g))
			_rect(out, bo, bdu, Vector3.UP, (bs.z - gw) * 0.5, (bs.z + gw) * 0.5, gv, gv + (bs.y - 0.6) / 4.0 * 0.6, bc * 0.85, bc * 0.85, Cls.BLADE, own)
		# Its bracket to the wall.
		_rect(out, bo, bdu, Vector3.UP, 0.0, bs.z, bs.y * 0.5 - 0.03, bs.y * 0.5 + 0.03, STEEL * 2.0, STEEL * 2.0, Cls.BLADE, own)
	# Wall clutter up the first floors: air-conditioning boxes with a vent line, a drain pipe near one end.
	var acs := 2 + int(CityMeshKit.hash01(key, SALT + 23, e) * 4.0)
	for k in acs:
		var au := lw * (0.15 + 0.7 * CityMeshKit.hash01(key, SALT + 24, e * 8 + k))
		var av := cfg.zl_floor_h + 1.6 + CityMeshKit.hash01(key, SALT + 25, e * 8 + k) * minf(h - cfg.zl_floor_h - 3.0, cfg.zl_clutter_h)
		if av < cfg.zl_floor_h + 1.0:
			continue
		var ao := o + Vector3(0.0, 0.0, 0.0) + _nv(w) * 0.18
		var ac := Color(0.13, 0.13, 0.20)
		_rect(out, ao, du, Vector3.UP, au, au + 0.9, av, av + 0.55, ac, ac, Cls.PROPS, own)
		var vc := Color(0.30, 0.30, 0.42)
		_rect(out, ao + _nv(w) * 0.02, du, Vector3.UP, au + 0.1, au + 0.8, av + 0.2, av + 0.26, vc, vc, Cls.PROPS, own)
	var pu := lw * (0.06 if CityMeshKit.hash01(key, SALT + 26, e) < 0.5 else 0.94)
	var pc := Color(0.14, 0.14, 0.22)
	_rect(out, o + _nv(w) * 0.1, du, Vector3.UP, pu - 0.07, pu + 0.07, 0.0, minf(h, cfg.zl_clutter_h + cfg.zl_floor_h), pc, pc, Cls.PROPS, own)
	# Pavement and kerb along the wall, flat on the ground.
	var wa: Vector2 = w["a"]
	var po := Vector3(wa.x, y0 + 0.05, wa.y)
	var tv := _du(w)
	var pw := 1.0
	_rect(out, po, tv, nv, 0.0, lw, 0.0, pw, Color(PAVE_K * 0.2, PAVE_K * 0.18, PAVE_K * 0.3), Color(PAVE_K * 0.2, PAVE_K * 0.18, PAVE_K * 0.3), Cls.PROPS, own)
	_rect(out, po + Vector3.UP * 0.01, tv, nv, 0.0, lw, pw, pw + cfg.zl_kerb_w, cfg.zl_kerb_color, cfg.zl_kerb_color, Cls.PROPS, own)
	# A lamp on the kerb on some walls: pole (two crossed boards), arm, head and its pool.
	if CityMeshKit.hash01(key, SALT + 16, e) < 1.0 / float(maxi(cfg.zl_lamp_every, 1)):
		var lu := lw * (0.15 + 0.7 * CityMeshKit.hash01(key, SALT + 17, e))
		var lp := po + tv * lu + nv * (pw + cfg.zl_kerb_w * 0.5)
		var hh := cfg.zl_lamp_h
		for dir: Vector3 in [tv, nv]:
			_rect(out, lp - dir * 0.06, dir, Vector3.UP, 0.0, 0.12, 0.0, hh, STEEL, STEEL, Cls.PROPS, own)
		var hc := _em(cfg.zl_lamp_color, 3.0)
		var hs := cfg.zl_lamp_head
		for dir: Vector3 in [tv, nv]:
			_rect(out, lp - dir * hs * 0.5, dir, Vector3.UP, 0.0, hs, hh - hs * 0.4, hh + hs * 0.4, hc, hc, Cls.PROPS, own)
		out.append_array(_pool(lp + Vector3.UP * 0.05, 3.2, Color(cfg.zl_lamp_color.r, cfg.zl_lamp_color.g, cfg.zl_lamp_color.b) * 0.55, Cls.PROPS, own))
	# Wet streaks: each lit shop window reflected on the street in front of it.
	if kind == Wall.SHOP:
		for b in bays:
			var u0 := float(b) * bw + 0.25
			var u1 := float(b + 1) * bw - 0.25
			var hue := shop_hue(key, e, b)
			var c0 := _em(hue, cfg.zl_wet_gain * (1.0 if neon else 0.6))
			var c1 := Color(0.0, 0.0, 0.0, 1.0)
			var wq := _rect_q(po + Vector3.UP * 0.02, tv, nv, u0, u1, pw + cfg.zl_kerb_w, pw + cfg.zl_kerb_w + cfg.zl_wet_len, c0, c1, Cls.WET, own)
			wq["mode"] = 2
			out.append(wq)
	# Haze: a low glow over the street in front of the wall.
	if CityMeshKit.hash01(key, SALT + 18, e) < 0.5:
		var hp := po + tv * lw * 0.5 + nv * 3.0 + Vector3.UP * cfg.zl_haze_h
		out.append_array(_pool(hp, 5.0, Color(cfg.zl_haze_color.r, cfg.zl_haze_color.g, cfg.zl_haze_color.b) * cfg.zl_haze_gain, Cls.HAZE, own))


## A roof sign: a board on two posts at the edge of a street wall (else the first edge), set back from it, frame lit only on a neon building.
static func _roof_sign(cfg: CityConfig, out: Array[Dictionary], pr: Dictionary, walls: Array[Dictionary], key: int, neon: bool, roof_y: float, own: int) -> void:
	var poly: PackedVector2Array = pr["poly"]
	var taper := float(pr.get("taper", 1.0))
	var c := (poly[0] + poly[1] + poly[2] + poly[3]) * 0.25
	var e := 0
	if not walls.is_empty():
		e = int((walls[int(CityMeshKit.hash01(key, SALT + 19, 0) * float(walls.size())) % walls.size()])["e"])
	var a := c + (poly[e] - c) * taper
	var b := c + (poly[(e + 1) % 4] - c) * taper
	var lw := a.distance_to(b)
	if lw < 2.0:
		return
	var t := (b - a) / lw
	var n := t.orthogonal()
	if n.dot((a + b) * 0.5 - c) < 0.0:
		n = -n
	var bw := minf(lw * 0.8, 6.5)
	var o := Vector3(a.x + t.x * (lw - bw) * 0.5 - n.x * 0.5, roof_y + 1.0, a.y + t.y * (lw - bw) * 0.5 - n.y * 0.5)
	var du := Vector3(t.x, 0.0, t.y)
	var bh := 2.4
	var hue := sign_hue(cfg, key, 4 + e)
	var sc := _em(hue, cfg.zl_gain_neon) if neon else _em(hue, cfg.zl_gain_dim)
	var board := _em(hue, 0.14)  # a tinted board, never black: it must not read as a hole at the district zoom
	_rect(out, o, du, Vector3.UP, 0.0, bw, 0.0, bh, board, board, Cls.ROOF, own)
	var fw := 0.1
	_rect(out, o, du, Vector3.UP, 0.0, bw, 0.0, fw, sc, sc, Cls.ROOF, own)
	_rect(out, o, du, Vector3.UP, 0.0, bw, bh - fw, bh, sc, sc, Cls.ROOF, own)
	_rect(out, o, du, Vector3.UP, 0.0, fw, 0.0, bh, sc, sc, Cls.ROOF, own)
	_rect(out, o, du, Vector3.UP, bw - fw, bw, 0.0, bh, sc, sc, Cls.ROOF, own)
	_glyphs(out, o, du, 0.4, bw - 0.4, 0.4, bh - 0.4, sc, key, 90 + e, Cls.ROOF, own)
	for pu: float in [0.3, bw - 0.3]:
		_rect(out, o - Vector3.UP * 1.0, du, Vector3.UP, pu - 0.05, pu + 0.05, 0.0, 1.0, STEEL, STEEL, Cls.ROOF, own)


## The world origin of a wall's coordinate frame: start point, lifted off the wall, at height `y`.
static func _wall_o(w: Dictionary, y: float, lift: float) -> Vector3:
	var a: Vector2 = w["a"]
	var n: Vector2 = w["n"]
	return Vector3(a.x + n.x * lift, y, a.y + n.y * lift)


static func _du(w: Dictionary) -> Vector3:
	var t: Vector2 = w["t"]
	return Vector3(t.x, 0.0, t.y)


static func _nv(w: Dictionary) -> Vector3:
	var n: Vector2 = w["n"]
	return Vector3(n.x, 0.0, n.y)


static func _em(c: Color, gain: float) -> Color:
	return Color(c.r * gain, c.g * gain, c.b * gain, 1.0)


## A quad `o + du * u + dv * v` over u0..u1, v0..v1; colour c0 at v0, c1 at v1.
static func _rect_q(o: Vector3, du: Vector3, dv: Vector3, u0: float, u1: float, v0: float, v1: float, c0: Color, c1: Color, cls: int, own: int) -> Dictionary:
	return {"pts": [o + du * u0 + dv * v0, o + du * u1 + dv * v0, o + du * u1 + dv * v1, o + du * u0 + dv * v1], "cols": [c0, c0, c1, c1], "mode": 0, "cls": cls, "own": own}


static func _rect(out: Array[Dictionary], o: Vector3, du: Vector3, dv: Vector3, u0: float, u1: float, v0: float, v1: float, c0: Color, c1: Color, cls: int, own: int) -> void:
	out.append(_rect_q(o, du, dv, u0, u1, v0, v1, c0, c1, cls, own))


## A slanted awning piece from height `y0` at the wall to `y1` at depth `d`, over u0..u1.
static func _slant(out: Array[Dictionary], o: Vector3, du: Vector3, nv: Vector3, u0: float, u1: float, y0: float, y1: float, d: float, c0: Color, c1: Color, own: int) -> void:
	var up := Vector3.UP
	out.append({"pts": [o + du * u0 + up * y0, o + du * u1 + up * y0, o + du * u1 + nv * d + up * y1, o + du * u0 + nv * d + up * y1], "cols": [c0, c1, c1, c0], "mode": 0, "cls": Cls.STORE, "own": own})


## 3 to 5 glyph bars (letters, hinted) in a sign: vertical strokes, some with a crossbar, at positions hashed from the building.
static func _glyphs(out: Array[Dictionary], o: Vector3, du: Vector3, u0: float, u1: float, v0: float, v1: float, c: Color, key: int, salt: int, cls: int, own: int) -> void:
	var n := 3 + int(CityMeshKit.hash01(key, SALT + 20, salt) * 3.0)
	var step := (u1 - u0) / float(n)
	if step < 0.12:
		return
	for g in n:
		var gu := u0 + float(g) * step
		var gw := minf(step * 0.55, 0.2)
		_rect(out, o, du, Vector3.UP, gu, gu + gw * 0.4, v0, v1, c, c, cls, own)
		if CityMeshKit.hash01(key, SALT + 21, salt * 8 + g) < 0.5:
			var gv := lerpf(v0, v1, 0.3 + 0.4 * CityMeshKit.hash01(key, SALT + 22, salt * 8 + g))
			_rect(out, o, du, Vector3.UP, gu, gu + gw, gv, gv + (v1 - v0) * 0.18, c, c, cls, own)


## A flat additive glow on the ground (8 triangles as degenerate quads): `col` at the centre, black at the rim.
static func _pool(centre: Vector3, radius: float, col: Color, cls: int, own: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var rim := Color(0.0, 0.0, 0.0, 1.0)
	var c0 := Color(col.r, col.g, col.b, 1.0)
	for k in 8:
		var a0 := TAU * float(k) / 8.0
		var a1 := TAU * float(k + 1) / 8.0
		var p0 := centre + Vector3(cos(a0), 0.0, sin(a0)) * radius
		var p1 := centre + Vector3(cos(a1), 0.0, sin(a1)) * radius
		out.append({"pts": [centre, p0, p1, centre], "cols": [c0, rim, rim, c0], "mode": 2, "cls": cls, "own": own})
	return out


## The solid mesh of the mode 0 quads (vertex colour = emission, UV2.x = class) or, with `glow`, the additive mesh of the mode 2 quads of class `glow_cls`; null when empty.
## PERF1: the same triangles, colours and UVs a SurfaceTool pass gave, written straight into packed arrays (a SurfaceTool call
## per vertex cost ~100 ms a street camera frame).
static func mesh(quads: Array[Dictionary], glow: bool, glow_cls: int = -1) -> ArrayMesh:
	return CityMeshKit.mesh_of_arrays(arrays(quads, glow, glow_cls))


## PERF3: mesh's surface arrays ([] when no quad matches; pure, a worker builds them).
static func arrays(quads: Array[Dictionary], glow: bool, glow_cls: int = -1) -> Array:
	var vs := PackedVector3Array()
	var cs := PackedColorArray()
	var u1 := PackedVector2Array()
	var u2 := PackedVector2Array()
	for q: Dictionary in quads:
		var is_glow := int(q["mode"]) == 2
		if is_glow != glow or (glow and int(q["cls"]) != glow_cls):
			continue
		var pts: Array = q["pts"]
		var cols: Array = q["cols"]
		var uv2 := Vector2(float(q["cls"]), float(q.get("fl", 0.0)))
		for i: int in CityMeshKit.QUAD_TRIS:
			vs.append(pts[i])
			cs.append(cols[i])
			u1.append(CityMeshKit.QUAD_UVS[i])
			u2.append(uv2)
	return CityMeshKit.tri_arrays(vs, cs, u1, u2)
