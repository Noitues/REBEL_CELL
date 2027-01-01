class_name CityStreetPlan
extends RefCounted
## ART zoom rules (docs ZOOM_RULES.md 2.1.4, 2.1.5, 2.3, section 3): the street-scale dressing of the real city as emissive quads, view only. Pure and seeded: every choice is a hash of the
## building's prism key (CityMeshKit.hash01 with salts 9820-9862), never an RNG stream and never the camera; the camera only decides which buildings are dressed and which small things the lens
## rule drops. Quads are the CityZoomPlan format ({"pts", "cols", "mode", "cls", "own"}), class = CityZoomPlan.Cls (TEXT = 7 here).
## Entry points for the lab sheets: `build_for_band(element, band, seed, cfg)`.

const TEXT_CLS := 7
const SALT := 9800
const EPS := 0.004
## The shipped city config: the signage words (B-107) live in its `zr_sign_words` / `zr_sign_small` (content, not code).
const SHIPPED: CityConfig = preload("res://content/config/city_config.tres")
## The pre-B-107 word pool (LEAFLET, ORBITAL, CHLORO, HOTEL ...), withdrawn by the designer ("is not good looking and should never pass
## a critical eye"); kept only so test_netrun_street_integrated can prove none of it is drawn any more. Never read by the plan.
const LEGACY_WORDS: Array[String] = ["LEAFLET", "HELIX", "CHLORO", "BIO-TEA", "PETAL", "SPORE BAR", "VIRIDIAN", "GENEBAR", "SOLACE RX", "NOODLE", "KARAOKE", "PAWN", "VOLTA", "HOTEL", "DATA", "PHARMA", "TEA", "BAR", "ARCADE", "ORBITAL"]
## A 3 x 5 pixel font, rows top to bottom as 3 bits (left bit first).
const GLYPHS := {
	"A": "010101111101101", "B": "110101110101110", "C": "011100100100011", "D": "110101101101110", "E": "111100110100111", "F": "111100110100100",
	"G": "011100101101011", "H": "101101111101101", "I": "111010010010111", "J": "001001001101010", "K": "101101110101101", "L": "100100100100111",
	"M": "101111111101101", "N": "110101101101101", "O": "010101101101010", "P": "110101110100100", "Q": "010101101110011", "R": "110101110101101",
	"S": "011100010001110", "T": "111010010010010", "U": "101101101101111", "V": "101101101101010", "W": "101101111111101", "X": "101101010101101",
	"Y": "101101010010010", "Z": "111001010100111", "0": "111101101101111", "1": "010110010010111", "2": "110001010100111", "3": "110001010001110",
	"4": "101101111001001", "5": "111100110001110", "6": "011100111101111", "7": "111001010010010", "8": "111101111101111", "9": "111101111001110",
	"-": "000000111000000", " ": "000000000000000"}


## The representative focus ppb of band `band` (centre of its range; Close = 1.25 x its edge).
static func band_ppb(cfg: CityConfig, band: int) -> float:
	var e := cfg.zr_band_edges
	match band:
		CityZoomRules.Band.CITY:
			return e.x * 0.6
		CityZoomRules.Band.DISTRICT:
			return (e.x + e.y) * 0.5
		CityZoomRules.Band.NEAR:
			return (e.y + e.z) * 0.5
		CityZoomRules.Band.STREET:
			return (e.z + e.w) * 0.5
	return e.w * 1.25


## The fade table (ppb in, ppb out) of the zr dressing classes, indexed by CityZoomPlan.Cls (and TEXT_CLS 7).
static func fades(cfg: CityConfig) -> PackedVector4Array:
	var f := PackedVector4Array()
	f.resize(CityZoomPlan.CLASS_COUNT)
	f[CityZoomPlan.Cls.ROOF] = Vector4(cfg.zr_band_edges.x, cfg.zr_band_edges.y, 0.0, 0.0)
	f[CityZoomPlan.Cls.STORE] = Vector4(cfg.zr_fade_store.x, cfg.zr_fade_store.y, 0.0, 0.0)
	f[CityZoomPlan.Cls.BLADE] = Vector4(cfg.zr_band_edges.y * 0.9, cfg.zr_band_edges.z * 0.9, 0.0, 0.0)
	f[CityZoomPlan.Cls.PROPS] = Vector4(cfg.zr_band_edges.y, cfg.zr_band_edges.z, 0.0, 0.0)
	f[CityZoomPlan.Cls.WET] = Vector4(cfg.zr_fade_road.x, cfg.zr_fade_road.y, 0.0, 0.0)
	f[TEXT_CLS] = Vector4(cfg.zr_fade_store.x * 0.8, cfg.zr_fade_store.y, 0.0, 0.0)
	# No pop as the zoom crosses into the Near band: CityZoomDress builds nothing below zr_band_edges.y, so no class may
	# already be (partly) in there; a class that would be whole by then fades in over the Near band instead.
	var built := cfg.zr_band_edges.y
	for i in f.size():
		var v := f[i]
		if v.y <= 0.0:
			continue
		if v.y <= built:
			v = Vector4(built, cfg.zr_band_edges.z, v.z, v.w)
		v.x = maxf(v.x, built)
		f[i] = v
	return f


## True when building `key` carries neon tube signage (1 in 3, docs 2.1.5).
static func is_neon(cfg: CityConfig, key: int) -> bool:
	return CityMeshKit.hash01(key, SALT + 30, 0) < cfg.zr_neon_share


## The text of fascia `bay` of wall `e` of building `key` (a hash of the ids) from `cfg`'s curated word pool (the shipped config
## when null; "" when the pool is empty).
static func fascia_text(key: int, e: int, bay: int, cfg: CityConfig = null) -> String:
	var words: PackedStringArray = (cfg if cfg != null else SHIPPED).zr_sign_words
	if words.is_empty():
		return ""
	return words[int(CityMeshKit.hash01(key, SALT + 31, e * 32 + bay) * float(words.size())) % words.size()]


## The sign word of fascia `bay` of wall `e` of building `key` that fits `room` BU at letter cell `cell`: fascia_text, else
## the next pool words in order until one fits; "" when none does (a sign never shows a word cut short).
static func fit_text(cfg: CityConfig, key: int, e: int, bay: int, cell: float, room: float) -> String:
	var words: PackedStringArray = cfg.zr_sign_words if not cfg.zr_sign_words.is_empty() else SHIPPED.zr_sign_words
	if words.is_empty():
		return ""
	var i0: int = words.find(fascia_text(key, e, bay, cfg))
	for k in words.size():
		var t: String = words[(maxi(i0, 0) + k) % words.size()]
		if text_width(t, cell) <= room:
			return t
	return ""


## The small shop board word of bay `bay` of wall `e` of building `key` (OPEN, MENU ...: `zr_sign_small`).
static func small_text(cfg: CityConfig, key: int, e: int, bay: int) -> String:
	var small: PackedStringArray = cfg.zr_sign_small if not cfg.zr_sign_small.is_empty() else SHIPPED.zr_sign_small
	if small.is_empty():
		return ""
	return small[int(CityMeshKit.hash01(key, SALT + 28, e * 64 + bay) * float(small.size())) % small.size()]


## The sign hue of bay `bay`: the building's corp colour or a palette colour (CityZoomPlan.sign_hue), a second hue for alternate bays (never more than 2 per building).
static func bay_hue(cfg: CityConfig, key: int, e: int, bay: int) -> Color:
	# round 4: the palette leans to the plate magenta / pink with cyan accents (a hash of the ids, per building and bay); the rest keep the corp / neon palette colour
	var pu := CityMeshKit.hash01(key, SALT + 34, bay + 3)
	if pu < cfg.zr_pink_share:
		return cfg.zr_pink_color
	if pu < cfg.zr_pink_share + cfg.zr_cyan_share:
		return cfg.zr_cyan_color
	var base := CityZoomPlan.sign_hue(cfg, key, e)
	if CityMeshKit.hash01(key, SALT + 32, bay) < 0.4:
		return CityZoomPlan.sign_hue(cfg, key, e + 4)
	return base


## The bay widths (BU) of a wall of length `lw`: each bay between zr_bay_w.x and .y (hash 9820), the last takes the remainder.
static func bay_widths(cfg: CityConfig, key: int, e: int, lw: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var u := 0.0
	var i := 0
	while u < lw - 0.01:
		var w := lerpf(cfg.zr_bay_w.x, cfg.zr_bay_w.y, CityMeshKit.hash01(key, SALT + 20, e * 64 + i))
		if lw - (u + w) < cfg.zr_bay_w.x * 0.6:
			w = lw - u
		out.append(w)
		u += w
		i += 1
	return out


## A glyph run list for `text` in a box: rects (u0, u1, v0, v1) in sign coordinates, cell size `cell`, starting at (u, v) (left, bottom). Letters are 3 cells wide plus a 1 cell gap.
static func text_rects(text: String, cell: float, u: float, v: float, max_w: float = INF) -> Array[Vector4]:
	var out: Array[Vector4] = []
	var cx := u
	for ch in text:
		if cx + 3.0 * cell > u + max_w:
			break
		var bits: String = GLYPHS.get(ch, GLYPHS[" "])
		for r in 5:
			var c := 0
			while c < 3:
				if bits[r * 3 + c] == "1":
					var c0 := c
					while c < 3 and bits[r * 3 + c] == "1":
						c += 1
					out.append(Vector4(cx + float(c0) * cell, cx + float(c) * cell, v + float(4 - r) * cell, v + float(5 - r) * cell))
				else:
					c += 1
		cx += 4.0 * cell
	return out


## The cell size (BU) of the fascia text of bay `bay` of wall `e` of building `key`: the letter (5 cells) is zr_text_h_bu tall (0.4-0.6 m at the defaults), a hash of the ids picks it in the range.
static func fascia_cell(cfg: CityConfig, key: int, e: int, bay: int) -> float:
	return lerpf(cfg.zr_text_h_bu.x, cfg.zr_text_h_bu.y, CityMeshKit.hash01(key, SALT + 33, e * 32 + bay)) / 5.0


## The glyph rects of `text`, or one bar the width of the text and two cells tall when `bars` (the letters are under the minimum pixel height).
static func _text_or_bar(text: String, cell: float, u: float, v: float, width: float, bars: bool) -> Array[Vector4]:
	if not bars:
		return text_rects(text, cell, u, v)
	var out: Array[Vector4] = []
	out.append(Vector4(u, u + width, v + cell * 1.5, v + cell * 3.5))
	return out


## The width (BU) the text needs at `cell`.
static func text_width(text: String, cell: float) -> float:
	return maxf(float(text.length()) * 4.0 * cell - cell, 0.0)


## The quads of every street-facing wall of the prisms of `prisms` (centre in `rect`), at focus screen scale `ppb`; `cam` (optional) drops what would sit in the lens. Deterministic per prism.
## `caps` counts blade signs / panels already placed (dictionary key "blade", "panel") so the per-frame caps hold.
static func plan(cfg: CityConfig, prisms: Array[Dictionary], street_at: Dictionary, ground: Callable, rect: Rect2, ppb: float, cam: CityIsoCamera = null, skip: Dictionary = {}) -> Array[Dictionary]:
	var quads: Array[Dictionary] = []
	var counts := {"blade": 0, "lamp": 0, "prop": 0, "small": 0, "roof": 0, "panel": 0}
	var order: Array = []
	for n in prisms.size():
		var pr: Dictionary = prisms[n]
		var c: Vector2 = pr["centre"]
		if not rect.has_point(c) or skip.has(n):
			continue
		var key := int(pr["key"])
		if key >= 7919 and key < 7919 + 64 or bool(pr.get("hq", false)):
			continue
		var origin := Vector2(cam.eye().x, cam.eye().z) if cam != null else rect.get_center()
		var d := (c - origin).length()
		order.append([d, key, n])
	order.sort()
	for o: Array in order:
		var n: int = o[2]
		var pr: Dictionary = prisms[n]
		var key := int(pr["key"])
		var walls := CityZoomPlan.street_walls(cfg, pr, street_at)
		var neon := is_neon(cfg, key)
		var y0 := float(pr["y0"])
		var h := float(pr["h"])
		counts["roof_e"] = int(walls[0]["e"]) if not walls.is_empty() else 0
		for w: Dictionary in walls:
			wall(cfg, quads, w, key, n, neon, y0, h, ppb, cam, counts)
	return quads


## One street wall: the continuous storefront band (bays, pilasters, fascia signs with text), the pavement and kerb, lamps, small props, a blade sign.
static func wall(cfg: CityConfig, out: Array[Dictionary], w_in: Dictionary, key: int, own: int, neon: bool, y0: float, h: float, ppb: float, cam: CityIsoCamera, counts: Dictionary) -> void:
	var w := _facing(w_in)
	var e := int(w["e"])
	var lw := float(w["lw"])
	var o := CityZoomPlan._wall_o(w, y0, cfg.zl_lift)
	var du := CityZoomPlan._du(w)
	var nv := CityZoomPlan._nv(w)
	var kind := CityZoomPlan.wall_kind(cfg, key, e)
	var fh := cfg.zr_shop_h_bu  # the ground floor (4.8 m)
	var widths := bay_widths(cfg, key, e, lw)
	var u := 0.0
	var wall_hue := bay_hue(cfg, key, e, 0)
	# The band's backing: one continuous plum panel the full length of the wall, so a frontage never has a hole in its brightest horizontal.
	var back := Color(0.045, 0.03, 0.075)
	_q(out, o, du, Vector3.UP, nv, 0.0, 0.0, lw, 0.0, fh, back, back, CityZoomPlan.Cls.STORE, own)
	for i in widths.size():
		var bw := widths[i]
		var u0 := u + cfg.zr_pilaster_bu
		var u1 := u + bw - cfg.zr_pilaster_bu
		u += bw
		if u1 - u0 < 0.4:
			continue
		var hue := bay_hue(cfg, key, e, i)
		var shop_c := CityZoomPlan.shop_hue(key, e, i)
		# pilaster
		var pil := Color(0.10, 0.08, 0.15)
		_q(out, o, du, Vector3.UP, nv, 1, u0 - cfg.zr_pilaster_bu, u0, 0.0, fh + cfg.zr_fascia_h, pil, pil, CityZoomPlan.Cls.STORE, own)
		var bkind := kind
		if kind == CityZoomPlan.Wall.BLANK:
			bkind = CityZoomPlan.Wall.SHUTTER
		var door := bkind == CityZoomPlan.Wall.SHOP and CityMeshKit.hash01(key, SALT + 21, e * 64 + i) < cfg.zr_door_share
		if bkind == CityZoomPlan.Wall.SHUTTER:
			var gc := Color(0.10, 0.09, 0.14)
			var seam := _em(hue, 0.35 if neon else 0.12)
			_q(out, o, du, Vector3.UP, nv, 1, u0, u1, 0.0, fh - 0.35, gc, gc, CityZoomPlan.Cls.STORE, own)
			for r in 7:
				var v := 0.15 + float(r) * (fh - 0.7) / 7.0
				_q(out, o, du, Vector3.UP, nv, 2, u0 + 0.04, u1 - 0.04, v, v + 0.05, seam, seam, CityZoomPlan.Cls.STORE, own)
		else:
			var glow := cfg.zr_gain_window * cfg.zr_band_gain * (1.25 if neon else 0.85)
			var lit := _em(shop_c, glow)
			var dim := lit * cfg.zr_win_top
			var lit_b := lit * cfg.zr_win_bot
			var wu0 := u0 + 0.08
			var wu1 := u1 - 0.08
			if door:
				var dw := minf(1.0, (wu1 - wu0) * 0.45)
				var dark := Color(0.02, 0.015, 0.035)
				_q(out, o, du, Vector3.UP, nv, 1, wu0, wu0 + dw, 0.0, 1.05, dark, dark, CityZoomPlan.Cls.STORE, own)
				var fr := _em(hue, 0.9 if neon else 0.3)
				_q(out, o, du, Vector3.UP, nv, 2, wu0, wu0 + 0.05, 0.0, 1.05, fr, fr, CityZoomPlan.Cls.STORE, own)
				_q(out, o, du, Vector3.UP, nv, 2, wu0 + dw - 0.05, wu0 + dw, 0.0, 1.05, fr, fr, CityZoomPlan.Cls.STORE, own)
				wu0 += dw + 0.06
			_q(out, o, du, Vector3.UP, nv, 1, wu0, wu1, 0.28, fh - 0.5, lit_b, dim, CityZoomPlan.Cls.STORE, own)
			# goods: two shelves with blocks; mullion
			var alt: Color = CityZoomPlan.SHOP_HUES[int(CityMeshKit.hash01(key, SALT + 22, e * 64 + i) * 6.0) % 6]
			for sh in 2:
				var v := 0.55 + float(sh) * 0.5
				_q(out, o, du, Vector3.UP, nv, 2, wu0, wu1, v, v + 0.05, dim * 0.3, dim * 0.3, CityZoomPlan.Cls.STORE, own)
				var gcount := int(maxf(2.0, floorf((wu1 - wu0) / 0.35)))
				for g in gcount:
					var gu := wu0 + 0.08 + (float(g) + CityMeshKit.hash01(key, SALT + 23, e * 4096 + i * 64 + sh * 16 + g) * 0.4) * (wu1 - wu0 - 0.2) / float(gcount)
					var gh := 0.12 + CityMeshKit.hash01(key, SALT + 24, e * 4096 + i * 64 + sh * 16 + g) * 0.22
					_q(out, o, du, Vector3.UP, nv, 3, gu, gu + 0.14, v + 0.05, v + 0.05 + gh, _em(alt, glow * 0.8 * cfg.zr_goods_k), _em(alt, glow * 0.6 * cfg.zr_goods_k), CityZoomPlan.Cls.STORE, own)
			var mid := (wu0 + wu1) * 0.5
			_q(out, o, du, Vector3.UP, nv, 3, mid - 0.025, mid + 0.025, 0.28, fh - 0.5, back, back, CityZoomPlan.Cls.STORE, own)
			# awning on half the bays, two-tone and slanted (neon rim on neon buildings)
			if CityMeshKit.hash01(key, SALT + 25, e * 64 + i) < 0.5:
				var ac := _em(hue if neon else shop_c, cfg.zl_gain_awning)
				CityZoomPlan._slant(out, o + nv * EPS * 4.0, du, nv, u0, (u0 + u1) * 0.5, fh - 0.5, fh - 0.85, cfg.zl_awning_d, ac, ac * 0.5, own)
				CityZoomPlan._slant(out, o + nv * EPS * 4.0, du, nv, (u0 + u1) * 0.5, u1, fh - 0.5, fh - 0.85, cfg.zl_awning_d, ac * 0.5, ac, own)
			# open / menu board on 1 in 4 bays
			if CityMeshKit.hash01(key, SALT + 26, e * 64 + i) < cfg.zr_open_share:
				var oc := _em(Color(1.0, 0.3, 0.2) if CityMeshKit.hash01(key, SALT + 27, i) < 0.5 else Color(0.2, 0.9, 1.0), cfg.zr_gain_text)
				var ccell := 0.045
				var otxt := small_text(cfg, key, e, i)
				var tw := text_width(otxt, ccell)
				for r: Vector4 in text_rects(otxt, ccell, wu1 - tw - 0.1, 0.35):
					_q(out, o, du, Vector3.UP, nv, 4, r.x, r.y, r.z, r.w, oc, oc, CityZoomPlan.Cls.STORE, own)
		# fascia sign: the sign board above the shop window (docs tier T5): lit box or neon tube frame, with text
		var v0 := fh - 0.3
		var v1 := v0 + cfg.zr_fascia_h
		var cell := fascia_cell(cfg, key, e, i)
		var txt := fit_text(cfg, key, e, i, cell, (u1 - u0) - 0.2)
		var tv0 := v0 + (cfg.zr_fascia_h - 5.0 * cell) * 0.5
		var need := text_width(txt, cell)
		# below the minimum text height in pixels the letters fall back to one glyph bar (a sign never shows unreadable specks)
		var bars := 5.0 * cell * ppb < cfg.zr_text_min_px
		var fc := _em(hue, cfg.zr_gain_neon * cfg.zr_fascia_gain)
		if neon:
			var board := Color(0.02, 0.015, 0.04)
			_q(out, o, du, Vector3.UP, nv, 5, u0, u1, v0, v1, board, board, CityZoomPlan.Cls.STORE, own)
			var fl_sid := CityZoomFlicker.sign_id(key, e, i)  # round 7: the neon tube frame and letters flicker (CityZoomFlicker)
			var fl_from := out.size()
			var fw := 0.05
			for sd: Array in [[u0, u1, v0, v0 + fw], [u0, u1, v1 - fw, v1], [u0, u0 + fw, v0, v1], [u1 - fw, u1, v0, v1]]:
				_q(out, o, du, Vector3.UP, nv, 6, sd[0], sd[1], sd[2], sd[3], fc, fc, CityZoomPlan.Cls.STORE, own)
			CityZoomFlicker.tag(out, fl_from, fl_sid)
			var tc := _em(hue.lerp(Color.WHITE, 0.35), cfg.zr_gain_text)
			var tu0 := (u0 + u1) * 0.5 - need * 0.5
			for r: Vector4 in _text_or_bar(txt, cell, tu0, tv0, need, bars):
				_q(out, o, du, Vector3.UP, nv, 7, r.x, r.y, r.z, r.w, tc, tc, TEXT_CLS, own)
				out[out.size() - 1]["fl"] = CityZoomFlicker.code(fl_sid, 0 if bars else int((r.x - tu0) / (4.0 * cell)))
		else:
			var face := _em(hue, cfg.zr_gain_box * cfg.zr_fascia_gain)
			_q(out, o, du, Vector3.UP, nv, 5, u0, u1, v0, v1, face, face * 0.8, CityZoomPlan.Cls.STORE, own)
			var tcol := Color(0.03, 0.02, 0.05)
			for r: Vector4 in _text_or_bar(txt, cell, (u0 + u1) * 0.5 - need * 0.5, tv0, need, bars):
				_q(out, o, du, Vector3.UP, nv, 7, r.x, r.y, r.z, r.w, tcol, tcol, TEXT_CLS, own)
		# hanging lanterns: a cord and 3 warm dots under the fascia on 1 in 5 bays
		if CityMeshKit.hash01(key, SALT + 29, e * 64 + i) < cfg.zr_lantern_share:
			var lc := _em(Color(1.0, 0.7, 0.3), 1.8)
			for k in 3:
				var lu := u0 + (float(k) + 0.5) * (u1 - u0) / 3.0
				var lz := nv * 0.35
				var base := o + du * lu + lz + Vector3.UP * (fh - 0.62)
				_q(out, base, du, Vector3.UP, nv, 8, -0.05, 0.05, 0.0, 0.14, lc, lc, CityZoomPlan.Cls.PROPS, own)
	# Pavement, gutter and kerb along the wall (flat on the ground), and the street props on it.
	var wa: Vector2 = w["a"]
	var po := Vector3(wa.x, y0 + 0.04, wa.y)
	var pw := cfg.zr_pave_w_bu
	var slab := Color(0.075, 0.062, 0.11)
	var gut := Color(0.02, 0.016, 0.035)
	_q(out, po, du, nv, Vector3.UP, 0, 0.0, lw, 0.0, pw, slab, slab * 0.8, CityZoomPlan.Cls.PROPS, own)
	_q(out, po + Vector3.UP * 0.004, du, nv, Vector3.UP, 0, 0.0, lw, pw, pw + 0.18, gut, gut, CityZoomPlan.Cls.PROPS, own)
	var kc := cfg.zl_kerb_color * 1.4 * cfg.zr_kerb_k
	_q(out, po + Vector3.UP * 0.008, du, nv, Vector3.UP, 0, 0.0, lw, pw - 0.06, pw + 0.0, kc, kc, CityZoomPlan.Cls.PROPS, own)
	# a lit shop spill on the pavement in front of lit bays
	if kind == CityZoomPlan.Wall.SHOP:
		var uu := 0.0
		for i in widths.size():
			var bw2 := widths[i]
			var sc := _em(CityZoomPlan.shop_hue(key, e, i), (0.22 if neon else 0.12) * cfg.zr_spill_k)
			var sq := CityZoomPlan._rect_q(po + Vector3.UP * 0.012, du, nv, uu + 0.2, uu + bw2 - 0.2, 0.0, pw, sc, Color(0, 0, 0, 1), CityZoomPlan.Cls.WET, own)
			sq["mode"] = 2
			out.append(sq)
			uu += bw2
	signs(cfg, out, w, key, own, y0, h, neon, ppb, cam, counts)
	lamps(cfg, out, w, key, own, y0, ppb, cam, counts)


## The upper sign tiers of one street wall (docs 2.1.5): T3 vertical blade (0.55 x 2.6 BU), T4 horizontal wall panel (2.4 x 0.9 BU) at floors 3-12, T2 roof sign (3.5 x 1.2 BU on posts) on roofs of at
## least zr_tier_roof_min_h. Shares and sizes are zr_tier_*; the caps per frame are zr_sign_caps (T2, T3, T4) over `counts` ("roof", "blade", "panel"); signs outside the frame (with `cam`) are not placed
## and do not count. Neon tube frame only on a `neon` building (1 in 3, zr_neon_share); the others are lit boxes at zr_lit_box_k of the tube gain. Never more than 2 hues per building (bay_hue). Deterministic.
static func signs(cfg: CityConfig, out: Array[Dictionary], w: Dictionary, key: int, own: int, y0: float, h: float, neon: bool, ppb: float, cam: CityIsoCamera, counts: Dictionary) -> void:
	var lw := float(w["lw"])
	var e := int(w["e"])
	var o := CityZoomPlan._wall_o(w, y0, cfg.zl_lift)
	var du := CityZoomPlan._du(w)
	var nv := CityZoomPlan._nv(w)
	var hue := bay_hue(cfg, key, e, 1)
	var gain := cfg.zr_gain_neon if neon else cfg.zr_gain_neon * cfg.zr_lit_box_k
	var fh := cfg.zr_shop_h_bu
	# T3 blade: a vertical board near one end of the wall, floors 2-8
	if lw > 2.0 and h > 8.0 and CityMeshKit.hash01(key, SALT + 40, e) < cfg.zr_tier_blade_share and int(counts["blade"]) < int(cfg.zr_sign_caps.y):
		var bu := lerpf(0.8, maxf(lw - 0.8 - cfg.zr_tier_blade_size.x, 0.8), CityMeshKit.hash01(key, SALT + 41, e))
		var bv := lerpf(fh + 1.0, maxf(minf(h - cfg.zr_tier_blade_size.y - 1.0, 14.0), fh + 1.0), CityMeshKit.hash01(key, SALT + 42, e))
		if _in_frame(cam, o + du * (bu + cfg.zr_tier_blade_size.x * 0.5) + Vector3.UP * (bv + cfg.zr_tier_blade_size.y * 0.5)):
			counts["blade"] = int(counts["blade"]) + 1
			var bsid := CityZoomFlicker.sign_id(key, e, 1)
			var bn0 := out.size()
			_board(cfg, out, o + nv * EPS * 8.0, du, nv, bu, bu + cfg.zr_tier_blade_size.x, bv, bv + cfg.zr_tier_blade_size.y, hue, gain, neon, own)
			if neon:
				CityZoomFlicker.tag(out, bn0 + 1, bsid)
			var cell := lerpf(cfg.zr_text_h_bu.x, cfg.zr_text_h_bu.y, 0.6) / 5.0
			# the blade stacks one letter a row: the word must fit the rows (as wide as 4 cells a letter)
			var txt := fit_text(cfg, key, e + 7, 0, cell, float(int(floorf((cfg.zr_tier_blade_size.y - 0.2) / (cell * 6.0)))) * 4.0 * cell)
			var tc := _em(hue.lerp(Color.WHITE, 0.35), cfg.zr_gain_text) if neon else Color(0.03, 0.02, 0.05)
			var rows := mini(txt.length(), int(floorf((cfg.zr_tier_blade_size.y - 0.2) / (cell * 6.0))))
			for r in rows:
				var v := bv + cfg.zr_tier_blade_size.y - 0.15 - float(r + 1) * cell * 6.0 + cell
				for rc: Vector4 in text_rects(txt.substr(r, 1), cell, bu + (cfg.zr_tier_blade_size.x - 3.0 * cell) * 0.5, v):
					_q(out, o + nv * EPS * 8.0, du, Vector3.UP, nv, 14, rc.x, rc.y, rc.z, rc.w, tc, tc, TEXT_CLS, own)
					if neon:
						out[out.size() - 1]["fl"] = CityZoomFlicker.code(bsid, r)
	# T4 wall panel: a horizontal board at floors 3-12
	if lw > cfg.zr_tier_panel_size.x + 0.6 and h > 7.0 and CityMeshKit.hash01(key, SALT + 43, e) < cfg.zr_tier_panel_share and int(counts["panel"]) < int(cfg.zr_sign_caps.z):
		var pu := lerpf(0.3, lw - cfg.zr_tier_panel_size.x - 0.3, CityMeshKit.hash01(key, SALT + 44, e))
		var pv := lerpf(fh + 2.0, maxf(minf(h - 2.0, 12.0), fh + 2.0), CityMeshKit.hash01(key, SALT + 45, e))
		if _in_frame(cam, o + du * (pu + cfg.zr_tier_panel_size.x * 0.5) + Vector3.UP * (pv + cfg.zr_tier_panel_size.y * 0.5)):
			counts["panel"] = int(counts["panel"]) + 1
			var ph := bay_hue(cfg, key, e, 2)
			var psid := CityZoomFlicker.sign_id(key, e, 2)
			var pn0 := out.size()
			_board(cfg, out, o + nv * EPS * 8.0, du, nv, pu, pu + cfg.zr_tier_panel_size.x, pv, pv + cfg.zr_tier_panel_size.y, ph, gain, neon, own)
			if neon:
				CityZoomFlicker.tag(out, pn0 + 1, psid)  # the tube frame (the first quad is the dark board)
			var pcell := lerpf(cfg.zr_text_h_bu.x, cfg.zr_text_h_bu.y, 0.8) / 5.0
			var ptxt := fit_text(cfg, key, e + 11, 0, pcell, cfg.zr_tier_panel_size.x - 0.3)
			var pneed := text_width(ptxt, pcell)
			var ptc := _em(ph.lerp(Color.WHITE, 0.35), cfg.zr_gain_text) if neon else Color(0.03, 0.02, 0.05)
			var ptu0 := pu + (cfg.zr_tier_panel_size.x - pneed) * 0.5
			for rc: Vector4 in text_rects(ptxt, pcell, ptu0, pv + (cfg.zr_tier_panel_size.y - 5.0 * pcell) * 0.5):
				_q(out, o + nv * EPS * 8.0, du, Vector3.UP, nv, 14, rc.x, rc.y, rc.z, rc.w, ptc, ptc, TEXT_CLS, own)
				if neon:
					out[out.size() - 1]["fl"] = CityZoomFlicker.code(psid, int((rc.x - ptu0) / (4.0 * pcell)))
	# T2 roof sign: on posts above the roof edge of a tall building (first wall only, so one per building)
	if h >= cfg.zr_tier_roof_min_h and e == int(counts.get("roof_e", 0)) and lw > cfg.zr_tier_roof_size.x + 0.4 and CityMeshKit.hash01(key, SALT + 46, 0) < cfg.zr_tier_roof_share and int(counts["roof"]) < int(cfg.zr_sign_caps.x):
		var ru := (lw - cfg.zr_tier_roof_size.x) * CityMeshKit.hash01(key, SALT + 47, 0)
		var rv := h + 0.75
		if _in_frame(cam, o + du * (ru + cfg.zr_tier_roof_size.x * 0.5) + Vector3.UP * (rv + cfg.zr_tier_roof_size.y * 0.5)):
			counts["roof"] = int(counts["roof"]) + 1
			var rh := bay_hue(cfg, key, e, 3)
			var rsid := CityZoomFlicker.sign_id(key, e, 3)
			var post := Color(0.10, 0.09, 0.15)
			for pu2: float in [ru + 0.2, ru + cfg.zr_tier_roof_size.x - 0.28]:
				_q(out, o + nv * 0.1, du, Vector3.UP, nv, 12, pu2, pu2 + 0.08, h, rv, post, post, CityZoomPlan.Cls.ROOF, own)
			var ro := o + nv * 0.15
			var rn0 := out.size()
			_board(cfg, out, ro, du, nv, ru, ru + cfg.zr_tier_roof_size.x, rv, rv + cfg.zr_tier_roof_size.y, rh, gain, neon, own, CityZoomPlan.Cls.ROOF)
			if neon:
				CityZoomFlicker.tag(out, rn0 + 1, rsid)
			var rcell := lerpf(cfg.zr_text_h_bu.x, cfg.zr_text_h_bu.y, 1.0) / 5.0 * 2.0
			var rtxt := fit_text(cfg, key, e + 13, 0, rcell, cfg.zr_tier_roof_size.x - 0.3)
			var rneed := text_width(rtxt, rcell)
			var rtc := _em(rh.lerp(Color.WHITE, 0.35), cfg.zr_gain_text) if neon else Color(0.03, 0.02, 0.05)
			var rtu0 := ru + (cfg.zr_tier_roof_size.x - rneed) * 0.5
			for rc: Vector4 in text_rects(rtxt, rcell, rtu0, rv + (cfg.zr_tier_roof_size.y - 5.0 * rcell) * 0.5):
				_q(out, ro, du, Vector3.UP, nv, 14, rc.x, rc.y, rc.z, rc.w, rtc, rtc, TEXT_CLS, own)
				if neon:
					out[out.size() - 1]["fl"] = CityZoomFlicker.code(rsid, int((rc.x - rtu0) / (4.0 * rcell)))


## A sign board: a dark back with a lit face (a lit box at `gain`), or on a neon building a dark board with a tube frame.
static func _board(cfg: CityConfig, out: Array[Dictionary], o: Vector3, du: Vector3, nv: Vector3, u0: float, u1: float, v0: float, v1: float, hue: Color, gain: float, neon: bool, own: int, cls: int = CityZoomPlan.Cls.BLADE) -> void:
	var fc := _em(hue, gain)
	if neon:
		var board := Color(0.02, 0.015, 0.04)
		_q(out, o, du, Vector3.UP, nv, 10, u0, u1, v0, v1, board, board, cls, own)
		var fw := 0.05
		for sd: Array in [[u0, u1, v0, v0 + fw], [u0, u1, v1 - fw, v1], [u0, u0 + fw, v0, v1], [u1 - fw, u1, v0, v1]]:
			_q(out, o, du, Vector3.UP, nv, 11, sd[0], sd[1], sd[2], sd[3], fc, fc, cls, own)
	else:
		_q(out, o, du, Vector3.UP, nv, 10, u0, u1, v0, v1, fc, fc * 0.8, cls, own)


## True when the world point `p` projects inside the frame (always true without a camera).
static func _in_frame(cam: CityIsoCamera, p: Vector3) -> bool:
	if cam == null:
		return true
	var sp := cam.project(p)
	return sp != Vector2.INF and sp.x > cam.viewport.x * 0.03 and sp.x < cam.viewport.x * 0.97 and sp.y > -cam.viewport.y * 0.2 and sp.y < cam.viewport.y * 1.0


## Street lamps along the kerb of a wall: real scale with the minimum-pixel rule (pole 7 m, head 0.8 x 0.3 m), spacing zr_lamp_every_bu with a hash jitter, 1 in 12 out, none within the lens.
static func lamps(cfg: CityConfig, out: Array[Dictionary], w: Dictionary, key: int, own: int, y0: float, ppb: float, cam: CityIsoCamera, counts: Dictionary) -> void:
	var lw := float(w["lw"])
	var e := int(w["e"])
	var wa: Vector2 = w["a"]
	var tv := CityZoomPlan._du(w)
	var nv := CityZoomPlan._nv(w)
	var po := Vector3(wa.x, y0 + 0.04, wa.y)
	var count := int(floorf(lw / cfg.zr_lamp_every_bu))
	for i in count:
		if int(counts["lamp"]) >= cfg.zr_lamp_cap:
			return
		var u := (float(i) + 0.5 + (CityMeshKit.hash01(key, SALT + 60, e * 64 + i) - 0.5) * 0.5) * lw / float(count)
		var lp := po + tv * u + nv * (cfg.zr_pave_w_bu - 0.1)
		if cam != null and (CityZoomOcclude.lens_suppress(cfg, cam, lp, Vector2(0.2, cfg.zr_lamp_h_bu)) or CityZoomOcclude.in_push_zone(cfg, cam, lp, 20.0)):
			continue
		counts["lamp"] = int(counts["lamp"]) + 1
		var out_ := CityMeshKit.hash01(key, SALT + 61, e * 64 + i) < cfg.zr_lamp_outage
		var pw_ := CityZoomRules.min_px_size(0.08, cfg.zr_min_px.y, ppb)
		var hh := cfg.zr_lamp_h_bu
		var steel := Color(0.12, 0.11, 0.18)
		for dir: Vector3 in [tv, nv]:
			CityZoomPlan._rect(out, lp - dir * pw_ * 0.5, dir, Vector3.UP, 0.0, pw_, 0.0, hh, steel, steel, CityZoomPlan.Cls.PROPS, own)
		# the arm toward the street and the luminaire (box 0.8 x 0.3 m)
		var hs := CityZoomRules.min_px_size(cfg.zr_lamp_head_bu.x, cfg.zr_min_px.x, ppb)
		var ht := CityZoomRules.min_px_size(cfg.zr_lamp_head_bu.y, cfg.zr_min_px.x, ppb)
		var arm := lp + nv * 0.1
		CityZoomPlan._rect(out, arm, nv, Vector3.UP, 0.0, 0.35, hh - pw_, hh, steel, steel, CityZoomPlan.Cls.PROPS, own)
		var hc := Color(0.04, 0.035, 0.05) if out_ else _em(cfg.zl_lamp_color, 3.2)
		var hp := lp + nv * 0.3
		for dir: Vector3 in [tv, nv]:
			CityZoomPlan._rect(out, hp - dir * hs * 0.5, dir, Vector3.UP, 0.0, hs, hh - ht, hh, hc, hc, CityZoomPlan.Cls.PROPS, own)
		if not out_:
			out.append_array(CityZoomPlan._pool(lp + nv * 0.8 + Vector3.UP * 0.05, cfg.zr_pool_r_bu, Color(cfg.zl_lamp_color.r, cfg.zl_lamp_color.g, cfg.zl_lamp_color.b) * cfg.zr_pool_gain, CityZoomPlan.Cls.PROPS, own))


## One flat or upright quad of a wall frame: `layer` offsets it along the normal (EPS each) against z-fighting.
static func _q(out: Array[Dictionary], o: Vector3, du: Vector3, dv: Vector3, nv: Vector3, layer: Variant, u0: float, u1: float, v0: float, v1: float, c0: Color, c1: Color, cls: int, own: int) -> void:
	var lift := nv * EPS * float(layer if layer is int or layer is float else 0)
	out.append(CityZoomPlan._rect_q(o + lift, du, dv, u0, u1, v0, v1, c0, c1, cls, own))


static func _em(c: Color, gain: float) -> Color:
	return Color(c.r * gain, c.g * gain, c.b * gain, 1.0)


## A lab entry for the per-element LOD sheets: the quads of one `element` ("storefront", "fascia", "lamp", "text") at band `band`, seeded by `seed`. One instance on a wall of 9 BU
## at the origin (wall along +X, outward normal +Z, ground y 0). Bands below the element's first band return nothing.
static func build_for_band(element: StringName, band: int, seed: int, cfg: CityConfig) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var ppb := band_ppb(cfg, band)
	var w := {"e": 0, "a": Vector2.ZERO, "t": Vector2(1.0, 0.0), "n": Vector2(0.0, 1.0), "lw": 9.0}
	var counts := {"blade": 0, "lamp": 0, "prop": 0, "small": 0, "roof": 0, "panel": 0}
	match element:
		&"storefront", &"fascia":
			if band >= CityZoomRules.Band.NEAR:
				wall(cfg, out, w, seed, 0, is_neon(cfg, seed), 0.0, 20.0, ppb, null, counts)
		&"lamp":
			if band >= CityZoomRules.Band.DISTRICT:
				lamps(cfg, out, w, seed, 0, 0.0, ppb, null, counts)
		&"text":
			if band >= CityZoomRules.Band.NEAR:
				var c := Color(1, 1, 1, 1)
				for r: Vector4 in text_rects(fascia_text(seed, 0, 0, cfg), 0.09, 0.0, 0.0):
					out.append(CityZoomPlan._rect_q(Vector3.ZERO, Vector3.RIGHT, Vector3.UP, r.x, r.y, r.z, r.w, c, c, TEXT_CLS, 0))
	return out


## The wall seen from outside reads left to right: when its tangent runs the other way (right = -n x up), the frame starts at the far end and runs back.
static func _facing(w: Dictionary) -> Dictionary:
	var t: Vector2 = w["t"]
	var n: Vector2 = w["n"]
	var right := (-Vector3(n.x, 0.0, n.y)).cross(Vector3.UP)
	if Vector3(t.x, 0.0, t.y).dot(right) >= 0.0:
		return w
	var a: Vector2 = w["a"]
	var f := w.duplicate()
	f["a"] = a + t * float(w["lw"])
	f["t"] = -t
	return f
