class_name TalentWheelView
extends Control
## PTT2b (designer 2026-11-29, option b of PTT1): an operative's talent sticker wheel, drawn from the art sketch (tools/b_capture/ptt1/
## wheel_view.gd): a round core sticker, three rings of die-cut wedge stickers (icon only, black die-cut edge), an empty segment as one
## pen outline, a BENCH tag beside the icon, and a highlighter seam on every synergy `TalentWheel.synergies` reports (the one function the
## raid also reads, so the picture shows what the raid applies). A view: it changes no state.
##
## Modes. VIEW draws only. MOVE (HQ): drag a sticker onto another segment (or click it, then click the segment) to move it; the move
## goes up as `move_requested("tal:OP@A@B")`. PLACE (a level-up): the offer entry's stickers lie in a tray under the wheel; drag each (or
## click it, then click a segment) onto the ring; the seams of the wheel as it would be, `preview_wheel()`, show at once; `is_complete()` says
## the placement is complete and `placement_text()` is the move's last part. Right-click on a sticker opens its ARCHIVE entry
## (ArchiveLookup tags on the hit areas). No tooltips.
##
## Art NEEDS still stood in here (see docs/handoff/art_ptt1/PTT2_HANDOFF.md): talent icons (the kit's six doctrine pictograms, handed out
## by the talent's tag), the round core sticker (drawn here from the kit's constants), the rotated tag and the pen-polygon helper (local).

signal move_requested(move: String)
## The placement (PLACE) changed: a sticker laid, lifted or swapped.
signal placement_changed

enum Mode { VIEW, MOVE, PLACE }

const MARGIN := 18.0
const TRAY_H := 92.0
const TRAY_K := 0.5
const TRAY_GAP := 22.0
const DRAG_PX := 6.0
const SEAM_PX := 13.0
const SEAM_A := 0.8
const WOBBLE_PX := 0.5
const WAVES := 3.0
const PEN_PX := 2.5
const PEN_A := 0.95
const BENCH_FS := 11
const BENCH_FS_MIN := 7
const TARGET_A := 0.28
const HELD_A := 0.45
const CORE_STEPS := 96

var content: RaidContent = null
## The operative's raid record: id, cls, wheel ({core, seg}), offers, tal.
var rec: Dictionary = {}
var mode: Mode = Mode.VIEW
## The offer entry being placed (PLACE): {k, core: true} or {k, m: [...], ring}.
var entry: Dictionary = {}
## PLACE: sticker j (TalentWheel.stickers(entry)) -> its cell, or NONE.
var placed: Array[int] = []
## The sticker in hand: a cell (MOVE, or a laid sticker in PLACE), a tray slot (TRAY + j) or NONE. `held` mirrors it for the HUD dock
## (a held sticker: a right-click puts it back).
var held: int = TalentWheelGeom.NONE
## Is `id` a BENCH talent (it works while the operative sits out)? Set by the owner.
var bench_of: Callable = Callable()

var _c: Vector2 = Vector2.ZERO
var _k: float = 1.0
var _hits: Array[TalentWheelHit] = []
var _pressed: bool = false
var _press_at: Vector2 = Vector2.ZERO
var _dragging: bool = false
var _armed: bool = false
var _mouse: Vector2 = Vector2.ZERO


func _init() -> void:
	name = "TalentWheel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = false


## Call Down: the content, the operative's record and the mode.
func setup(k: RaidContent, p_rec: Dictionary, p_mode: Mode = Mode.VIEW) -> TalentWheelView:
	content = k
	rec = p_rec
	mode = p_mode
	_clear_hold()
	_relayout()
	return self


## PLACE: starts placing offer entry `e` (a signature goes on the core at once).
func begin_place(e: Dictionary) -> void:
	entry = e
	mode = Mode.PLACE
	placed.clear()
	for i in TalentWheel.stickers(e).size():
		placed.append(TalentWheelGeom.NONE)
	if bool(e.get("core", false)):
		placed[0] = TalentWheel.CORE
	_clear_hold()
	_relayout()
	placement_changed.emit()


## PLACE: the stickers laid in ring order (what the plain `talent:OP@I` move does).
func place_in_order() -> void:
	if entry.is_empty() or bool(entry.get("core", false)):
		return
	for j in placed.size():
		placed[j] = TalentWheel.cell(int(entry["ring"]), j)
	_clear_hold()
	_relayout()
	placement_changed.emit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_relayout()


## True when every sticker of the entry has a segment.
func is_complete() -> bool:
	if entry.is_empty():
		return false
	for c in placed:
		if c == TalentWheelGeom.NONE:
			return false
	return true


## The placement text of the pick move (`talent:OP@I@PLACE`): "" for a signature; digits (sticker j -> its segment of the ring) for a sheet.
func placement_text() -> String:
	if entry.is_empty() or bool(entry.get("core", false)):
		return ""
	var s: String = ""
	for c in placed:
		s += str(c - TalentWheel.ring_start(int(entry["ring"])))
	return s


## The wheel as it would be once the entry is placed as now (the preview the seams are drawn from).
func preview_wheel() -> Dictionary:
	var w: Dictionary = (rec["wheel"] as Dictionary).duplicate(true)
	if mode != Mode.PLACE or entry.is_empty():
		return w
	var st: Array = TalentWheel.stickers(entry)
	for j in st.size():
		var c: int = placed[j]
		if c == TalentWheel.CORE:
			w["core"] = st[j]
		elif c >= 0:
			(w["seg"] as Array)[c] = st[j]
	return w


## The seams of the wheel as drawn: [{kind, a, b, ...}] (TalentWheel.synergies of the preview wheel).
func seams() -> Array:
	if content == null or not (rec.get("wheel") is Dictionary):
		return []
	return TalentWheel.synergies(preview_wheel(), content)


## The cell a sticker sits on for the picture's purposes: the talent on `c` of the preview wheel.
func talent_at(c: int) -> String:
	return TalentWheel.at(preview_wheel(), c)


func _clear_hold() -> void:
	held = TalentWheelGeom.NONE
	_pressed = false
	_dragging = false
	_armed = false


# ------------------------------------------------------------------ layout and hit areas

func _tray_h() -> float:
	return TRAY_H if mode == Mode.PLACE and not entry.is_empty() and not bool(entry.get("core", false)) else 0.0


func _relayout() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var th: float = _tray_h()
	_k = (minf(size.x, size.y - th) * 0.5 - MARGIN) / TalentWheelGeom.outer()
	_c = Vector2(size.x * 0.5, (size.y - th) * 0.5)
	_rebuild_hits()
	queue_redraw()


func _rebuild_hits() -> void:
	for h in _hits:
		h.queue_free()
	_hits.clear()
	if content == null or not (rec.get("wheel") is Dictionary):
		return
	var w: Dictionary = preview_wheel()
	var cells: Array[int] = [TalentWheel.CORE]
	for i in (w["seg"] as Array).size():
		cells.append(i)
	for c in cells:
		var h := TalentWheelHit.new()
		h.name = "Cell_%d" % c
		h.cell = c
		h.poly = TalentWheelGeom.shape(_c, _k, c)
		_add_hit(h, TalentWheel.at(w, c))
	if _tray_h() > 0.0:
		var st: Array = TalentWheel.stickers(entry)
		for j in st.size():
			if placed[j] != TalentWheelGeom.NONE:
				continue
			var h := TalentWheelHit.new()
			h.name = "Tray_%d" % j
			h.cell = TalentWheelHit.TRAY + j
			h.poly = _tray_shape(j)
			_add_hit(h, String(st[j]))


func _add_hit(h: TalentWheelHit, id: String) -> void:
	h.position = Vector2.ZERO
	h.size = size
	h.mouse_filter = Control.MOUSE_FILTER_STOP
	if id != "":
		ArchiveLookup.tag(h, ArchiveLookup.TALENTS, id)
	h.gui_input.connect(_hit_input.bind(h))
	add_child(h)
	_hits.append(h)


## The tray slot j's centre.
func _tray_at(j: int) -> Vector2:
	var n: int = TalentWheel.stickers(entry).size()
	var ring: int = int(entry["ring"])
	var kt: float = _k * TRAY_K
	var w: float = 2.0 * sin(deg_to_rad(TalentWheelGeom.pitch(ring) - TalentWheelGeom.GAP_DEG) * 0.5) * TalentWheelGeom.RING_R1[ring] * kt + TRAY_GAP
	return Vector2(size.x * 0.5 + (float(j) - float(n - 1) * 0.5) * w, size.y - TRAY_H * 0.5)


## The wedge centre of tray slot j: the wedge points up from it.
func _tray_c(j: int) -> Vector2:
	var ring: int = int(entry["ring"])
	var rmid: float = (TalentWheelGeom.RING_R0[ring] + TalentWheelGeom.RING_R1[ring]) * 0.5 * _k * TRAY_K
	return _tray_at(j) + Vector2(0.0, rmid)


func _tray_shape(j: int) -> PackedVector2Array:
	var ring: int = int(entry["ring"])
	var r0: float = TalentWheelGeom.RING_R0[ring] * _k * TRAY_K
	var r1: float = TalentWheelGeom.RING_R1[ring] * _k * TRAY_K
	return HqStickerKit.wedge_outer(_tray_c(j), r0, r1, 0.0, TalentWheelGeom.pitch(ring) - TalentWheelGeom.GAP_DEG)


# ------------------------------------------------------------------ interaction

func _hit_input(e: InputEvent, h: TalentWheelHit) -> void:
	var mb := e as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed and held != TalentWheelGeom.NONE:
		_clear_hold()  # a sticker in hand is put back
		queue_redraw()
		return
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
		_mouse = get_local_mouse_position()
		if mb.pressed:
			_press(h.cell)
		else:
			_release()
		accept_event()
		return
	var mm := e as InputEventMouseMotion
	if mm != null:
		_mouse = get_local_mouse_position()
		if _pressed and _mouse.distance_to(_press_at) > DRAG_PX:
			_dragging = true
		if held != TalentWheelGeom.NONE:
			queue_redraw()


func _gui_input(e: InputEvent) -> void:
	var mm := e as InputEventMouseMotion
	if mm != null and held != TalentWheelGeom.NONE:
		_mouse = get_local_mouse_position()
		queue_redraw()


func _press(cell: int) -> void:
	if mode == Mode.VIEW:
		return
	if _armed and held != TalentWheelGeom.NONE:
		_drop(held, cell)  # click, click: the second click is the drop
		_clear_hold()
		queue_redraw()
		return
	if _can_lift(cell):
		held = cell
		_pressed = true
		_dragging = false
		_press_at = get_local_mouse_position()
		queue_redraw()


func _release() -> void:
	if not _pressed:
		return
	_pressed = false
	if _dragging:
		var to: int = _cell_under(get_local_mouse_position())
		_drop(held, to)
		_clear_hold()
	else:
		_armed = true  # a click: the sticker is in hand, the next click drops it
	queue_redraw()


## Can the sticker (or empty place) at `cell` be picked up now.
func _can_lift(cell: int) -> bool:
	if cell >= TalentWheelHit.TRAY:
		return mode == Mode.PLACE
	if cell == TalentWheel.CORE:
		return false  # the core is fixed
	if mode == Mode.MOVE:
		return TalentWheel.at(rec["wheel"], cell) != ""
	return mode == Mode.PLACE and placed.has(cell)


## The cell under local point `p`: a wheel cell, TRAY (the tray area: put it back) or NONE.
func _cell_under(p: Vector2) -> int:
	var c: int = TalentWheelGeom.cell_at((p - _c) / _k)
	if c != TalentWheelGeom.NONE:
		return c
	if _tray_h() > 0.0 and p.y > size.y - TRAY_H:
		return TalentWheelHit.TRAY
	return TalentWheelGeom.NONE


func _drop(from: int, to: int) -> void:
	if to == TalentWheelGeom.NONE or from == to:
		return
	if mode == Mode.MOVE:
		if from >= 0 and to >= 0 and _move_legal(from, to):
			move_requested.emit("tal:%d@%d@%d" % [int(rec["id"]), from, to])
		return
	if mode != Mode.PLACE:
		return
	var j: int = from - TalentWheelHit.TRAY if from >= TalentWheelHit.TRAY else placed.find(from)
	if j < 0:
		return
	if to >= TalentWheelHit.TRAY:  # onto the tray: lift it off the wheel
		placed[j] = TalentWheelGeom.NONE
	elif _target_ok(to):
		var other: int = placed.find(to)
		if other >= 0 and other != j:
			placed[other] = placed[j]  # a swap (NONE when it came from the tray)
		placed[j] = to
	else:
		return
	_relayout()
	placement_changed.emit()


## Is segment `c` one the entry's stickers may take.
func _target_ok(c: int) -> bool:
	if entry.is_empty() or c < 0:
		return false
	return TalentWheel.ring_of(c) == int(entry.get("ring", -1)) and TalentWheel.at(rec["wheel"], c) == ""


func _move_legal(a: int, b: int) -> bool:
	var x: Dictionary = {"wheel": rec["wheel"], "offers": rec.get("offers", []), "tal": rec.get("tal", [])}
	return TalentWheel.why_move(x, a, b).is_empty()


## Cells a held sticker may go to now (lit as targets).
func targets() -> Array[int]:
	var out: Array[int] = []
	if held == TalentWheelGeom.NONE:
		return out
	var n: int = (rec["wheel"]["seg"] as Array).size()
	for c in n:
		if mode == Mode.MOVE and held >= 0 and c != held and _move_legal(held, c):
			out.append(c)
		elif mode == Mode.PLACE and _target_ok(c):
			out.append(c)
	return out


# ------------------------------------------------------------------ drawing

func _draw() -> void:
	if content == null or not (rec.get("wheel") is Dictionary) or _k <= 0.0:
		return
	var w: Dictionary = preview_wheel()
	var lit: Array[int] = targets()
	if mode == Mode.PLACE and held == TalentWheelGeom.NONE and not entry.is_empty() and not bool(entry.get("core", false)):
		for c in (w["seg"] as Array).size():  # nothing in hand: the ring the sheet fills is marked
			if _target_ok(c) and not placed.has(c):
				lit.append(c)
	_core(w, lit)
	for c in (w["seg"] as Array).size():
		var id: String = TalentWheel.at(w, c)
		var ri: Vector2i = TalentWheelGeom.ring_idx(c)
		if id == "" or c == held:
			if lit.has(c):
				draw_colored_polygon(TalentWheelGeom.shape(_c, _k, c), Color(Palette.CELL_ACID, TARGET_A))
			_pen_loop(TalentWheelGeom.shape(_c, _k, c), c)
		if id != "":
			_wedge(_c, _k, ri.x, TalentWheelGeom.mid_deg(ri.x, ri.y), id, c == held)
	for c in (w["seg"] as Array).size():  # the BENCH tags lie on the stickers
		var id: String = TalentWheel.at(w, c)
		if id != "" and c != held and bench_of.is_valid() and bool(bench_of.call(id)):
			var ri: Vector2i = TalentWheelGeom.ring_idx(c)
			_bench_on(ri.x, ri.y)
	for s in seams():
		var pts: PackedVector2Array = TalentWheelGeom.seam(_c, _k, int(s["a"]), int(s["b"]))
		if pts.size() >= 2:
			draw_polyline(pts, Color(Palette.CELL_ACID, SEAM_A), _k * SEAM_PX, true)
			draw_polyline(pts, Palette.CELL_PINK, _k * SEAM_PX * 0.3, true)
	if _tray_h() > 0.0:
		var st: Array = TalentWheel.stickers(entry)
		for j in st.size():
			if placed[j] == TalentWheelGeom.NONE and held != TalentWheelHit.TRAY + j:
				var ring: int = int(entry["ring"])
				_wedge(_tray_c(j), _k * TRAY_K, ring, 0.0, String(st[j]), false)
	if held != TalentWheelGeom.NONE:
		_ghost()


## The sticker in hand follows the mouse (a wedge of its ring, or the core's disc).
func _ghost() -> void:
	var id: String = ""
	var ring: int = 0
	if held >= TalentWheelHit.TRAY:
		id = String(TalentWheel.stickers(entry)[held - TalentWheelHit.TRAY])
		ring = int(entry["ring"])
	elif held >= 0:
		id = TalentWheel.at(preview_wheel(), held)
		ring = TalentWheel.ring_of(held)
	if id == "":
		return
	var rmid: float = (TalentWheelGeom.RING_R0[ring] + TalentWheelGeom.RING_R1[ring]) * 0.5 * _k * 0.8
	_wedge(_mouse + Vector2(0.0, rmid), _k * 0.8, ring, 0.0, id, false)


func _wedge(c: Vector2, k: float, ring: int, deg_mid: float, id: String, off: bool) -> void:
	HqStickerKit.doctrine_wedge(self, c, TalentWheelGeom.RING_R0[ring] * k, TalentWheelGeom.RING_R1[ring] * k, deg_mid,
		TalentWheelGeom.pitch(ring) - TalentWheelGeom.GAP_DEG, "b_cell_doctrine_" + _motif(id), _tint(id), off, Palette.INK)


## STAND-IN icon: the kit's six doctrine pictograms by the talent's tag (no talent icons yet).
func _motif(id: String) -> String:
	var tg: String = TalentWheel.tag_of(id, content)
	var i: int = TalentWheel.cfg().tags.find(tg)
	if i < 0:
		i = 0
		for ch in id:
			i += ch.unicode_at(0)
	return HqStickerKit.MOTIFS[i % HqStickerKit.MOTIFS.size()]


## The class's own talents amber, the any-class ones acid (the sketch's rule).
func _tint(id: String) -> Color:
	var t: BTalentData = content.talents.get(id) as BTalentData
	return Palette.CRT_AMBER if t != null and t.class_id == String(rec.get("cls", "")) else Palette.CELL_ACID


## The core: the round pink sticker (STAND-IN, drawn from the kit's constants), or its pen outline.
func _core(w: Dictionary, lit: Array[int]) -> void:
	var r: float = TalentWheelGeom.CORE_R * _k
	var id: String = TalentWheel.at(w, TalentWheel.CORE)
	if id == "":
		_pen_loop(TalentWheelGeom.shape(_c, _k, TalentWheel.CORE), 7)
		return
	var base: Color = Palette.CELL_PINK
	var inner: float = 1.0 - HqStickerKit.DIE - HqStickerKit.KEYLINE
	draw_circle(_c + HqStickerKit.DROP * r, r, Color(Palette.INK, HqStickerKit.DROP_A))
	draw_circle(_c, r, Palette.INK)
	draw_circle(_c, r * (1.0 - HqStickerKit.DIE), Palette.INK)
	draw_circle(_c, r * inner, base.lightened(HqStickerKit.BEVEL_LIGHT))
	draw_circle(_c + Vector2(0.0, r * HqStickerKit.BEVEL), r * (inner - HqStickerKit.BEVEL), base.darkened(HqStickerKit.BEVEL_DARK))
	draw_circle(_c + Vector2(0.0, r * HqStickerKit.BEVEL * 0.4), r * (inner - HqStickerKit.BEVEL * 1.4), base)
	var m: float = r * 1.15
	HqStickerKit.motif(self, _motif(id), Rect2(_c - Vector2(m, m) * 0.5, Vector2(m, m)), Palette.INK, Palette.PAPER)


## The BENCH tag lying on segment (ring, idx)'s sticker BESIDE the icon, text along the segment, inside its edge (the font shrinks to fit).
func _bench_on(ring: int, idx: int) -> void:
	var font: Font = Palette.display()
	var words: String = tr("BENCH")
	var fs: int = BENCH_FS
	var slot: Dictionary = {}
	var sz: Vector2 = Vector2.ZERO
	while fs >= BENCH_FS_MIN:
		sz = HqStickerKit.bench_tag_size(font, words, fs)
		slot = TalentWheelGeom.tag_slot(ring, _k, sz.x, sz.y)
		if bool(slot["ok"]):
			break
		fs -= 1
	if slot.is_empty():
		return
	var mid: float = TalentWheelGeom.mid_deg(ring, idx) + float(slot["off_deg"])
	var rmid: float = (TalentWheelGeom.RING_R0[ring] + TalentWheelGeom.RING_R1[ring]) * 0.5 * _k
	var rot: float = deg_to_rad(mid)
	if mid > 90.0 and mid < 270.0:
		rot += PI
	draw_set_transform(HqStickerKit.polar(_c, rmid, mid), rot, Vector2.ONE)
	HqStickerKit.bench_tag(self, Rect2(-sz * 0.5, sz), words, font, maxi(fs, BENCH_FS_MIN))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## A closed pen loop round `poly`: one ink line with a slow seeded wobble that closes on itself (STAND-IN for the kit's pen helper).
func _pen_loop(poly: PackedVector2Array, seed: int) -> void:
	var n: int = poly.size()
	var pts := PackedVector2Array()
	for i in n:
		var t: float = float(i) / float(n)
		var nrm: Vector2 = (poly[(i + 1) % n] - poly[(i - 1 + n) % n]).orthogonal().normalized()
		pts.append(poly[i] + nrm * sin(TAU * (WAVES + seed % 3) * t + float(seed)) * WOBBLE_PX)
	pts.append(pts[0])
	draw_polyline(pts, Color(Palette.INK, PEN_A), PEN_PX, true)
