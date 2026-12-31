class_name FwFightHeader
extends Control
## FWB42 (art NF28, designer 2026-12-11 "1C"): the four-wedge fight header. The enemy's name big on the wall (Anton, one line, no plate, a cyan glow),
## a calendar tab with the turn, a ring with the corp's wedge count, and the signature on hazard tape. Every position, size, colour and rule comes
## from assets/fw/kit/fight_header/fight_header.json (game px of its 1280x720 reference frame); the node lays that frame out scaled to `frame_w`.
## View only: it shows what `show_state` hands it (Call Down).

const JSON_REL := "fight_header/fight_header.json"
const KIT_REL := "fight_header/"
## Text is drawn SUPERSAMPLE times larger and its label scaled back, so a track of 0.25 px is a whole glyph-spacing step and the glyphs stay sharp.
const SUPERSAMPLE: int = 4
const RING_MAX: int = 6
## Godot sets Anton's baseline about this many em higher than the kit's compositor (PIL anchor "ls"): measured on the three golden captures,
## the name and the tab number sat 2 px high at 44 / 38 px. The label's top is moved down by it.
const ANTON_RISE_EM: float = 0.07
const PLEX_FAMILY := "IBM Plex Sans"

var _p: Dictionary = {}
var _u: float = 1.0
var _name_label: Label = null
var _tab: Control = null
var _tab_body: NinePatchRect = null
var _tab_clock: TextureRect = null
var _tab_num: Label = null
var _ring: Control = null
var _ring_tex: TextureRect = null
var _ring_num: Label = null
var _tape: Control = null
var _tape_body: NinePatchRect = null
var _tape_window: ColorRect = null
var _tape_word: Label = null
## The last state shown: {rack, turn, corp, sig}.
var shown: Dictionary = {}


## The kit json (read through FwKit).
static func params() -> Dictionary:
	return FwKit.json(JSON_REL)


## A kit colour [r, g, b(, a)] of 0..255.
static func colour(arr: Array) -> Color:
	var a: float = float(arr[3]) / 255.0 if arr.size() > 3 else 1.0
	return Color(float(arr[0]) / 255.0, float(arr[1]) / 255.0, float(arr[2]) / 255.0, a)


## Advance width of `text` as the kit measures it: the sum of the glyph advances at `px` plus `track` between glyphs (no kerning).
static func advance(text: String, font: Font, px: float, track: float) -> float:
	var w: float = 0.0
	for i in text.length():
		w += font.get_char_size(text.unicode_at(i), int(round(px * SUPERSAMPLE))).x / float(SUPERSAMPLE)
	return w + track * maxi(text.length() - 1, 0)


## The shrink rule of the name: {size, track, advance}. One line always: at 44 px, track 3; over `max_advance_w` the size is
## floor(44 * max / advance44) and the track scales with it; the baseline stays.
static func name_fit(text: String) -> Dictionary:
	var nm: Dictionary = params()["name"]
	var font: Font = FwKit.font_for("Anton")
	var size0: float = float(nm["size_px"])
	var track0: float = float(nm["track_px"])
	var sh: Dictionary = nm["shrink"]
	var w44: float = advance(text, font, size0, track0)
	var mx: float = float(sh["max_advance_w"])
	if w44 <= mx:
		return {"size": int(size0), "track": track0, "advance": w44}
	var size: int = maxi(int(sh["min_size_px"]), int(floor(size0 * mx / w44)))
	var track: float = track0 * float(size) / size0
	return {"size": size, "track": track, "advance": advance(text, font, float(size), track)}


## Tape cells for `sig`: n = max(4, ceil((word advance + 16) / 18)); the tape is 52 + 18 n wide.
static func tape_cells(sig: String) -> int:
	var tp: Dictionary = params()["tape"]
	var wd: Dictionary = tp["word"]
	var adv: float = advance(sig, FwKit.font_for(PLEX_FAMILY), float(wd["size_px"]), float(wd["track_px"]))
	return maxi(4, int(ceil((adv + 16.0) / tape_period())))


## The tape's stripe period (the kit's 9-slice centre).
static func tape_period() -> float:
	var tp: Dictionary = params()["tape"]
	var m: Array = tp["nine_slice_margins_ltrb"]
	return float(tp["size_px"][0]) - float(m[0]) - float(m[2])


## The tape's width for `sig`.
static func tape_width(sig: String) -> float:
	var tp: Dictionary = params()["tape"]
	var m: Array = tp["nine_slice_margins_ltrb"]
	return float(m[0]) + float(m[2]) + tape_period() * float(tape_cells(sig))


## The tab's body width for the turn number: max(58, number advance + 18).
static func tab_body_w(turn: int) -> float:
	var tb: Dictionary = params()["tab"]
	var num: Dictionary = tb["number"]
	var adv: float = advance(str(turn), FwKit.font_for("Anton"), float(num["size_px"]), 0.0)
	return maxf(float(tb["body_px"][0]), ceil(adv) + 18.0)


## The ring's png number for `corp` wedges (1..6; a count past six reads as the full ring).
static func ring_frame(corp: int) -> int:
	var rg: Dictionary = params()["ring"]
	var vals: Array = rg["n_values"]
	return clampi(corp, int(vals[0]), int(vals[vals.size() - 1]))


## Lays the 1280x720 reference frame out at `frame_w` px wide.
func setup(frame_w: float) -> void:
	_p = params()
	var cv: Array = _p["canvas"]
	_u = frame_w / float(cv[0])
	size = Vector2(float(cv[0]), float(cv[1]))
	scale = Vector2(_u, _u)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_name()
	_build_tab()
	_build_ring()
	_ring.visible = false  # the hub counts
	_build_tape()


## The name label (tests).
func name_label() -> Label:
	return _name_label


## The tab / ring / tape nodes and their texts (tests).
func tab_node() -> Control:
	return _tab


func tab_number() -> Label:
	return _tab_num


func ring_node() -> Control:
	return _ring


func ring_number() -> Label:
	return _ring_num


func ring_texture() -> TextureRect:
	return _ring_tex


func tape_node() -> Control:
	return _tape


func tape_body() -> NinePatchRect:
	return _tape_body


func tape_word() -> Label:
	return _tape_word


## Call Down: the fight's numbers. `rack` the enemy name, `turn`, `corp` the corp's wedge count, `sig` the signature status ("" = no tape).
func show_state(rack: String, turn: int, corp: int, sig: String) -> void:
	shown = {"rack": rack, "turn": turn, "corp": corp, "sig": sig}
	_show_name(rack)
	_show_tab(turn)
	_show_ring(corp)
	_show_tape(sig)


# ---------- layers ----------

func _col(key: String) -> Color:
	return colour(_p["colours"][key])


func _text(txt: String, family: String, px: float, track: float, col: Color) -> Label:
	var lb := Label.new()
	lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lb.scale = Vector2.ONE / float(SUPERSAMPLE)
	lb.text = txt
	var ls := LabelSettings.new()
	ls.font = FwKit.font_for(family, 400, int(round(track * SUPERSAMPLE)))
	ls.font_size = int(round(px * SUPERSAMPLE))
	ls.font_color = col
	lb.label_settings = ls
	return lb


## Ref px from the top of a label's box to its baseline.
func _ascent(lb: Label) -> float:
	var ls: LabelSettings = lb.label_settings
	return (ls.font.get_ascent(ls.font_size) - ANTON_RISE_EM * float(ls.font_size)) / float(SUPERSAMPLE)


func _cap_ratio() -> float:
	var nm: Dictionary = _p["name"]
	return float(nm["cap_height_px"]) / float(nm["size_px"])


func _tex(rel: String) -> Texture2D:
	return FwKit.texture(KIT_REL + rel)


func _pic(parent: Control, rel2x: String) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = _tex(rel2x)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	if tr.texture != null:
		tr.size = tr.texture.get_size() * 0.5
	parent.add_child(tr)
	return tr


## A node of `sz` ref px centred on `centre`, turned `deg`.
func _group(centre: Vector2, sz: Vector2, deg: float) -> Control:
	var g := Control.new()
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.size = sz
	g.position = centre - sz * 0.5
	g.pivot_offset = sz * 0.5
	g.rotation_degrees = deg
	add_child(g)
	return g


func _patch(parent: Control, rel2x: String, margins: Array, tile: bool) -> NinePatchRect:
	var np := NinePatchRect.new()
	np.texture = _tex(rel2x)
	np.mouse_filter = Control.MOUSE_FILTER_IGNORE
	np.patch_margin_left = int(margins[0]) * 2
	np.patch_margin_top = int(margins[1]) * 2
	np.patch_margin_right = int(margins[2]) * 2
	np.patch_margin_bottom = int(margins[3]) * 2
	if tile:
		np.axis_stretch_horizontal = NinePatchRect.AXIS_STRETCH_MODE_TILE_FIT
	np.scale = Vector2(0.5, 0.5)
	parent.add_child(np)
	return np


func _build_name() -> void:
	var nm: Dictionary = _p["name"]
	_name_label = _text("", "Anton", float(nm["size_px"]), float(nm["track_px"]), colour(_p["colours"]["name"]))
	var glow: Dictionary = nm["glow"]
	var ls: LabelSettings = _name_label.label_settings
	ls.shadow_color = _col(String(glow["colour"]))
	ls.shadow_color.a = float(_p["colours"]["name"][3]) / 255.0
	ls.shadow_size = int(round(float(glow["blur_px"]) * SUPERSAMPLE))
	ls.shadow_offset = Vector2(glow["offset"][0], glow["offset"][1]) * float(SUPERSAMPLE)
	_name_label.name = "Name"
	add_child(_name_label)


func _show_name(rack: String) -> void:
	var nm: Dictionary = _p["name"]
	var fit: Dictionary = name_fit(rack)
	var ls: LabelSettings = _name_label.label_settings
	# Godot kerns the shaped line, the kit's sum of advances does not: the spacing is trimmed so the line is as wide as the kit measured it.
	var shaped: float = FwKit.font_for("Anton").get_string_size(rack, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fit["size"]) * SUPERSAMPLE).x / float(SUPERSAMPLE)
	var track: float = (float(fit["advance"]) - shaped) / float(maxi(rack.length() - 1, 1))
	ls.font = FwKit.font_for("Anton", 400, int(round(track * SUPERSAMPLE)))
	ls.font_size = int(fit["size"]) * SUPERSAMPLE
	_name_label.text = rack
	var base: float = float(nm["baseline_y"])
	_name_label.position = Vector2(float(nm["ink_left_x"]), base - _ascent(_name_label))


func _build_tab() -> void:
	_tab = _group(Vector2.ZERO, Vector2(10, 10), 0.0)
	_tab.name = "Tab"
	_tab_body = _patch(_tab, "tab@2x.png", _p["tab"]["nine_slice_margins_ltrb"], false)
	_tab_clock = _pic(_tab, "pic_clock_ink@2x.png")
	var num: Dictionary = _p["tab"]["number"]
	_tab_num = _text("", "Anton", float(num["size_px"]), 0.0, _col(String(num["colour"])))
	_tab_num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tab.add_child(_tab_num)


func _show_tab(turn: int) -> void:
	var tb: Dictionary = _p["tab"]
	var pad: float = float(tb["png_pad_px"])
	var bw: float = tab_body_w(turn)
	var bh: float = float(tb["body_px"][1])
	var sz := Vector2(bw + 2.0 * pad, bh + 2.0 * pad)
	var c: Vector2 = Vector2(tb["centre"][0], tb["centre"][1])
	_tab.size = sz
	_tab.position = c - sz * 0.5
	_tab.pivot_offset = sz * 0.5
	_tab.rotation_degrees = float(tb["rot_deg"])
	_tab_body.size = sz * 2.0
	var ck: Array = tb["clock"]["centre_in_body"]
	_tab_clock.position = Vector2(pad + float(ck[0]) + (bw - float(tb["body_px"][0])) * 0.5, pad + float(ck[1])) - _tab_clock.size * 0.5
	var num: Dictionary = tb["number"]
	_tab_num.text = str(turn)
	_tab_num.size = Vector2(bw * float(SUPERSAMPLE), 0.0)
	var base: float = pad + float(num["ink_top_in_body_y"]) + _cap_ratio() * float(num["size_px"])
	_tab_num.position = Vector2(pad, base - _ascent(_tab_num))


func _build_ring() -> void:
	var rg: Dictionary = _p["ring"]
	var box: float = float(rg["box_px"])
	_ring = _group(Vector2(rg["centre"][0], rg["centre"][1]), Vector2(box, box), 0.0)
	_ring.name = "Ring"
	_ring_tex = _pic(_ring, "ring_f1@2x.png")
	var num: Dictionary = rg["number"]
	_ring_num = _text("", "Anton", float(num["size_px"]), 0.0, _col(String(num["colour"])))
	_ring_num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ring_num.size = Vector2(box * float(SUPERSAMPLE), 0.0)
	_ring.add_child(_ring_num)


func _show_ring(corp: int) -> void:
	var rg: Dictionary = _p["ring"]
	var box: float = float(rg["box_px"])
	_ring_tex.texture = _tex("ring_f%d@2x.png" % ring_frame(corp))
	_ring_num.text = str(corp)
	var num: Dictionary = rg["number"]
	var cap: float = _cap_ratio() * float(num["size_px"])
	_ring_num.position = Vector2(0.0, box * 0.5 + cap * 0.5 - _ascent(_ring_num))


func _build_tape() -> void:
	var tp: Dictionary = _p["tape"]
	_tape = _group(Vector2(tp["centre"][0], tp["centre"][1]), Vector2(10, 10), float(tp["rot_deg"]))
	_tape.name = "Tape"
	_tape_body = _patch(_tape, "tape@2x.png", tp["nine_slice_margins_ltrb"], true)
	_tape_window = ColorRect.new()
	_tape_window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tape_window.color = _col(String(tp["window"]["colour"]))
	_tape.add_child(_tape_window)
	var wd: Dictionary = tp["word"]
	_tape_word = _text("", PLEX_FAMILY, float(wd["size_px"]), float(wd["track_px"]), _col(String(wd["colour"])))
	_tape_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tape.add_child(_tape_word)


func _show_tape(sig: String) -> void:
	_tape.visible = sig != ""
	if sig == "":
		return
	var tp: Dictionary = _p["tape"]
	var h: float = float(tp["size_px"][1])
	var w: float = tape_width(sig)
	var c: Vector2 = Vector2(tp["centre"][0], tp["centre"][1])
	_tape.size = Vector2(w, h)
	_tape.position = c - _tape.size * 0.5
	_tape.pivot_offset = _tape.size * 0.5
	_tape_body.size = Vector2(w, h) * 2.0
	var win: Dictionary = tp["window"]
	var ix: float = float(win["inset_x"])
	var y0: float = float(win["y0"])
	var y1: float = float(win["y1"])
	_tape_window.position = Vector2(ix, y0)
	_tape_window.size = Vector2(w - 2.0 * ix, y1 - y0)
	var wd: Dictionary = tp["word"]
	_tape_word.text = sig
	_tape_word.size = Vector2((w - 2.0 * ix) * float(SUPERSAMPLE), 0.0)
	# The word's cap box sits centred in the window: its baseline is half a cap height (the kit's Plex cap) under the window's middle.
	var cap: float = FwKit.font_for(PLEX_FAMILY).get_height(int(float(wd["size_px"]) * SUPERSAMPLE)) / float(SUPERSAMPLE)
	var mid: float = (y0 + y1) * 0.5
	_tape_word.position = Vector2(ix, mid - cap * 0.5)
