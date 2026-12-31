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


## STFX4: one StickerFx per doctrine sticker (wedge index -> fx); the pointer over a wedge's die-cut peels it.
var _fx: Dictionary = {}
var _hot_wedge: int = -1


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and is_visible_in_tree():
		_hover_at(get_local_mouse_position())


## Peels the sticker under `p` (this control's space) and lets the last one go.
func _hover_at(p: Vector2) -> void:
	var hit: int = -1
	for w in _sorted_wedges():
		if _fx.has(w) and Geometry2D.is_point_in_polygon(p, sticker_polygon(int(w))):
			hit = int(w)
			break
	if hit == _hot_wedge:
		return
	if _fx.has(_hot_wedge):
		(_fx[_hot_wedge] as StickerFx).hover_exit()
	_hot_wedge = hit
	if _fx.has(hit):
		(_fx[hit] as StickerFx).hover_enter(p)


func _sync_fx() -> void:
	for w in _fx.keys():
		if not doc.has(w):
			(_fx[w] as StickerFx).queue_free()
			_fx.erase(w)
	for w in _sorted_wedges():
		var poly: PackedVector2Array = sticker_polygon(int(w))
		if poly.is_empty():
			continue
		var bb := Rect2(poly[0], Vector2.ZERO)
		for q in poly:
			bb = bb.expand(q)
		if not _fx.has(w):
			var fx: StickerFx = StickerFx.attach(self)
			fx.hides_host = false
			fx.visibility_changed.connect(queue_redraw)
			_fx[w] = fx
		var fxw: StickerFx = _fx[w]
		fxw.set_painter(_paint_wedge.bind(int(w)), bb)
		fxw.invalidate()


## Call Down: the stickers, the cracked wedges and the active combos to draw.
func show_doctrine(p_doc: Dictionary, p_dmg: Array[int], p_combos: Array[Dictionary], p_slot: int = -1) -> void:
	doc = p_doc.duplicate()
	dmg = p_dmg.duplicate()
	combos = p_combos.duplicate(true)
	hover_slot = p_slot
	_sync_fx()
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
	return sector_of(platter, size, w)


## The same for a wheel of `on` drawn into a control of `box` px.
static func sector_of(on: HqPlatter, box: Vector2, w: int) -> PackedVector2Array:
	if on == null or on.wedge_count() <= 0 or on.look == null:
		return PackedVector2Array()
	var side: float = minf(box.x, box.y)
	var span: float = 360.0 / float(on.wedge_count())
	var r0: float = on.look.r_in * side * 0.5
	var r1: float = on.look.r_out * side * 0.5
	return HqStickerKit.sector(box * 0.5, r0, r1, on.wedge_deg(w), span, HqStickerKit.W_ARC_STEPS)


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
		if _fx.has(w) and (_fx[w] as StickerFx).visible:
			continue  # the peeling sticker is the fx's
		HqStickerKit.doctrine_wedge(self, c0, r0, r1, platter.wedge_deg(int(w)), span, String(doc[w]), tag_color(d.tags[0]), dmg.has(int(w)))
	for cb in combos:
		_seam(cb, side)


## STFX4: sticker `w` at rest onto `ci`, this control's (0, 0) at `origin`.
func _paint_wedge(ci: CanvasItem, origin: Vector2, w: int) -> void:
	if platter == null or platter.wedge_count() <= 0 or not doc.has(w):
		return
	var d: BCellDoctrineData = BCellDoctrine.doc_of(String(doc[w]))
	if d == null:
		return
	var side: float = minf(size.x, size.y)
	var span: float = 360.0 / float(platter.wedge_count())
	HqStickerKit.doctrine_wedge(ci, origin + size * 0.5, platter.look.r_in * side * 0.5, platter.look.r_out * side * 0.5, platter.wedge_deg(w), span,
		String(doc[w]), tag_color(d.tags[0]), dmg.has(w))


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
