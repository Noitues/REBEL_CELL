class_name FwBossDoc
extends Control
## FWB46 (art NF40 / NF41, designer 2026-12-11 "Send it"): the boss panel as a stolen, partly redacted corporate document taped to the wall. Every
## position, size, colour, rule and file comes from assets/fw/kit/boss_doc/boss_doc.json (game px of its 1280x720 reference frame, doc-local = origin
## at the paper's top left); every value comes from FwBossModel.boss_panel. The bar rules (the kit's `bar_rules`): an ability switched off by a held
## site is a black bar with an empty box for the whole fight; the phase 2 / 3 boxes and the mend line are barred until the boss reaches that phase
## (a lifted bar stays lifted: the phase only grows); the clocks and the seal length are never barred. View only: it shows what `show_panel` hands
## it (Call Down) and changes nothing.

const KIT_REL := "boss_doc/"
## Text is drawn SUPERSAMPLE times larger and its label scaled back, so the glyphs stay sharp under the frame scale and the paper's turn.
const SUPERSAMPLE: int = 4
const MONO_FONT := "ShareTechMono-Regular"
const PLEX_FAMILY := "IBM Plex Sans"

var _p: Dictionary = {}
var _u: float = 1.0
var _paper: Control = null
var _dyn: Control = null
var _abil_box: Control = null
var _title: Label = null
## {id: Control} of the ability rows; each carries meta "site" and "on" and the ability's rule line as tooltip.
var rows: Dictionary = {}
## Every text drawn on the paper by the last show_panel: [{t, font, px, cap}].
var labels: Array[Dictionary] = []
## The bars drawn by the last show_panel: [{id, rect: Rect2}] (doc-local game px).
var bars: Array[Dictionary] = []
var _shown: Dictionary = {}
var _shown_name: String = ""


## The kit json (read through FwKit).
static func params() -> Dictionary:
	return FwKit.json(KIT_REL + "boss_doc.json")


## A kit colour name as a Color.
static func colour(name_: String) -> Color:
	var a: Array = params()["colours"][name_]
	return Color(float(a[0]) / 255.0, float(a[1]) / 255.0, float(a[2]) / 255.0)


## The paper's rect in frame game px, before its turn (boss_doc.json panel.rect).
static func panel_rect() -> Rect2:
	var r: Array = params()["panel"]["rect"]
	return Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3]))


## The paper's turn in Godot degrees (the kit gives it counter-clockwise).
static func rot_deg() -> float:
	return -float(params()["panel"]["rot_deg_ccw"])


## The words printed on the paper (boss_doc.json `words`), each through its strings.csv key.
static func word(t: String) -> String:
	match t:
		"FIG 1":
			return TextDb.mark("FIG 1")
		"FIG 2":
			return TextDb.mark("FIG 2")
		"FIG 3":
			return TextDb.mark("FIG 3")
		"SEAL":
			return TextDb.mark("SEAL")
		"MEND":
			return TextDb.mark("MEND")
		"NOW":
			return TextDb.mark("NOW")
		"THEN":
			return TextDb.mark("THEN")
		"AFTER":
			return TextDb.mark("AFTER")
	return t


## Cap height of a label of `font_key` (mono / plex) at `px`.
static func cap_of(font_key: String, px: float) -> float:
	return float(params()["cap_ratio"][font_key]) * px


## The kit's title shrink: 26 px, one px less at a time while the advance is over max_w, never under min_px.
static func title_px(text: String) -> int:
	var t: Dictionary = params()["layout"]["title"]
	var px: int = int(t["px"])
	var font: Font = FwKit.font_for(PLEX_FAMILY)
	while FwFightHeader.advance(text, font, float(px), 0.0) > float(t["max_w"]) and px > int(t["min_px"]):
		px -= 1
	return px


## The kit's icon file (relative to the kit folder, no extension) for ability number `idx` of `boss_name`; "" when the kit has none.
static func icon_file(boss_name: String, idx: int) -> String:
	var up: String = boss_name.to_upper()
	var seen: int = 0
	for ic: Dictionary in params()["icons"]:
		if up.contains(String(ic["boss"])):
			if seen == idx:
				return String(ic["file"])
			seen += 1
	return ""


## The four corners of the paper in frame game px, as it stands turned.
func paper_polygon() -> PackedVector2Array:
	var r: Rect2 = panel_rect()
	var c: Vector2 = r.get_center()
	var out := PackedVector2Array()
	var t: Transform2D = Transform2D(deg_to_rad(rot_deg()), Vector2.ZERO)
	for d: Vector2 in [Vector2(-r.size.x, -r.size.y) * 0.5, Vector2(r.size.x, -r.size.y) * 0.5, r.size * 0.5, Vector2(-r.size.x, r.size.y) * 0.5]:
		out.append(c + t * d)
	return out


## Lays the 1280x720 reference frame out at `frame_w` px wide.
func setup(frame_w: float) -> void:
	_p = params()
	var cv: Array = _p["canvas"]
	_u = frame_w / float(cv[0])
	size = Vector2(float(cv[0]), float(cv[1]))
	scale = Vector2(_u, _u)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var r: Rect2 = panel_rect()
	_paper = Control.new()
	_paper.name = "Paper"
	_paper.size = r.size
	_paper.position = r.position
	_paper.pivot_offset = r.size * 0.5
	_paper.rotation_degrees = rot_deg()
	_paper.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS   # a turned paper with nearest sampling steps along its edges
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_paper)
	var lay: Dictionary = _p["layout"]
	var sh: Dictionary = lay["paper"]["shadow"]
	var pad: float = float(sh["pad"])
	var off: Array = sh["offset"]
	var shadow: TextureRect = _pic(_paper, _tex("shadow"))
	shadow.position = Vector2(-pad + float(off[0]), -pad + float(off[1]))
	_pic(_paper, _tex("paper")).position = Vector2.ZERO
	_pic(_paper, _tex("letterhead")).position = Vector2(lay["letterhead"]["at"][0], lay["letterhead"]["at"][1])
	_dyn = Control.new()
	_dyn.name = "Layers"
	_dyn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper.add_child(_dyn)
	_abil_box = Control.new()
	_abil_box.name = "Abilities"
	_abil_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper.add_child(_abil_box)
	var fold: Dictionary = lay["paper"]["fold"]
	_pic(_paper, _tex(String(fold["file"]))).position = Vector2(fold["at"][0], fold["at"][1])
	var rot0: float = rot_deg()
	for i in 2:
		var tp: Dictionary = lay["tape"][i]
		var tt: TextureRect = _pic(_paper, _tex(String(tp["file"])))
		tt.pivot_offset = tt.size * 0.5
		tt.position = Vector2(tp["centre"][0], tp["centre"][1]) - tt.size * 0.5
		tt.rotation_degrees = -float(tp["deg"]) - rot0
		tt.name = "Tape%d" % i
	visible = false


## The ability rows' holder (tests); one Control per ability, named "Abil_<id>".
func abil_box() -> Control:
	return _abil_box


## The paper node (tests).
func paper_node() -> Control:
	return _paper


## Call Down: the panel of FwBossModel.boss_panel ({} hides it) and the boss's name as the fight shows it.
func show_panel(p: Dictionary, boss_name: String) -> void:
	visible = not p.is_empty()
	if p.is_empty():
		_shown = {}
		return
	if p == _shown and boss_name == _shown_name:
		return
	_shown = p.duplicate(true)
	_shown_name = boss_name
	for n in _dyn.get_children():
		n.queue_free()
		_dyn.remove_child(n)
	for n in _abil_box.get_children():
		n.queue_free()
		_abil_box.remove_child(n)
	rows.clear()
	labels.clear()
	bars.clear()
	_build_title(boss_name)
	_build_phase(int(p["phase"]))
	_build_rules()
	var bars_clock: Array = p["bars"]
	_build_barrier(bars_clock)
	_build_seal(int(p["life"]))
	_build_mend(int(p["mend"]), int(p["phase"]))
	_build_plan(bars_clock, p["plan_rows"])
	_build_abilities(p["abilities"], boss_name)
	_build_grease(int(p["phase"]))


# ---------- helpers ----------

func _tex(name_: String) -> Texture2D:
	return FwKit.texture(KIT_REL + name_ + "@2x.png")


func _pic(parent: Control, tex: Texture2D) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = tex
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	if tex != null:
		tr.size = tex.get_size() * 0.5
	parent.add_child(tr)
	return tr


## A picture of the kit centred on `c` (doc-local game px).
func _at(name_: String, c: Vector2, parent: Control = null) -> TextureRect:
	var tr: TextureRect = _pic(parent if parent != null else _dyn, _tex(name_))
	tr.position = c - tr.size * 0.5
	return tr


## A picture of the kit by top left.
func _tl(name_: String, p: Vector2) -> TextureRect:
	var tr: TextureRect = _pic(_dyn, _tex(name_))
	tr.position = p
	return tr


## A flat rule; the height is the kit's, rounded to whole 2x pixels like the compositor's.
func _rect(x0: float, y: float, x1: float, h: float, col: Color) -> void:
	var cr := ColorRect.new()
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cr.color = col
	cr.position = Vector2(x0, y)
	cr.size = Vector2(x1 - x0, maxf(1.0, round(h * 2.0)) * 0.5)
	_dyn.add_child(cr)


## The black bar over a doc-local rect (the 9-slice kit bar).
func _bar(id: String, x0: float, y0: float, x1: float, y1: float) -> void:
	var bs: Dictionary = _p["bar_9slice"]
	var m: int = int(bs["margin"]) * 2
	var np := NinePatchRect.new()
	np.name = "Bar_" + id
	np.texture = _tex("bar")
	np.mouse_filter = Control.MOUSE_FILTER_IGNORE
	np.patch_margin_left = m
	np.patch_margin_top = m
	np.patch_margin_right = m
	np.patch_margin_bottom = m
	np.scale = Vector2(0.5, 0.5)
	np.position = Vector2(x0, y0)
	np.size = Vector2(x1 - x0, y1 - y0) * 2.0
	_dyn.add_child(np)
	bars.append({"id": id, "rect": Rect2(x0, y0, x1 - x0, y1 - y0)})


func _font(key: String) -> Font:
	return FwKit.font(MONO_FONT) if key == "mono" else FwKit.font_for(PLEX_FAMILY)


## Text at the kit's anchor: x = left / centre / right of the advance, cy = the middle of the cap height (game px, doc-local).
func _text(parent: Control, t: String, key: String, px: float, x: float, cy: float, col: Color, anchor: String = "l") -> Label:
	var font: Font = _font(key)
	var fs: int = int(round(px * SUPERSAMPLE))
	var w: float = font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x / float(SUPERSAMPLE)
	var x0: float = x if anchor == "l" else (x - w * 0.5 if anchor == "c" else x - w)
	var lb := Label.new()
	lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lb.scale = Vector2.ONE / float(SUPERSAMPLE)
	lb.text = t
	var ls := LabelSettings.new()
	ls.font = font
	ls.font_size = fs
	ls.font_color = col
	lb.label_settings = ls
	var base: float = cy + cap_of(key, px) * 0.5
	lb.position = Vector2(x0, base - font.get_ascent(fs) / float(SUPERSAMPLE))
	parent.add_child(lb)
	labels.append({"t": t, "font": key, "px": px, "cap": cap_of(key, px)})
	return lb


func _txt(t: String, key: String, px: float, x: float, cy: float, col: Color, anchor: String = "l") -> Label:
	return _text(_dyn, t, key, px, x, cy, col, anchor)


func _vec(a: Array) -> Vector2:
	return Vector2(float(a[0]), float(a[1]))


# ---------- layers ----------

func _build_title(boss_name: String) -> void:
	var t: Dictionary = _p["layout"]["title"]
	var lb: Label = _txt(boss_name, "plex", float(title_px(boss_name)), float(t["x"]), float(t["cy"]), colour("ink"))
	lb.name = "Title"
	_title = lb


func _build_phase(ph: int) -> void:
	var L: Dictionary = _p["layout"]["phase"]
	var size_px: float = float(L["size"])
	for i in 3:
		var n: int = i + 1
		var x0: float = float(L["x0"]) + float(i) * float(L["step"])
		var y: float = float(L["y"])
		var kind: String = "cur" if n == ph else ("open" if n < ph else "barred")
		_tl(String(L["files"][kind]), Vector2(x0, y)).name = "Phase%d" % n
		if kind == "barred":
			_bar("phase_%d" % n, x0 - 1.5, y - 1.5, x0 + size_px + 1.5, y + size_px + 1.5)
		else:
			var d: Dictionary = L["digit"]
			_txt(str(n), "mono", float(d["px"]), x0 + size_px * 0.5, y + float(d["cy_off"]), colour("white") if kind == "cur" else colour("ink"), "c")
	_tl(String(L["dim_line"]["file"]), _vec(L["dim_line"]["at"]))
	var fg: Dictionary = L["fig"]
	_txt(word(String(fg["text"])), "mono", float(fg["px"]), float(fg["x"]), float(fg["cy"]), colour(String(fg["colour"])), String(fg["anchor"]))


func _build_rules() -> void:
	var lay: Dictionary = _p["layout"]
	for r: Dictionary in lay["rules"]:
		var col: Color = colour(String(r["colour"]))
		if r["gap"] != null:
			_rect(float(r["x0"]), float(r["y"]), float(r["gap"][0]), float(r["w"]), col)
			_rect(float(r["gap"][1]), float(r["y"]), float(r["x1"]), float(r["w"]), col)
		else:
			_rect(float(r["x0"]), float(r["y"]), float(r["x1"]), float(r["w"]), col)
	var fs: Dictionary = lay["fig_style"]
	for fg: Dictionary in lay["figs"]:
		_txt(word(String(fg["text"])), String(fs["font"]), float(fs["px"]), float(fg["x"]), float(fg["cy"]), colour(String(fs["colour"])), String(fs["anchor"]))


## A clock face with one cyan segment per barrier (the segment texture is drawn at 12 on a canvas the size of the face: turned by the clock number).
func _clock(lay: Dictionary, c: Vector2, bars_clock: Array) -> void:
	_at(String(lay["face"]), c)
	for b in bars_clock:
		var sg: TextureRect = _at(String(lay["seg"]), c)
		sg.pivot_offset = sg.size * 0.5
		sg.rotation_degrees = 30.0 * float(int(b) % 12)


func _build_barrier(bars_clock: Array) -> void:
	var b: Dictionary = _p["layout"]["barrier"]
	var c: Vector2 = _vec(b["centre"])
	_clock(b, c, bars_clock)
	var co: Dictionary = b["callout"]
	for pos in bars_clock:
		var a: float = deg_to_rad(30.0 * float(int(pos) % 12))
		_txt(str(12 if int(pos) % 12 == 0 else int(pos) % 12), String(co["font"]), float(co["px"]),
			c.x + sin(a) * float(co["r"]), c.y - cos(a) * float(co["r"]), colour(String(co["colour"])), "c")


func _build_seal(life: int) -> void:
	var s: Dictionary = _p["layout"]["seal"]
	var lb: Dictionary = s["label"]
	_txt(word(String(lb["text"])), "mono", float(lb["px"]), float(lb["x"]), float(lb["cy"]), colour(String(lb["colour"])))
	_at(String(s["pie"]["file"]), _vec(s["pie"]["centre"])).name = "SealPie"
	_boxes(s["boxes"], life)


## `n` life boxes (the kit's 1 in each), at most the kit's max.
func _boxes(bx: Dictionary, n: int) -> void:
	for i in mini(n, int(bx["max"])):
		var cx: float = float(bx["x0"]) + 15.0 + float(i) * float(bx["step"])
		_at(String(bx["file"]), Vector2(cx, float(bx["cy"]))).name = "Box%d" % i
		var d: Dictionary = bx["digit"]
		_txt(String(d["text"]), "mono", float(d["px"]), cx, float(bx["cy"]) + float(d["cy_off"]), colour("ink"), "c")


func _build_mend(mend: int, ph: int) -> void:
	var m: Dictionary = _p["layout"]["mend"]
	var lb: Dictionary = m["label"]
	_txt(word(String(lb["text"])), "mono", float(lb["px"]), float(lb["x"]), float(lb["cy"]), colour(String(lb["colour"])))
	if ph >= 2 and mend > 0:
		_at(String(m["icon"]["file"]), _vec(m["icon"]["centre"]))
		_boxes(m["boxes"], mend)
	else:
		var r: Array = m["bar"]
		_bar("mend", float(r[0]), float(r[1]), float(r[2]), float(r[3]))


func _build_plan(bars_clock: Array, plan_rows: Array) -> void:
	var p: Dictionary = _p["layout"]["plan"]
	var lbl: Dictionary = p["label"]
	var words: Array[String] = [word("NOW"), word("THEN"), word("AFTER")]
	for k in 3:
		var cx: float = float(p["cx"][k])
		var cy: float = float(p["clock_cy"])
		_txt(words[k], "mono", float(lbl["px"]), cx, float(p["label_cy"]), colour(String(lbl["colour"])), "c")
		_clock(p, Vector2(cx, cy), bars_clock)
		if k < plan_rows.size():
			for pos in plan_rows[k]:
				var a: float = deg_to_rad(30.0 * float(int(pos) % 12))
				var rr: float = float(p["r"]) * float(p["mark_r"])
				_at(String(p["marks"][k]), Vector2(cx + sin(a) * rr, cy - cos(a) * rr))
		if k < 2:
			_tl(String(p["arrow"]["file"]), Vector2(cx + float(p["arrow"]["dx"]), float(p["arrow"]["cy"]) - 5.0))


func _build_abilities(abil: Array, boss_name: String) -> void:
	var a: Dictionary = _p["layout"]["abilities"]
	for i in abil.size():
		var ab: Dictionary = abil[i]
		var y: float = float(a["y0"]) + float(i) * float(a["pitch"])
		var rr: Dictionary = a["row_rule"]
		_rect(float(rr["x0"]), y + float(rr["dy"]), float(rr["x1"]), 1.0, colour(String(rr["colour"])))
		var ck: Dictionary = a["check"]
		_tl(String(ck["file"]), Vector2(float(ck["x"]), y - 7.0))
		var on: bool = bool(ab["on"])
		if on:
			var file: String = icon_file(boss_name, i)
			if file != "":
				_at(file, Vector2(float(a["icon_x"]), y))
			_txt(String(ab["name"]), "mono", float(a["name"]["px"]), float(a["name_x"]), y, colour(String(a["name"]["colour"])))
			_tl(String(ck["tick"]), Vector2(float(ck["x"]), y - 7.0))
		else:
			var bb: Dictionary = a["bar"]
			_bar("ability_%d" % i, float(bb["x0"]), y - float(bb["half_h"]), float(bb["x1"]), y + float(bb["half_h"]))
		var row := Control.new()
		row.name = "Abil_" + String(ab["id"])
		row.position = Vector2(float(rr["x0"]), y - float(rr["dy"]))
		row.size = Vector2(float(rr["x1"]) - float(rr["x0"]), 2.0 * float(rr["dy"]))
		row.tooltip_text = String(ab["line"])
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		row.set_meta("on", on)
		row.set_meta("site", String(ab["site"]))
		_abil_box.add_child(row)
		rows[String(ab["id"])] = row


func _build_grease(ph: int) -> void:
	var g: Dictionary = _p["layout"]["grease"]
	var phl: Dictionary = _p["layout"]["phase"]
	var size_px: float = float(phl["size"])
	var c := Vector2(float(phl["x0"]) + float(ph - 1) * float(phl["step"]) + size_px * 0.5, float(phl["y"]) + size_px * 0.5)
	_at(String(g["phase"]["file"]), c).name = "GreasePhase"
	var pl: Dictionary = _p["layout"]["plan"]
	_at(String(g["clock"]["file"]), Vector2(float(pl["cx"][0]), float(pl["clock_cy"]))).name = "GreaseClock"
