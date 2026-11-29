extends Control
## PTT1 option (b): the talent sticker wheel. HqPlatter discs nested as rings (the same disc the HQ /root doctrine wedges sit on), talent
## stickers in the /root wedge-sticker language (paper tab, tag strip on top, name) placed in the wedges; the rings run outward. A
## sticker on the ring above the same (or a touching) wedge combines with it: a cyan arc and a name, as the /root combos. The combo
## and its name are HYPOTHETICAL (no talent combo rule in content). The tray holds the stickers not placed yet.

const WEDGES := 5
const RING_SIDE: Array[float] = [0.46, 0.74, 1.0]  # inner, middle, outer disc side as a share of the wheel side
const RING_MID: Array[float] = [0.17, 0.32, 0.45]  # where a sticker's centre sits, a share of the wheel side from the hub
const STICKER: Array[Vector2] = [Vector2(0.19, 0.095), Vector2(0.21, 0.105), Vector2(0.23, 0.115)]
const FONT_SHARE := 0.036
const STRIP_SHARE := 0.32
const SHADOW := Vector2(0.004, 0.006)
const TRAY_W := Vector2(100.0, 50.0)
const BENCH_PX := 11
const BENCH_PAD := Vector2(3.0, 1.0)

## placed[ring] = {wedge: leaf}.
var placed: Array[Dictionary] = [{}, {}, {}]
var tray: Array[Dictionary] = []
## A free wedge the held sticker would go on: [ring, wedge] or [].
var hover: Array = []
## The sticker lifted from the tray (drawn over the hover slot, a little raised); {} = none.
var held: Dictionary = {}
var combo: Array = []
var combo_label: String = ""
var _plat: Array[HqPlatter] = []
var _centre: Vector2 = Vector2.ZERO
var _side: float = 0.0


class Overlay extends Control:
	var owner_view: Control = null

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		owner_view.call("paint", self)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Lays the wheel and the tray out for the current size (call after `size` is set and the data is in).
func build() -> void:
	for c in get_children():
		remove_child(c)
		c.free()
	_plat.clear()
	_side = minf(size.x - 20.0, size.y - 262.0)
	_centre = Vector2(size.x * 0.5, 54.0 + _side * 0.5)
	for k in [2, 1, 0]:  # the outer disc first, the inner ones over it
		var pl := HqPlatter.new()
		pl.hub_text = "TALENTS" if k == 0 else ""
		var s: float = _side * RING_SIDE[k]
		pl.position = _centre - Vector2(s, s) * 0.5
		pl.size = Vector2(s, s)
		pl.custom_minimum_size = Vector2.ZERO
		pl.show_integrity(WEDGES, WEDGES, false)
		add_child(pl)
		_plat.append(pl)
	_plat.reverse()  # now index = ring
	var ov := Overlay.new()
	ov.owner_view = self
	ov.position = Vector2.ZERO
	ov.size = size
	add_child(ov)
	ov.queue_redraw()


func _pt(ring: int, wedge: int) -> Vector2:
	var a: float = deg_to_rad(_plat[ring].wedge_deg(wedge))
	return _centre + Vector2(sin(a), -cos(a)) * RING_MID[ring] * _side


func _slot_rect(ring: int, wedge: int) -> Rect2:
	var sz: Vector2 = STICKER[ring] * _side
	return Rect2(_pt(ring, wedge) - sz * 0.5, sz)


func paint(ci: Control) -> void:
	var font: Font = Palette.display()
	var hand: Font = Palette.hand()
	ci.draw_string(Palette.marker(), Vector2(14.0, 36.0), "TALENTS", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, NotebookPieces.PEN)
	for k in 3:
		var a: float = deg_to_rad(_plat[k].start_deg())
		var lp: Vector2 = _centre + Vector2(sin(a), -cos(a)) * (RING_MID[k] + 0.07) * _side
		if k < 2:
			continue
		ci.draw_string(hand, Vector2(size.x - 150.0, 36.0), "ring %d = pick %d" % [k + 1, k + 1], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(NotebookPieces.PEN, 0.7))
	for cb in combo:
		var ra: Rect2 = _slot_rect(int(cb[0][0]), int(cb[0][1]))
		var rb: Rect2 = _slot_rect(int(cb[1][0]), int(cb[1][1]))
		var cy: Color = Palette.NET_CYAN
		var u: Rect2 = ra.merge(rb).grow(5.0)
		ci.draw_rect(u, cy, false, _side * 0.012)
		var tw: float = hand.get_string_size(combo_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 16.0
		var lr := Rect2(Vector2(size.x - tw - 8.0, _centre.y + _side * 0.5 + 6.0), Vector2(tw, 26.0))
		ci.draw_rect(lr, cy)
		ci.draw_string(hand, lr.position + Vector2(8.0, 19.0), combo_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Palette.TOON_INK)
		ci.draw_line(u.get_center() + Vector2(0.0, u.size.y * 0.5), lr.position + Vector2(tw * 0.5, 0.0), cy, 2.0, true)
	if hover.size() == 2:
		var hr: Rect2 = _slot_rect(int(hover[0]), int(hover[1]))
		ci.draw_arc(hr.get_center(), _side * 0.06, 0.0, TAU, 32, Palette.CELL_ACID, _side * 0.008, true)
	for k in 3:
		for w in placed[k].keys():
			_sticker(ci, _slot_rect(k, int(w)), placed[k][w], font, 1.0, 0.0)
	# the tray: the stickers still on their sheet, in rows under the wheel
	var ty: float = _centre.y + _side * 0.5 + 44.0
	ci.draw_string(hand, Vector2(14.0, ty - 6.0), "STICKERS TO PLACE", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(NotebookPieces.PEN, 0.7))
	var per: int = maxi(1, floori((size.x - 20.0) / (TRAY_W.x + 6.0)))
	for i in tray.size():
		var r := Rect2(Vector2(10.0 + (i % per) * (TRAY_W.x + 6.0), ty + (i / per) * (TRAY_W.y + 8.0)), TRAY_W)
		_sticker(ci, r, tray[i], font, 1.0, 0.0)
	if not held.is_empty() and hover.size() == 2:
		var hr: Rect2 = _slot_rect(int(hover[0]), int(hover[1]))
		_sticker(ci, Rect2(hr.position + Vector2(_side * 0.05, -_side * 0.07), hr.size * 1.05), held, font, 0.92, 0.0)


func _sticker(ci: Control, r: Rect2, leaf: Dictionary, font: Font, alpha: float, _rot: float) -> void:
	var side: float = _side
	var fs: int = maxi(8, roundi(minf(r.size.x * 0.17, side * FONT_SHARE)))
	ci.draw_rect(Rect2(r.position + SHADOW * side, r.size), Color(Palette.TOON_INK, 0.6 * alpha))
	ci.draw_rect(r, Color(Palette.PAPER, alpha))
	var strip := Rect2(r.position, Vector2(r.size.x, r.size.y * STRIP_SHARE))
	ci.draw_rect(strip, Color(RootDoctrineLayer.tag_color(String(leaf["tag"])), alpha))
	ci.draw_string(font, Vector2(strip.position.x, strip.end.y - 2.0), "CLASS" if bool(leaf["own"]) else "ANY", HORIZONTAL_ALIGNMENT_CENTER, strip.size.x, maxi(6, fs - 3), Color(Palette.TOON_INK, alpha))
	ci.draw_multiline_string(font, Vector2(r.position.x + 2.0, strip.end.y + fs), String(leaf["name"]), HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 4.0, fs - 1, 2, Color(Palette.TOON_INK, alpha))
	if bool(leaf["bench"]):
		var bw := "BENCH"
		var bs: Vector2 = font.get_string_size(bw, HORIZONTAL_ALIGNMENT_LEFT, -1, BENCH_PX) + BENCH_PAD * 2.0
		var br := Rect2(Vector2(r.end.x - bs.x * 0.75, r.position.y - bs.y * 0.7), bs)
		ci.draw_rect(br, NotebookPieces.PEN)
		ci.draw_rect(br.grow(-1.2), Palette.CRT_AMBER)
		ci.draw_string(font, Vector2(br.position.x + BENCH_PAD.x, br.end.y - BENCH_PAD.y - 1.0), bw, HORIZONTAL_ALIGNMENT_LEFT, -1, BENCH_PX, NotebookPieces.PEN)
