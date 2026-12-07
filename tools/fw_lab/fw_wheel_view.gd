class_name FwWheelView
extends Control
## FW1 lab: the four-wedge wheel (direction A) rebuilt from one still's _state.json, drawn in canvas coordinates of the 1920x1080
## capture. Fixed states only, no rules engine. Ours wedges = paint on torn paper (FwWedgePaint) with drips (FwDripPass); corp
## wedges = clinical plates; ARCHES forecast pen lines, THREAT scan ring, needles, tags, hit flash and chromatic shake come from
## the state. Geometry, palette and knobs are read from FwKit (port_params.json); nothing is typed here that the kit names.
## Views never change state: this one only draws.

const DIM_ALPHA := 0.6
const SEED_BASE := 7001
const ICON_SIZE_PX := 96.0
const NUMBER_FS := 58
const NUMBER_RADIAL_PX := 26.0
const NUMBER_TANGENT_PX := 44.0
const HUB_BLOB_R := 118.0
const HUB_BLOB_WOBBLE := 9.0
const PLATE_EDGE_ALPHA := 0.55
const ARCH_SEGMENTS := 14
const CHIP_W := 56.0
const CHIP_H := 48.0
const FLASH_GLOW_PX := 14.0
const FLASH_LINE_PX := 5.0
const SCAN_RING_R := 70.0
const SPECK_PER_WEDGE_FALLBACK := 46

var state: Dictionary = {}
var still_name: String = ""
var _bakes: Dictionary = {}   ## wedge index -> FwWedgePaint bake
var _drips: Array[Dictionary] = []
var _centre: Vector2 = Vector2(960, 468)
var _r0: float = 146.0
var _r1: float = 372.0
var _f_num: Font
var _f_mono: Font
var _f_pen: Font
var _f_ui: Font


## Loads the still's state and bakes the paint and drips. Returns false when the kit has no such still.
func build(p_still: String) -> bool:
	still_name = p_still
	state = FwKit.still_state(p_still)
	if state.is_empty():
		return false
	var g: Dictionary = state.get("geometry", {})
	_centre = Vector2(float(g.get("cx", 960)), float(g.get("cy", 468)))
	_r0 = float(g.get("R0", 146))
	_r1 = float(g.get("R1", 372))
	_f_num = FwKit.font("Anton-Regular")
	_f_mono = FwKit.font("ShareTechMono-Regular")
	_f_pen = FwKit.font("PermanentMarker-Regular")
	_f_ui = FwKit.font("IBMPlexSansCondensed-Medium")
	_bakes.clear()
	_drips.clear()
	for w: Dictionary in state.get("wedges", []):
		if String(w["side"]) != "ours":
			continue
		var idx: int = int(w["index"])
		var bk: Dictionary = FwWedgePaint.bake(_centre, float(w["angle_deg"]), String(w["type"]), SEED_BASE + idx * 31)
		bk["tex"] = ImageTexture.create_from_image(bk["image"])
		_bakes[idx] = bk
		for d in FwDripPass.for_wedge(bk, SEED_BASE + idx * 77):
			var dd: Dictionary = d
			dd["wedge"] = idx
			_drips.append(dd)
	size = Vector2(1920, 1080)
	queue_redraw()
	return true


## Number of drips baked (tests).
func drip_count() -> int:
	return _drips.size()


## Number of baked ours wedges (tests).
func baked_count() -> int:
	return _bakes.size()


## The baked drips (tests / reports).
func drips() -> Array[Dictionary]:
	return _drips


func _pal(key: String, fallback: String) -> Color:
	return Color(str(FwKit.v(["wheel", "palette", key], fallback)))


func _pt(r: float, ang_deg: float) -> Vector2:
	var a: float = deg_to_rad(ang_deg)
	return _centre + Vector2(cos(a), sin(a)) * r


func _sector(r_in: float, r_out: float, a_deg: float, half_deg: float, grow: float = 0.0) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var n: int = 12
	for i in n + 1:
		pts.append(_pt(r_out + grow, a_deg - half_deg + 2.0 * half_deg * float(i) / float(n)))
	for i in n + 1:
		pts.append(_pt(r_in - grow, a_deg + half_deg - 2.0 * half_deg * float(i) / float(n)))
	return pts


func _draw() -> void:
	if state.is_empty():
		return
	var cam: float = float(state.get("camera_scale", 1.0))
	if cam != 1.0:
		var fp: Vector2 = _focus_point()
		draw_set_transform_matrix(Transform2D(0.0, Vector2(cam, cam), 0.0, fp - fp * cam))
	draw_rect(Rect2(Vector2.ZERO, size), _pal("bg", "#07090d"))
	_draw_rim()
	var wedges: Array = state.get("wedges", [])
	for w: Dictionary in wedges:
		if String(w["side"]) == "ours":
			var bk: Dictionary = _bakes.get(int(w["index"]), {})
			if not bk.is_empty():
				draw_texture(bk["tex"] as Texture2D, Vector2(bk["off"]))
		else:
			_draw_plate(w)
	for d in _drips:
		FwDripPass.draw_drip(self, d)
	_draw_specks()
	for w: Dictionary in wedges:
		_draw_wedge_content(w)
	_draw_dim()
	_draw_hub()
	if not still_name.begins_with("idle_clean"):
		_draw_arches()
	_draw_scan_and_flash()
	_draw_tags()
	_draw_needles()
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_dim() -> void:
	## SEND IT stills dim every wedge that is not part of an active step (the reference shows the acting wedges at full light).
	if not still_name.begins_with("mid_sendit"):
		return
	var live: Dictionary = {}
	for s: Dictionary in state.get("active_steps", []):
		live[int(s["wedge"])] = true
	for w: Dictionary in state.get("wedges", []):
		if live.has(int(w["index"])):
			continue
		draw_colored_polygon(_sector(_r0 - 3.0, _r1 + 8.0, float(w["angle_deg"]), 15.6), Color(0.02, 0.03, 0.05, DIM_ALPHA))


func _focus_point() -> Vector2:
	var steps: Array = state.get("active_steps", [])
	if steps.is_empty():
		return _centre
	var wi: int = int((steps[steps.size() - 1] as Dictionary).get("wedge", 0))
	for w: Dictionary in state.get("wedges", []):
		if int(w["index"]) == wi:
			return _pt(float(state.get("geometry", {}).get("RA", {}).get("icon", 306)), float(w["angle_deg"]))
	return _centre


func _draw_rim() -> void:
	var rim_fill: Color = Color("#0b0e13")
	var rim_stroke: Color = Color("#232b36")
	draw_circle(_centre, _r1 + 6.0, rim_fill)
	draw_arc(_centre, _r1 + 6.0, 0.0, TAU, 96, rim_stroke, 10.0, true)
	draw_circle(_centre, _r0 - 3.0, Color("#07090d"))


func _draw_plate(w: Dictionary) -> void:
	var a: float = float(w["angle_deg"])
	var half: float = float(w.get("half_angle_diecut_deg", 15.4)) - 0.6
	var col: Color = FwKit.type_colour(String(w["type"]))
	var poly: PackedVector2Array = _sector(_r0 + 2.0, _r1 - 1.0, a, half)
	draw_colored_polygon(poly, _pal("plate", "#0c141b"))
	# lighter inner gradient band toward the rim, the plate2 tone
	var band: PackedVector2Array = _sector(_r0 + 60.0, _r1 - 3.0, a, half - 0.8)
	draw_colored_polygon(band, Color(_pal("plate2", "#11202a"), 0.55))
	# type-coloured rim arc and a hairline sector outline
	var arc_pts := PackedVector2Array()
	for i in 13:
		arc_pts.append(_pt(_r1 - 7.0, a - half + 2.0 * half * float(i) / 12.0))
	draw_polyline(arc_pts, Color(col, PLATE_EDGE_ALPHA), 3.0, true)
	var out := PackedVector2Array(poly)
	out.append(poly[0])
	draw_polyline(out, Color(_pal("hair", "#2fd6ff"), 0.22), 1.5, true)
	# the small type label ("ATK" / "DEF" / "HEAL" / "STS")
	var lab: String = {"ATTACK": "ATK", "DEFEND": "DEF", "HEAL": "HEAL", "STATUS": "STS"}.get(String(w["type"]), "")
	var lp: Vector2 = _pt(_r1 - 30.0, a + 9.0)
	draw_string(_f_mono, lp - Vector2(14.0, -4.0), lab, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(col, 0.75))


func _icon_ink(w: Dictionary) -> Color:
	if String(w["side"]) == "ours":
		return _pal("ink", "#0b0a10")
	return FwKit.type_colour(String(w["type"]))


func _draw_wedge_content(w: Dictionary) -> void:
	var a: float = float(w["angle_deg"])
	var ra: Dictionary = state.get("geometry", {}).get("RA", {})
	var ic: Vector2 = _pt(float(ra.get("icon", 306)), a)
	var ink: Color = _icon_ink(w)
	if bool(w.get("jammed", false)):
		ink = Color(_pal("dim", "#7d8898"), 0.9)
	_draw_type_icon(String(w["type"]), ic, ICON_SIZE_PX, ink)
	# value number: stencil white with ink outline, inward and clockwise of the icon
	var rad_dir: Vector2 = Vector2(cos(deg_to_rad(a)), sin(deg_to_rad(a)))
	var tan_dir: Vector2 = Vector2(-rad_dir.y, rad_dir.x)
	var np: Vector2 = ic - rad_dir * NUMBER_RADIAL_PX + tan_dir * NUMBER_TANGENT_PX
	var txt: String = str(int(w.get("acts", 0))) if bool(w.get("jammed", false)) else str(maxi(int(w.get("acts", 1)), 1))
	var tsz: Vector2 = _f_num.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, NUMBER_FS)
	var base: Vector2 = np - Vector2(tsz.x * 0.5, -tsz.y * 0.32)
	draw_string_outline(_f_num, base, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, NUMBER_FS, 8, _pal("ink", "#0b0a10"))
	draw_string(_f_num, base, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, NUMBER_FS, _pal("paper", "#f4efe2"))
	# hp chip (and block chip) on the wedge axis, tangent offset
	var hp: Vector2 = _pt(float(ra.get("hp", 180)) + 14.0, a) - tan_dir * 6.0
	_draw_chip(hp, str(int(w.get("hp", 0))), Color(_pal("hair", "#2fd6ff"), 0.9), "")
	if int(w.get("block", 0)) > 0:
		_draw_chip(hp + tan_dir * 60.0, str(int(w["block"])), FwKit.type_colour("DEFEND"), "shield")


func _draw_chip(p: Vector2, txt: String, edge: Color, glyph: String) -> void:
	var r := Rect2(p - Vector2(CHIP_W, CHIP_H) * 0.5, Vector2(CHIP_W, CHIP_H) * Vector2(0.62, 0.7) if glyph == "" else Vector2(CHIP_W, CHIP_H) * Vector2(1.0, 0.8))
	r.position = p - r.size * 0.5
	draw_rect(r, Color(0.04, 0.07, 0.1, 0.92))
	draw_rect(r, edge, false, 2.0)
	var fs: int = 26
	var tx: float = r.position.x + r.size.x * (0.5 if glyph == "" else 0.66)
	var tsz: Vector2 = _f_ui.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	draw_string(_f_ui, Vector2(tx - tsz.x * 0.5, r.position.y + r.size.y * 0.5 + tsz.y * 0.3), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.92, 0.95, 1.0))
	if glyph == "shield":
		_draw_type_icon("DEFEND", Vector2(r.position.x + r.size.x * 0.28, r.position.y + r.size.y * 0.5), 24.0, edge)


func _draw_type_icon(type_: String, c: Vector2, s: float, col: Color) -> void:
	match type_:
		"ATTACK":
			var pts: Array = [
				[Vector2(-0.09, 0.22), Vector2(-0.09, -0.34), Vector2(0.0, -0.5), Vector2(0.09, -0.34), Vector2(0.09, 0.22)],
				[Vector2(-0.24, 0.22), Vector2(0.24, 0.22), Vector2(0.24, 0.31), Vector2(-0.24, 0.31)],
				[Vector2(-0.05, 0.31), Vector2(0.05, 0.31), Vector2(0.05, 0.5), Vector2(-0.05, 0.5)]]
			var xf := Transform2D(deg_to_rad(45.0), c)
			for poly: Array in pts:
				var pp := PackedVector2Array()
				for v: Vector2 in poly:
					pp.append(xf * (v * s))
				draw_colored_polygon(pp, col)
		"DEFEND":
			var sh := PackedVector2Array([Vector2(-0.38, -0.44), Vector2(0.38, -0.44), Vector2(0.38, 0.04), Vector2(0.0, 0.5), Vector2(-0.38, 0.04)])
			var pp2 := PackedVector2Array()
			for v2: Vector2 in sh:
				pp2.append(c + v2 * s)
			draw_colored_polygon(pp2, col)
		"HEAL":
			var t: float = 0.17
			draw_rect(Rect2(c + Vector2(-t, -0.46) * s, Vector2(2.0 * t, 0.92) * s), col)
			draw_rect(Rect2(c + Vector2(-0.46, -t) * s, Vector2(0.92, 2.0 * t) * s), col)
		_:
			draw_circle(c, s * 0.22, col)
			for i in 8:
				var a: float = TAU * float(i) / 8.0
				draw_circle(c + Vector2(cos(a), sin(a)) * s * 0.36, s * 0.08, col)
				draw_line(c, c + Vector2(cos(a), sin(a)) * s * 0.34, col, s * 0.06)


func _draw_specks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED_BASE
	var n: int = int(FwKit.f(["wheel", "style", "speck"], float(SPECK_PER_WEDGE_FALLBACK)))
	for w: Dictionary in state.get("wedges", []):
		if String(w["side"]) != "ours":
			continue
		var hues: Array = FwKit.v(["wheel", "dv8_spray_hues", String(w["type"])], [])
		for i in n:
			var a: float = float(w["angle_deg"]) + (rng.randf() * 2.0 - 1.0) * 19.0
			var r: float = lerpf(_r0 + 6.0, _r1 + 38.0, rng.randf())
			var col: Color = Color(str(hues[rng.randi() % maxi(hues.size(), 1)])) if not hues.is_empty() else Color.WHITE
			draw_circle(_pt(r, a), lerpf(0.8, 3.2, rng.randf() * rng.randf()), Color(col, 0.85))


func _draw_hub() -> void:
	var pts := PackedVector2Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED_BASE + 5
	var n: int = 40
	for i in n:
		var a: float = TAU * float(i) / float(n)
		pts.append(_centre + Vector2(cos(a), sin(a)) * (HUB_BLOB_R + (rng.randf() * 2.0 - 1.0) * HUB_BLOB_WOBBLE))
	draw_colored_polygon(pts, Color("#030406"))
	var ours: int = int(state.get("ours_owned", 0))
	var corp: int = int(state.get("corp_owned", 0))
	var turn_txt: String = "TURN %d" % int(state.get("turn", 1))
	var ts: Vector2 = _f_mono.get_string_size(turn_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
	draw_string(_f_mono, _centre + Vector2(-ts.x * 0.5, -42.0), turn_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, _pal("dim", "#7d8898"))
	var fs: int = 50
	var a_txt: String = str(ours)
	var b_txt: String = str(corp)
	var aw: float = _f_num.get_string_size(a_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var bw: float = _f_num.get_string_size(b_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var gap: float = 22.0
	var x0: float = _centre.x - (aw + bw + gap) * 0.5
	var y: float = _centre.y + 18.0
	draw_string(_f_num, Vector2(x0, y), a_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, _pal("you", "#ffb21f"))
	draw_string(_f_num, Vector2(x0 + aw + gap * 0.5 - 3.0, y - 6.0), ":", HORIZONTAL_ALIGNMENT_LEFT, -1, 36, _pal("dim", "#7d8898"))
	draw_string(_f_num, Vector2(x0 + aw + gap, y), b_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, _pal("corp", "#2fd6ff"))


func _draw_arches() -> void:
	## ARCHES reach: the forecast pen lines (alpha_forecast), ours amber, corp cyan, one arc per acting wedge from its inner edge
	## round the hub toward the next wedge, with an arrow head. Planned shapes, not the generator's exact curves.
	var alpha: float = FwKit.f(["wheel", "arches", "alpha_forecast"], 0.3)
	var pen_w: float = FwKit.f(["wheel", "style", "penW"], 5.0)
	for w: Dictionary in state.get("wedges", []):
		var acts: int = int(w.get("acts", 0))
		if acts <= 0:
			continue
		var col: Color = _pal("you", "#ffb21f") if String(w["side"]) == "ours" else _pal("corp", "#2fd6ff")
		var a: float = float(w["angle_deg"])
		var p0: Vector2 = _pt(_r0 - 12.0, a - 8.0)
		var p2: Vector2 = _pt(_r0 - 12.0, a + 22.0)
		var c: Vector2 = _pt(_r0 - 62.0, a + 7.0)
		var pts := PackedVector2Array()
		for i in ARCH_SEGMENTS + 1:
			var t: float = float(i) / float(ARCH_SEGMENTS)
			pts.append(p0.lerp(c, t).lerp(c.lerp(p2, t), t))
		draw_polyline(pts, Color(col, alpha), pen_w, true)
		var dir: Vector2 = (pts[pts.size() - 1] - pts[pts.size() - 2]).normalized()
		var nrm := Vector2(-dir.y, dir.x)
		var tip: Vector2 = pts[pts.size() - 1]
		draw_polyline(PackedVector2Array([tip - dir * 14.0 + nrm * 8.0, tip, tip - dir * 14.0 - nrm * 8.0]), Color(col, alpha), pen_w, true)


func _step_for(kind: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for s: Dictionary in state.get("active_steps", []):
		if String(s.get("kind", "")) == kind:
			out.append(s)
	return out


func _wedge_by_index(i: int) -> Dictionary:
	for w: Dictionary in state.get("wedges", []):
		if int(w["index"]) == i:
			return w
	return {}


func _draw_scan_and_flash() -> void:
	var t: float = float(state.get("anim_time_s", 0.0))
	# THREAT scan ring on the wedge a threat step is on (WV6: scan ring on that wedge only, no pen circle)
	for s: Dictionary in _step_for("threat"):
		if t < float(s.get("t0", 0.0)):
			continue
		var w: Dictionary = _wedge_by_index(int(s["wedge"]))
		if w.is_empty():
			continue
		var ic: Vector2 = _pt(float(state.get("geometry", {}).get("RA", {}).get("icon", 306)), float(w["angle_deg"]))
		draw_circle(ic, SCAN_RING_R - 18.0, Color(_pal("bad", "#ff2a4a"), 0.8))
		draw_arc(ic, SCAN_RING_R, 0.0, TAU, 40, Color(1, 1, 1, 0.85), 2.5, true)
	# hit flash + chromatic shake on an acting wedge after its contact
	var flash_s: float = FwKit.f(["send_it", "hit_flash_s"], 0.12)
	var shake: Dictionary = FwKit.v(["send_it", "chromatic_shake"], {}) as Dictionary
	var amp: float = float((shake.get("amplitude_px", {}) as Dictionary).get("value", 7.0))
	var dur: float = float((shake.get("duration_s", {}) as Dictionary).get("value", 0.2))
	var rate: float = float((shake.get("angular_rate_rad_s", {}) as Dictionary).get("value", 150.0))
	var vr: float = float((shake.get("vertical_ratio", {}) as Dictionary).get("value", 0.3))
	for s: Dictionary in _step_for("act"):
		if s.get("contact") == null:
			continue
		var dt: float = t - float(s["contact"])
		if dt < 0.0 or dt > maxf(flash_s, dur):
			continue
		var w2: Dictionary = _wedge_by_index(int(s["wedge"]))
		if w2.is_empty():
			continue
		var a: float = float(w2["angle_deg"])
		var half: float = float(w2.get("half_angle_diecut_deg", 15.4))
		var poly: PackedVector2Array = _sector(_r0 - 3.0, _r1 + 6.0, a, half)
		var closed := PackedVector2Array(poly)
		closed.append(poly[0])
		if dt <= flash_s:
			var k: float = 1.0 - dt / flash_s
			draw_polyline(closed, Color(1, 1, 1, 0.22 * k), FLASH_GLOW_PX, true)
			draw_polyline(closed, Color(1, 1, 1, 0.95), FLASH_LINE_PX, true)
		if String(w2["side"]) == "corp" and dt <= dur:
			var j: float = amp * (1.0 - dt / dur) * cos(rate * dt)
			var red := PackedVector2Array()
			var cy := PackedVector2Array()
			for p: Vector2 in closed:
				red.append(p + Vector2(j, -vr * j))
				cy.append(p + Vector2(-j, vr * j))
			draw_polyline(red, Color("#ff1f4a", 0.9), 3.0, true)
			draw_polyline(cy, Color("#1fd8ff", 0.9), 3.0, true)


func _draw_tags() -> void:
	var colours: Dictionary = FwKit.v(["wheel", "buff_colours"], {}) as Dictionary
	var labels: Dictionary = FwKit.v(["wheel", "buff_labels"], {}) as Dictionary
	for t: Dictionary in state.get("buff_tags", []):
		var key: String = String(t.get("buff", ""))
		var col: Color = Color(str(colours.get(key, "#ffffff")))
		var p := Vector2(float(t["x"]), float(t["y"]))
		var r := Rect2(p - Vector2(56.0, 30.0) * 0.5, Vector2(56.0, 30.0))
		draw_rect(r, _pal("paper", "#f4efe2"))
		draw_rect(r, col, false, 3.0)
		var txt: String = String(labels.get(key, key))
		var ts: Vector2 = _f_num.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 22)
		draw_string(_f_num, p + Vector2(-ts.x * 0.5, 8.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, col.darkened(0.15))
	for t: Dictionary in state.get("status_tags", []):
		var key2: String = String(t.get("key", ""))
		var p2 := Vector2(float(t["x"]), float(t["y"]))
		var edge: Color = {"VIRUS": Color("#ff3b6b"), "BLK": FwKit.type_colour("DEFEND"), "MARK": Color("#ff3b6b"), "JAM": _pal("dim", "#7d8898")}.get(key2, Color.WHITE)
		var r2 := Rect2(p2 - Vector2(CHIP_W, CHIP_H) * 0.5, Vector2(CHIP_W, CHIP_H))
		draw_rect(r2, Color(0.04, 0.05, 0.08, 0.92))
		draw_rect(r2, edge, false, 2.0)
		var icon_c: Vector2 = Vector2(r2.position.x + 15.0, p2.y)
		match key2:
			"VIRUS":
				var tex: Texture2D = FwKit.texture("pictos/VIRUS.png")
				if tex != null:
					draw_texture_rect(tex, Rect2(icon_c - Vector2(15, 15), Vector2(30, 30)), false)
			"MARK":
				var tex2: Texture2D = FwKit.texture("pictos/MARK.png")
				if tex2 != null:
					draw_texture_rect(tex2, Rect2(icon_c - Vector2(15, 15), Vector2(30, 30)), false)
			"BLK":
				_draw_type_icon("DEFEND", icon_c, 26.0, edge)
			_:
				_draw_type_icon("STATUS", icon_c, 26.0, edge)
		if t.get("count") != null:
			var ct: String = str(int(t["count"]))
			draw_string(_f_ui, Vector2(p2.x + 4.0, p2.y + 9.0), ct, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(0.95, 0.97, 1.0))


func _draw_needles() -> void:
	var tip_r: float = FwKit.f(["wheel", "needles", "tip_radius"], 408.0)
	var base_r: float = FwKit.f(["wheel", "needles", "base_radius"], 446.0)
	var half: float = FwKit.f(["wheel", "needles", "base_half_angle_deg"], 4.6)
	var col_norm: Color = Color(str(FwKit.v(["wheel", "needles", "colours", "normal"], "#f4efe2")))
	var col_thr: Color = Color(str(FwKit.v(["wheel", "needles", "colours", "threat"], "#ff2a4a")))
	for n: Dictionary in state.get("needles", []):
		var a: float = float(n["angle_deg"])
		var thr: bool = bool(n.get("threat", false))
		var col: Color = col_thr if thr else col_norm
		var tri := PackedVector2Array([_pt(tip_r, a), _pt(base_r, a - half), _pt(base_r, a + half)])
		draw_colored_polygon(tri, col)
		draw_circle(_pt(base_r - 12.0, a), FwKit.f(["wheel", "needles", "pivot_dot_radius"], 4.0), Color(0.04, 0.04, 0.06))
		var lp: Vector2 = Vector2(float((n["label_xy"] as Array)[0]), float((n["label_xy"] as Array)[1]))
		var lab: String = String(n.get("label", ""))
		if thr:
			var r := Rect2(lp - Vector2(46.0, 11.0) + Vector2(0, 0), Vector2(92.0, 22.0))
			draw_rect(r, col_thr)
			var ts: Vector2 = _f_mono.get_string_size(lab, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
			draw_string(_f_mono, Vector2(lp.x - ts.x * 0.5, lp.y + 5.0), lab, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
		else:
			draw_string(_f_num, lp + Vector2(-16.0, 10.0), lab, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, _pal("you", "#ffb21f"))
