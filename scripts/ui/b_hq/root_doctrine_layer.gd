class_name RootDoctrineLayer
extends Control
## PCW1 (designer 2026-11-28, concept c3_wheel_doctrine): the doctrine stickers on the HQ /root wheel, drawn over an HqPlatter of the
## same rect. Each sticker is the wedge itself (annular sector, icon only); a sticker on a cracked wedge is grayed;
## a combo is a bright seam on the border its two wedges share (HQ3: no arc, no name, nothing outside the rim); the wedge a pick would land on is ringed. Reads the state it is
## given (`show_doctrine`) and the platter's geometry; changes nothing.

## HQ2 (designer 2026-11-29): a sticker is the wedge it sits on (HqStickerKit.doctrine_wedge), icon only: the words are gone.
## HQ3: the combo seam's total width (share of the wheel's side) and the paper-white core's share of it.
const SEAM_W := 0.012
const SEAM_CORE := 0.4
const HOVER_W := 0.006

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


## Every word drawn (none: the stickers carry icons only and a combo is a seam).
func texts() -> PackedStringArray:
	return PackedStringArray()


## The angle (degrees clockwise from up) of the border the two wedges of `combo` share (the mid angle of the two wedge centres).
func seam_deg(combo: Dictionary) -> float:
	var ws: Array = combo["wedges"]
	var a: float = platter.wedge_deg(int(ws[0]))
	var b: float = platter.wedge_deg(int(ws[1]))
	return a + wrapf(b - a, -180.0, 180.0) * 0.5


## The seam's two end points (inner and outer radius) of `combo` in this control's coordinates; empty without a platter.
func seam_ends(combo: Dictionary) -> PackedVector2Array:
	if platter == null or platter.wedge_count() <= 0 or platter.look == null:
		return PackedVector2Array()
	var side: float = minf(size.x, size.y)
	var deg: float = seam_deg(combo)
	return PackedVector2Array([_point(deg, platter.look.r_in, side), _point(deg, platter.look.r_out, side)])


func _sorted_wedges() -> Array:
	var ws: Array = doc.keys()
	IdSort.sort_ids(ws)
	return ws


## The sticker polygon of wedge `w` in this control's coordinates (the die-cut edge), empty without a platter.
func sticker_polygon(w: int) -> PackedVector2Array:
	if platter == null or platter.wedge_count() <= 0 or platter.look == null:
		return PackedVector2Array()
	var side: float = minf(size.x, size.y)
	var span: float = 360.0 / float(platter.wedge_count())
	var r0: float = platter.look.r_in * side * 0.5
	var r1: float = platter.look.r_out * side * 0.5
	return HqStickerKit.sector(size * 0.5, r0, r1, platter.wedge_deg(w), span, HqStickerKit.W_ARC_STEPS)


func _point(deg: float, share: float, side: float) -> Vector2:
	var a: float = deg_to_rad(deg)
	return size * 0.5 + Vector2(sin(a), -cos(a)) * share * side * 0.5


func _draw() -> void:
	if platter == null or platter.wedge_count() <= 0:
		return
	var side: float = minf(size.x, size.y)
	var n: int = platter.wedge_count()
	var span: float = 360.0 / float(n)
	var c0: Vector2 = size * 0.5
	var r0: float = platter.look.r_in * side * 0.5
	var r1: float = platter.look.r_out * side * 0.5
	for w in _sorted_wedges():
		var d: BCellDoctrineData = BCellDoctrine.doc_of(String(doc[w]))
		if d == null:
			continue
		HqStickerKit.doctrine_wedge(self, c0, r0, r1, platter.wedge_deg(int(w)), span, String(doc[w]), tag_color(d.tags[0]), dmg.has(int(w)))
	for cb in combos:
		_seam(cb, side)
	if hover_slot >= 0:
		var ring: PackedVector2Array = HqStickerKit.sector(c0, r0, r1, platter.wedge_deg(hover_slot), span, HqStickerKit.W_ARC_STEPS)
		ring.append(ring[0])
		draw_polyline(ring, Palette.CELL_ACID, side * HOVER_W, true)


## HQ3: a combo on the border its two wedges share: each half in its own doctrine's colour with a paper-white core, inner to outer radius.
func _seam(cb: Dictionary, side: float) -> void:
	var ends: PackedVector2Array = seam_ends(cb)
	if ends.is_empty():
		return
	var ws: Array = cb["wedges"]
	var along: Vector2 = (ends[1] - ends[0]).normalized()
	var perp := Vector2(-along.y, along.x)
	var w: float = side * SEAM_W
	var deg: float = seam_deg(cb)
	draw_line(ends[0], ends[1], Color(Palette.TOON_INK, 0.85), w * 1.25, true)
	for k in 2:
		var d: BCellDoctrineData = BCellDoctrine.doc_of(String(doc.get(int(ws[k]), "")))
		var col: Color = tag_color(d.tags[0]) if d != null else Palette.NET_CYAN
		# the half toward wedge k: the side its centre lies on
		var toward: float = signf(wrapf(platter.wedge_deg(int(ws[k])) - deg, -180.0, 180.0))
		var off: Vector2 = perp * toward * w * 0.22
		draw_line(ends[0] + off, ends[1] + off, col.lightened(0.25), w * 0.46, true)
	draw_line(ends[0], ends[1], Palette.PAPER, w * SEAM_CORE, true)
