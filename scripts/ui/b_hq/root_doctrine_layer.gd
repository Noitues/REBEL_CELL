class_name RootDoctrineLayer
extends Control
## PCW1 (designer 2026-11-28, concept c3_wheel_doctrine): the doctrine stickers on the HQ /root wheel, drawn over an HqPlatter of the
## same rect. Each sticker is a paper tab on its wedge (its tag strip on top, its name); a sticker on a cracked wedge is grayed with OFF;
## a combo is a cyan arc over its two wedges with its name past the rim; the wedge a pick would land on is ringed. Reads the state it is
## given (`show_doctrine`) and the platter's geometry; changes nothing.

## The sticker's centre, as a share of the platter radius; its size as a share of the platter side.
## Stickers on even wedges sit nearer the hub, odd ones nearer the rim, so two touching stickers never overlap.
const STICKER_R := 0.6
const STICKER_R_ODD := 0.84
const STICKER_SIZE := Vector2(0.26, 0.13)
const STRIP_SHARE := 0.32
const FONT_SHARE := 0.04
const COMBO_ARC_R := 1.04
const COMBO_ARC_W := 0.018
const COMBO_LABEL_R := 1.16
const OFF_ALPHA := 0.45
const SHADOW := Vector2(0.004, 0.006)

var platter: HqPlatter = null
## wedge index -> doctrine content id.
var doc: Dictionary = {}
var dmg: Array[int] = []
var combos: Array[Dictionary] = []
## The free wedge a picked sticker would go on (-1 = none).
var hover_slot: int = -1


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Call Down: the stickers, the cracked wedges and the active combos to draw.
func show_doctrine(p_doc: Dictionary, p_dmg: Array[int], p_combos: Array[Dictionary], p_slot: int = -1) -> void:
	doc = p_doc.duplicate()
	dmg = p_dmg.duplicate()
	combos = p_combos.duplicate(true)
	hover_slot = p_slot
	queue_redraw()


## The tag color of a doctrine tag.
static func tag_color(tag: String) -> Color:
	match tag:
		"INFO":
			return Palette.NET_CYAN
		"WAR":
			return Palette.CRT_AMBER
		"CREW":
			return Palette.CELL_ACID
	return Palette.PAPER_ALT


## The words of a BENCH talent entry ({effect, n}; "" = none).
static func bench_text(e: Dictionary) -> String:
	if e.is_empty():
		return ""
	var n: int = int(e.get("n", 0))
	match String(e.get("effect", "")):
		BCellConfigData.BENCH_XP_ACTIVE:
			return String(TranslationServer.translate("BENCH: each active operative +%d XP after a netrun")) % n
		BCellConfigData.BENCH_CREDITS:
			return String(TranslationServer.translate("BENCH: +%d credits after a netrun")) % n
		BCellConfigData.BENCH_REPAIR:
			return String(TranslationServer.translate("BENCH: mends %d /root wedge after a netrun")) % n
	return ""


## Every word drawn (sticker names, OFF, combo names).
func texts() -> PackedStringArray:
	var out := PackedStringArray()
	for w in _sorted_wedges():
		var d: BCellDoctrineData = BCellDoctrine.doc_of(String(doc[w]))
		if d != null:
			out.append(TextDb.t(d, "display_name"))
			if dmg.has(int(w)):
				out.append(tr("OFF"))
	for cb in combos:
		var d: BCellDoctrineData = BCellDoctrine.doc_of(String(cb["id"]))
		if d != null:
			out.append(TextDb.t(d, "display_name"))
	return out


func _sorted_wedges() -> Array:
	var ws: Array = doc.keys()
	ws.sort()
	return ws


## The radius share a sticker on wedge `w` sits at.
static func _r_of(w: int) -> float:
	return STICKER_R if w % 2 == 0 else STICKER_R_ODD


func _point(deg: float, share: float, side: float) -> Vector2:
	var a: float = deg_to_rad(deg)
	return size * 0.5 + Vector2(sin(a), -cos(a)) * share * side * 0.5


func _draw() -> void:
	if platter == null or platter.wedge_count() <= 0:
		return
	var side: float = minf(size.x, size.y)
	var font: Font = Palette.display()
	var fs: int = maxi(8, roundi(side * FONT_SHARE))
	var n: int = platter.wedge_count()
	var span: float = 360.0 / float(n)
	for cb in combos:
		var ws: Array = cb["wedges"]
		var d0: float = platter.wedge_deg(int(ws[0])) - span * 0.5
		var pts := PackedVector2Array()
		for k in 17:
			pts.append(_point(d0 + span * 2.0 * float(k) / 16.0, COMBO_ARC_R, side))
		draw_polyline(pts, Palette.NET_CYAN, side * COMBO_ARC_W, true)
		var d: BCellDoctrineData = BCellDoctrine.doc_of(String(cb["id"]))
		if d != null:
			var lp: Vector2 = _point(d0 + span, COMBO_LABEL_R, side)
			_tab(font, fs + 4, lp, TextDb.t(d, "display_name"), Palette.NET_CYAN, Palette.TOON_INK, Vector2(side * 0.11, side * 0.05))
	if hover_slot >= 0:
		var hp: Vector2 = _point(platter.wedge_deg(hover_slot), _r_of(hover_slot), side)
		draw_arc(hp, side * 0.05, 0.0, TAU, 32, Palette.CELL_ACID, side * 0.006, true)
	for w in _sorted_wedges():
		var d: BCellDoctrineData = BCellDoctrine.doc_of(String(doc[w]))
		if d == null:
			continue
		var off: bool = dmg.has(int(w))
		var c: Vector2 = _point(platter.wedge_deg(int(w)), _r_of(int(w)), side)
		var sz: Vector2 = STICKER_SIZE * side
		var r := Rect2(c - sz * 0.5, sz)
		var a: float = OFF_ALPHA if off else 1.0
		draw_rect(Rect2(r.position + SHADOW * side, r.size), Color(Palette.TOON_INK, 0.6 * a))
		draw_rect(r, Color(Palette.PAPER if not off else Palette.DISABLED, a))
		var strip := Rect2(r.position, Vector2(r.size.x, r.size.y * STRIP_SHARE))
		draw_rect(strip, Color(tag_color(d.tags[0]) if not off else Palette.DISABLED, a))
		draw_string(font, Vector2(strip.position.x, strip.end.y - 2.0), tr(d.tags[0]), HORIZONTAL_ALIGNMENT_CENTER, strip.size.x, maxi(6, fs - 4), Color(Palette.TOON_INK, a))
		var words: String = TextDb.t(d, "display_name")
		draw_multiline_string(font, Vector2(r.position.x + 2.0, strip.end.y + fs), words, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 4.0, fs - 2, 2, Color(Palette.TOON_INK, a))
		if off:
			draw_string(font, Vector2(r.position.x, r.end.y + fs), tr("OFF"), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, fs, Palette.CELL_PINK)


func _tab(font: Font, fs: int, c: Vector2, words: String, bg: Color, ink: Color, sz: Vector2) -> void:
	var r := Rect2(c - sz * 0.5, sz)
	draw_rect(r, bg)
	draw_string(font, Vector2(r.position.x, r.position.y + r.size.y * 0.5 + fs * 0.35), words, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, fs, ink)
