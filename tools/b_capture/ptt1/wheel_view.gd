extends Control
## PTT1b option (b), the designer's reference: a core (the ultimate talent slot), rings of segments going outward, each segment turned to
## straddle two inner ones (WheelGeom). A placed talent is a segment-shaped sticker that fills its segment, drawn by HqStickerKit
## (the /root wedge-sticker finish: die-cut edge, bevel, colour fill), icon only. An empty segment is an outline. When an outer segment and
## an inner segment it overlaps both hold stickers, their shared arc border lights as a bright seam (as the /root combo seam). The
## synergy is HYPOTHETICAL (no talent combo rule in content). The icons are the kit's six doctrine pictograms handed out in turn
## (there are no talent icons yet).

const Geom := preload("res://tools/b_capture/ptt1/wheel_geom.gd")
const ARC_STEPS := 14
const SEAM_PX := 13.0
const SEAM_A := 0.8
const ARC_DEG := 2.0
const WOBBLE_PX := 0.5
const WAVES := 3.0
const PEN_PX := 2.5
const PEN_A := 0.95
const CORE_STEPS := 120
const BENCH_FS := 11
const MARGIN := 18.0

## placed["ring:idx"] -> leaf {name, tag, bench, own, motif}; core: the core's leaf ({} = empty).
var placed: Dictionary = {}
var core: Dictionary = {}
## The synergy to mark: [ring, idx, inner_idx] or [] and its words.
var synergy: Array = []
var synergy_words: String = ""
var look: NotebookLook = NotebookLook.shared()
var _c: Vector2 = Vector2.ZERO
var _k: float = 1.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	_k = (minf(size.x, size.y - 150.0) * 0.5 - MARGIN) / Geom.RING_R1[Geom.COUNTS.size() - 1]
	_c = Vector2(size.x * 0.5, 70.0 + _k * Geom.RING_R1[Geom.COUNTS.size() - 1] + MARGIN)
	var hand: Font = Palette.hand()
	draw_string(Palette.marker(), Vector2(14.0, 36.0), "TALENTS", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, NotebookPieces.PEN)
	var big: float = _k * Geom.RING_R1[Geom.COUNTS.size() - 1]
	_disc(_c, Geom.CORE_R * _k, core)
	for ring in Geom.COUNTS.size():
		for idx in Geom.COUNTS[ring]:
			var leaf: Dictionary = placed.get("%d:%d" % [ring, idx], {})
			if leaf.is_empty():
				_pen_outline(_shape(ring, idx), ring * 10 + idx)
			else:
				HqStickerKit.doctrine_wedge(self, _c, Geom.RING_R0[ring] * _k, Geom.RING_R1[ring] * _k, Geom.mid_deg(ring, idx),
					Geom.pitch(ring) - Geom.GAP_DEG, "b_cell_doctrine_" + String(leaf["motif"]), _tint(leaf))
	for key in placed.keys():  # the BENCH tag lies ON the sticker, turned to the segment's mid-angle, inside its edge
		var leaf: Dictionary = placed[key]
		if bool(leaf["bench"]):
			var p: PackedStringArray = String(key).split(":")
			_bench_on(int(p[0]), int(p[1]))
	if synergy.size() == 3:
		var ring: int = int(synergy[0])
		var arc: Array[float] = Geom.shared_arc(ring, int(synergy[1]), int(synergy[2]))
		if not arc.is_empty():
			var r: float = (Geom.RING_R0[ring] + Geom.RING_R1[ring - 1]) * 0.5 * _k
			var pts := PackedVector2Array()
			var a0: float = arc[0] + Geom.GAP_DEG * 0.5
			var a1: float = arc[1] - Geom.GAP_DEG * 0.5
			for i in ARC_STEPS + 1:
				pts.append(HqStickerKit.polar(_c, r, lerpf(a0, a1, float(i) / float(ARC_STEPS))))
			# the seam in the zine's language: a highlighter swipe along the shared border, a pen line down its middle
			draw_polyline(pts, Color(Palette.CELL_ACID, SEAM_A), _k * SEAM_PX, true)
			draw_polyline(pts, Palette.CELL_PINK, _k * SEAM_PX * 0.3, true)
			var tw: float = hand.get_string_size(synergy_words, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 16.0
			var lr := Rect2(Vector2(size.x - tw - 10.0, 46.0), Vector2(tw, 28.0))
			draw_rect(lr, Color(Palette.CELL_ACID, 0.75))
			draw_string(hand, lr.position + Vector2(8.0, 20.0), synergy_words, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, NotebookPieces.PEN)
			NotebookInk.arrow(self, lr.position + Vector2(tw * 0.3, 30.0), pts[ARC_STEPS / 2], 0.25, NotebookPieces.PEN, 2.2, 9.0)
	draw_string(hand, Vector2(14.0, size.y - 22.0), "centre = the ultimate talent", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(NotebookPieces.PEN, 0.7))


## The BENCH tag lying on segment (`ring`, `idx`)'s sticker: its text runs along the segment (turned to the mid-angle, never upside
## down), centred near the outer edge, inside the sticker's keyline.
func _bench_on(ring: int, idx: int) -> void:
	var font: Font = Palette.display()
	var sz: Vector2 = HqStickerKit.bench_tag_size(font, "BENCH", BENCH_FS)
	var depth: float = (Geom.RING_R1[ring] - Geom.RING_R0[ring]) * _k
	var mid: float = Geom.mid_deg(ring, idx)
	var at: Vector2 = HqStickerKit.polar(_c, Geom.RING_R1[ring] * _k - depth * 0.14 - sz.y * 0.5 - 3.0, mid)
	var rot: float = deg_to_rad(mid)
	if mid > 90.0 and mid < 270.0:
		rot += PI
	draw_set_transform(at, rot, Vector2.ONE)
	HqStickerKit.bench_tag(self, Rect2(-sz * 0.5, sz), "BENCH", font, BENCH_FS)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The sticker's colour: the class's own talents amber, the any-class ones acid (no blue).
func _tint(leaf: Dictionary) -> Color:
	return Palette.CRT_AMBER if bool(leaf["own"]) else Palette.CELL_ACID


## A segment's shape: exactly the sticker's die-cut edge (HqStickerKit.wedge_outer's radii and span), sampled finely.
func _shape(ring: int, idx: int) -> PackedVector2Array:
	var r0: float = Geom.RING_R0[ring] * _k
	var r1: float = Geom.RING_R1[ring] * _k
	var span: float = Geom.pitch(ring) - Geom.GAP_DEG
	return HqStickerKit.sector(_c, r0 + (r1 - r0) * HqStickerKit.W_INSET, r1 - (r1 - r0) * HqStickerKit.W_INSET, Geom.mid_deg(ring, idx),
		span * (1.0 - HqStickerKit.W_INSET), maxi(2, ceili(span / ARC_DEG)))


## An empty segment: one confident ink line on the paper round the segment's shape. The wobble is a slow seeded wave that closes on
## itself, so the line holds still and never kinks.
func _pen_outline(poly: PackedVector2Array, seed: int) -> void:
	_pen_loop(poly, seed)


func _pen_loop(poly: PackedVector2Array, seed: int) -> void:
	var n: int = poly.size()
	var pts := PackedVector2Array()
	for i in n:
		var t: float = float(i) / float(n)
		var nrm: Vector2 = (poly[(i + 1) % n] - poly[(i - 1 + n) % n]).orthogonal().normalized()
		var w: float = sin(TAU * (WAVES + seed % 3) * t + float(seed)) * WOBBLE_PX
		pts.append(poly[i] + nrm * w)
	pts.append(pts[0])
	draw_polyline(pts, Color(Palette.INK, PEN_A), PEN_PX, true)


## The round core sticker (a disc die-cut like the wedges; its icon upright), or the empty outline.
func _disc(c: Vector2, r: float, leaf: Dictionary) -> void:
	if leaf.is_empty():
		var ring := PackedVector2Array()
		for i in CORE_STEPS:
			ring.append(c + Vector2(cos(TAU * float(i) / float(CORE_STEPS)), sin(TAU * float(i) / float(CORE_STEPS))) * r)
		_pen_loop(ring, 7)
		return
	var base: Color = Palette.CELL_PINK
	var inner: float = 1.0 - HqStickerKit.DIE - HqStickerKit.KEYLINE
	draw_circle(c + HqStickerKit.DROP * r, r, Color(Palette.INK, HqStickerKit.DROP_A))
	draw_circle(c, r, Palette.STICKER_DIE_CUT)
	draw_circle(c, r * (1.0 - HqStickerKit.DIE), Palette.INK)
	draw_circle(c, r * inner, base.lightened(HqStickerKit.BEVEL_LIGHT))
	draw_circle(c + Vector2(0.0, r * HqStickerKit.BEVEL), r * (inner - HqStickerKit.BEVEL), base.darkened(HqStickerKit.BEVEL_DARK))
	draw_circle(c + Vector2(0.0, r * HqStickerKit.BEVEL * 0.4), r * (inner - HqStickerKit.BEVEL * 1.4), base)
	var m: float = r * 1.15
	HqStickerKit.motif(self, String(leaf["motif"]), Rect2(c - Vector2(m, m) * 0.5, Vector2(m, m)), Palette.INK, Palette.PAPER)
