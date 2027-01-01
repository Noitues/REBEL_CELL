class_name TalentWheelView
extends Control
## PTT2b (designer 2026-11-29, option b of PTT1): an operative's talent sticker wheel, drawn from the art sketch (tools/b_capture/ptt1/
## wheel_view.gd): a round core sticker, three rings of die-cut wedge stickers (icon only, black die-cut edge), an empty segment as one
## pen outline, a BENCH tag beside the icon, and a highlighter seam on every synergy `TalentWheel.synergies` reports (the one function the
## raid also reads, so the picture shows what the raid applies). A view: it changes no state.
##
## Modes. VIEW draws only (HQ: PK1 / T2, stickers are fixed, there is no move). PLACE (a level-up): the offer entry's stickers lie in a tray under the wheel; drag each (or
## click it, then click a segment) onto the ring; the seams of the wheel as it would be, `preview_wheel()`, show at once; `is_complete()` says
## the placement is complete and `placement_text()` is the move's last part. Right-click on a sticker opens its ARCHIVE entry
## (ArchiveLookup tags on the hit areas). No tooltips.
##
## Art (PTT8, the approved PTT7 look): D stickers laid straight on the notebook page, no card behind the wheel (TalentStickerKit): the
## page's ruled lines show between them; an empty slot is a dashed ink cut guide; the icons are the bold silhouettes of
## TalentPictograms, 36 / 40 / 44 px by ring and 40 in the core, at the polar centroid; the seam is an acid highlighter.

## The placement (PLACE) changed: a sticker laid, lifted or swapped.
signal placement_changed
## The pointer is on the sticker of this talent, on the wheel or in the tray; "": it left it.
signal pointed(id: String)

enum Mode { VIEW, PLACE }

const MARGIN := 18.0
const TRAY_H := 92.0
const TRAY_K := 0.5
const TRAY_GAP := 22.0
const DRAG_PX := 6.0
const SEAM_PX := 7.0
const SEAM_A := 0.9
## The core's bullseye ring: radius share and width (px).
const BULL_AT := 0.62
const BULL_PX := 4.0
## Icon squares in px of the 1280x720 frame (divided by the canvas scale when drawn), inner to outer ring, and the core's.
const ICON_PX: Array[float] = [36.0, 40.0, 44.0]
const CORE_ICON_PX := 40.0
## PTT2: the icon squares of a wheel2 wheel (the thick MAJOR ring, then the two thin MINOR rings).
const ICON_PX_W2: Array[float] = [48.0, 34.0, 34.0]
## The least room (frame px) between an icon square and the sticker face's edge.
const ICON_CLEAR := 2.0
## FWB39: the ink's multiply shader and how much paint under a stroke thins it (kit README, NF19 "Ink").
const INK_SHADER := "res://shaders/kit/talent_wheel_ink.gdshader"
const INK_COVERAGE := 0.45
## FWB44 (art NF32): the tray / drag / highlight kit (TalentWheelUi). The highlight and the stencil card are shaders on two nodes over the wheel.
const HL_SHADER := "res://shaders/kit/talent_wheel_highlight.gdshader"
const STENCIL_SHADER := "res://shaders/kit/talent_wheel_stencil.gdshader"
const BENCH_FS := 11
const BENCH_FS_MIN := 7
const TARGET_A := 0.28
const CORE_STEPS := 96

var content: RaidContent = null
## The operative's raid record: id, cls, wheel ({core, seg}), offers, tal.
var rec: Dictionary = {}
var mode: Mode = Mode.VIEW
## The offer entry being placed (PLACE): {k, core: true} or {k, m: [...], ring}.
var entry: Dictionary = {}
## PLACE: sticker j (TalentWheel.stickers(entry)) -> its cell, or NONE.
var placed: Array[int] = []
## The sticker in hand: a cell (a laid sticker in PLACE), a tray slot (TRAY + j) or NONE. `held` mirrors it for the HUD dock
## (a held sticker: a right-click puts it back).
var held: int = TalentWheelGeom.NONE
## Is `id` a BENCH talent (it works while the operative sits out)? Set by the owner.
var bench_of: Callable = Callable()
## PTT2 (wheel2): 1 = a placed sheet may take an occupied cell (TalentWheel2.places' sticker_fixed); set by the owner.
var fixed: int = 0

var _c: Vector2 = Vector2.ZERO
var _k: float = 1.0
var _hits: Array[TalentWheelHit] = []
var _pressed: bool = false
var _press_at: Vector2 = Vector2.ZERO
var _dragging: bool = false
var _armed: bool = false
var _mouse: Vector2 = Vector2.ZERO
var _gfx: StickerFx = null        ## STFX2: the sticker in hand
var _gfx_id: String = ""
var _drop_ok: bool = false
var _tray_fx: Dictionary = {}      ## STFX3: tray slot j -> its StickerFx (made at the first hover; the hover peel)
var _last_stencil: Dictionary = {} ## STFX3: the MAJOR stencil card as last drawn in hand (a drop slams and dissolves it there)
const GHOST_MARGIN_PX := 24.0   ## the painted ghost's room for its tilt and drop shadow
## FWB39 (art NF19): the sprayed paint and the ballpoint ink of the kit look sit on two nodes drawn behind this one (so the seams, tags and the
## sticker in hand stay on top). `_paint_tex` is the composed paint of the wheel as drawn.
var _paint_node: Control = null
var _ink_node: Control = null
var _paint_tex: Texture2D = null
var _paint_key: String = ""
## FWB44: the highlight scribble (a mesh per lit slot, multiply) and the stencil card of a MAJOR in hand (the hole cut in a shader).
var _hl_node: Control = null
var _card_node: Control = null
var _hl_cells: Array[int] = []


func _init() -> void:
	name = "TalentWheel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED  # the stickers' halftone and grain tile
	clip_contents = false
	_paint_node = _layer_node("Paint", _draw_paint)
	_ink_node = _layer_node("Ink", _draw_ink)
	var mat := ShaderMaterial.new()
	mat.shader = load(INK_SHADER) as Shader
	mat.set_shader_parameter("coverage", INK_COVERAGE)
	_ink_node.material = mat
	_hl_node = _top_node("Highlight", _draw_hl, HL_SHADER)
	_hl_node.show_behind_parent = true  # over the paint and the ink, under the seams, the tray and the sticker in hand
	_card_node = _top_node("StencilCard", _draw_card, STENCIL_SHADER)


## Call Down: the content, the operative's record and the mode.
func setup(k: RaidContent, p_rec: Dictionary, p_mode: Mode = Mode.VIEW) -> TalentWheelView:
	content = k
	rec = p_rec
	mode = p_mode
	_clear_hold()
	_relayout()
	return self


## PTT2: is this a wheel2 wheel (a thick MAJOR ring, two thin MINOR rings, no seams)?
func is_w2() -> bool:
	return TalentWheel2.is_w2(rec.get("wheel"))


func _r0(ring: int) -> float:
	return TalentWheelGeom.r0(ring, is_w2())


func _r1(ring: int) -> float:
	return TalentWheelGeom.r1(ring, is_w2())


## The ring sticker j of the entry belongs on (wheel2: the MAJOR on ring 0, its MINORs on ring 1; before: the entry's ring).
func _sring(j: int) -> int:
	if is_w2():
		return 0 if j == 0 else 1
	return int(entry["ring"])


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
	if is_w2():
		var cells: Array = TalentWheel2.placement(rec["wheel"], "")
		if cells.is_empty():
			return
		for j in placed.size():
			placed[j] = int(cells[j])
	else:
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
		s += str(c) if is_w2() else str(c - TalentWheel.ring_start(int(entry["ring"])))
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
	if content == null or not (rec.get("wheel") is Dictionary) or is_w2():
		return []  # wheel2: position has no effect, no seams
	return TalentWheel.synergies(preview_wheel(), content)


## The cell a sticker sits on for the picture's purposes: the talent on `c` of the preview wheel.
func talent_at(c: int) -> String:
	return TalentWheel.at(preview_wheel(), c)


func _clear_hold() -> void:
	_ghost_end(_drop_ok)
	_drop_ok = false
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
	_tray_free()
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
		h.poly = TalentWheelGeom.shape(_c, _k, c, is_w2())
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
			h.mouse_entered.connect(_tray_hover.bind(j, true))
			h.mouse_exited.connect(_tray_hover.bind(j, false))


func _add_hit(h: TalentWheelHit, id: String) -> void:
	h.position = Vector2.ZERO
	h.size = size
	h.mouse_filter = Control.MOUSE_FILTER_STOP
	if id != "":
		ArchiveLookup.tag(h, ArchiveLookup.TALENTS, id)
		h.mouse_entered.connect(pointed.emit.bind(id))
		h.mouse_exited.connect(pointed.emit.bind(""))
	h.gui_input.connect(_hit_input.bind(h))
	add_child(h)
	_hits.append(h)


## The tray slot j's centre.
func _tray_at(j: int) -> Vector2:
	var n: int = TalentWheel.stickers(entry).size()
	var total: float = 0.0
	var left: float = 0.0
	for i in n:
		var w: float = _tray_w(i)
		if i == j:
			left = total + w * 0.5
		total += w
	return Vector2(size.x * 0.5 - total * 0.5 + left, size.y - TRAY_H * 0.5)


## The room tray slot j takes (its chord and the gap).
func _tray_w(j: int) -> float:
	var tid: String = _tray_id(j)
	if _ui_on() and TalentWheelUi.has(tid):
		return TalentWheelUiItem.item_size(tid).x * _tray_k() + _ui_num("tray_gap") * _png_k()
	var ring: int = _sring(j)
	return 2.0 * sin(deg_to_rad(TalentWheelGeom.pitch(ring) - TalentWheelGeom.GAP_DEG) * 0.5) * _r1(ring) * _k * TRAY_K + TRAY_GAP


## The wedge centre of tray slot j: the wedge points up from it.
func _tray_c(j: int) -> Vector2:
	var ring: int = _sring(j)
	var rmid: float = (_r0(ring) + _r1(ring)) * 0.5 * _k * TRAY_K
	return _tray_at(j) + Vector2(0.0, rmid)


func _tray_shape(j: int) -> PackedVector2Array:
	var tid: String = _tray_id(j)
	if _ui_on() and TalentWheelUi.has(tid):  # the item's box, tilted as it is drawn
		var half: Vector2 = TalentWheelUiItem.item_size(tid) * _tray_k() * 0.5
		var out := PackedVector2Array()
		for q in [Vector2(-half.x, -half.y), Vector2(half.x, -half.y), Vector2(half.x, half.y), Vector2(-half.x, half.y)]:
			out.append(_tray_at(j) + (q as Vector2).rotated(_tray_tilt(j)))
		return out
	var ring: int = _sring(j)
	var r0: float = _r0(ring) * _k * TRAY_K
	var r1: float = _r1(ring) * _k * TRAY_K
	return TalentStickerKit.die_shape(HqStickerKit.wedge_outer(_tray_c(j), r0, r1, 0.0, TalentWheelGeom.pitch(ring) - TalentWheelGeom.GAP_DEG),
		_short(ring, _k * TRAY_K))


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
	return mode == Mode.PLACE and placed.has(cell)


## The cell under local point `p`: a wheel cell, TRAY (the tray area: put it back) or NONE.
func _cell_under(p: Vector2) -> int:
	var c: int = TalentWheelGeom.cell_at((p - _c) / _k, is_w2())
	if c != TalentWheelGeom.NONE:
		return c
	if _tray_h() > 0.0 and p.y > size.y - TRAY_H:
		return TalentWheelHit.TRAY
	return TalentWheelGeom.NONE


func _drop(from: int, to: int) -> void:
	if to == TalentWheelGeom.NONE or from == to:
		return
	if mode != Mode.PLACE:
		return
	var j: int = from - TalentWheelHit.TRAY if from >= TalentWheelHit.TRAY else placed.find(from)
	if j < 0:
		return
	if to >= TalentWheelHit.TRAY:  # onto the tray: lift it off the wheel
		placed[j] = TalentWheelGeom.NONE
	elif _target_ok(to, j):
		var other: int = placed.find(to)
		if other >= 0 and other != j:
			placed[other] = placed[j]  # a swap (NONE when it came from the tray)
		placed[j] = to
	else:
		return
	_drop_ok = to < TalentWheelHit.TRAY   # STFX2: the sticker in hand slams onto the wheel and dissolves
	_relayout()
	placement_changed.emit()


## Is segment `c` one the entry's stickers may take (PK1 / T2: an occupied segment too, its sticker is replaced).
func _target_ok(c: int, j: int = -1) -> bool:
	if entry.is_empty() or c < 0:
		return false
	if is_w2():
		return _w2_ok(c, j)
	return TalentWheel.ring_of(c) == int(entry.get("ring", -1))


## PTT2: may sticker j (-1: any sticker still in the tray) go to cell `c` of a wheel2 wheel? Only where TalentWheel2.places allows the
## whole sheet: the free slots of its kind when the sheet fits, else a choice the rules list (an occupied cell is then replaced).
func _w2_ok(c: int, j: int) -> bool:
	var w: Dictionary = rec["wheel"]
	var legal: Array = TalentWheel2.places(w, fixed)
	if legal.is_empty():
		return false
	var js: Array[int] = []
	if j >= 0:
		js.append(j)
	else:
		for i in placed.size():
			if placed[i] == TalentWheelGeom.NONE:
				js.append(i)
	for jj in js:
		if _w2_ok_j(c, jj, w, legal):
			return true
	return false


func _w2_ok_j(c: int, jj: int, w: Dictionary, legal: Array) -> bool:
	var C: BTalentWheelConfigData = TalentWheel2.cfg()
	var other: int = placed.find(c)
	if other >= 0 and other != jj:
		return (other == 0) == (jj == 0)  # a swap of two stickers of one kind
	if (jj == 0) != C.major_slots.has(c):
		return false
	if legal.size() == 1 and String(legal[0]) == "":
		return TalentWheel2.free_cells(w, C.major_slots if jj == 0 else C.minor_slots).has(c)
	for pl in legal:
		var p: String = String(pl)
		var mins: Array[int] = [int(p[1]), int(p[2])]
		if (jj == 0 and int(p[0]) != c) or (jj > 0 and not mins.has(c)):
			continue
		var fits: bool = true
		for i in placed.size():
			if i == jj or placed[i] == TalentWheelGeom.NONE:
				continue
			if (i == 0 and int(p[0]) != placed[i]) or (i > 0 and not mins.has(placed[i])):
				fits = false
		if fits:
			return true
	return false


## Cells a held sticker may go to now (lit as targets).
func targets() -> Array[int]:
	var out: Array[int] = []
	if held == TalentWheelGeom.NONE:
		return out
	var n: int = (rec["wheel"]["seg"] as Array).size()
	var j: int = held - TalentWheelHit.TRAY if held >= TalentWheelHit.TRAY else placed.find(held)
	for c in n:
		if mode == Mode.PLACE and _target_ok(c, j):
			out.append(c)
	return out


# ------------------------------------------------------------------ drawing

func _draw() -> void:
	if content == null or not (rec.get("wheel") is Dictionary) or _k <= 0.0:
		return
	var w: Dictionary = preview_wheel()
	var lit: Array[int] = targets()
	if mode == Mode.PLACE and held == TalentWheelGeom.NONE and not entry.is_empty() and not bool(entry.get("core", false)) \
			and not (is_w2() and TalentWheel2.placement(rec["wheel"], "").is_empty()):  # a full one stays readable until a sticker is in hand
		for c in (w["seg"] as Array).size():  # nothing in hand: the ring the sheet fills is marked
			if _target_ok(c) and not placed.has(c):
				lit.append(c)
	var n: int = (w["seg"] as Array).size()
	var core_id: String = TalentWheel.at(w, TalentWheel.CORE)
	var dw: float = _px(TalentStickerKit.DASH_PX)
	var don: float = _px(TalentStickerKit.DASH_ON)
	var doff: float = _px(TalentStickerKit.DASH_OFF)
	var look_on: bool = _look_on()
	var assign: Dictionary = _look_assign(w) if look_on else {}
	_sync_look(assign, look_on)
	var laid: Array[int] = []  # cells drawn as the old sticker (no kit art for the talent, or the kit look is off)
	var filled: Array[int] = []
	for c in n:  # the guides of the empty slots (and of the one in hand), the lit targets over them
		var id: String = TalentWheel.at(w, c)
		if id == "" or c == held:
			if lit.has(c) and not _ui_on():  # the kit's highlight scribbles the lit slot instead
				draw_colored_polygon(_slot_shape(c), Color(Palette.CELL_ACID, TARGET_A))
			if not look_on:  # the kit look's ink outline is the guide
				TalentStickerKit.dashed(self, _slot_shape(c), dw, don, doff)
		else:
			filled.append(c)
			if not assign.has(TalentWheelLook.slot_of_cell(c)):
				laid.append(c)
	var core_kit: bool = assign.has(TalentWheelLook.slot_of_cell(TalentWheel.CORE))
	if core_id == "":
		if not look_on:
			TalentStickerKit.dashed(self, _core_shape(), dw, don, doff)
	elif not core_kit:
		TalentStickerKit.shadow(self, _core_shape())
	for c in laid:
		TalentStickerKit.shadow(self, _sticker_shape(c))
	for c in laid:
		_sticker(c, TalentWheel.at(w, c))
	if core_id != "" and not core_kit:
		_core(core_id)
	for c in filled:  # the BENCH tags lie beside the icons
		var id: String = TalentWheel.at(w, c)
		if bench_of.is_valid() and bool(bench_of.call(id)):
			var ri: Vector2i = TalentWheelGeom.ring_idx(c)
			_bench_on(ri.x, ri.y)
	_sync_hl(lit)
	var i: int = 0
	for s in seams():
		var pts: PackedVector2Array = TalentWheelGeom.seam(_c, _k, int(s["a"]), int(s["b"]))
		TalentStickerKit.highlighter(self, pts, SEAM_PX, Color(Palette.CELL_ACID, SEAM_A), 31 + i)
		i += 1
	if _tray_h() > 0.0:
		var st: Array = TalentWheel.stickers(entry)
		for j in st.size():
			if placed[j] == TalentWheelGeom.NONE and held != TalentWheelHit.TRAY + j:
				var tfx: StickerFx = _tray_fx.get(j, null) as StickerFx
				if tfx != null and is_instance_valid(tfx) and tfx.visible:
					continue   # STFX3: the hover peel shows this one
				var ring: int = _sring(j)
				if _ui_on() and TalentWheelUiItem.draw(self, String(st[j]), _tray_at(j), _tray_k(), _tray_tilt(j)):
					continue
				_loose(_tray_shape(j), _tray_c(j), ring, _k * TRAY_K, String(st[j]), TRAY_K)
	_card_node.visible = false
	if held != TalentWheelGeom.NONE:
		_ghost()


## The sticker in hand follows the mouse (a wedge of its ring, or the core's disc).
func _ghost() -> void:
	var id: String = ""
	var ring: int = 0
	if held >= TalentWheelHit.TRAY:
		id = String(TalentWheel.stickers(entry)[held - TalentWheelHit.TRAY])
		ring = _sring(held - TalentWheelHit.TRAY)
	elif held >= 0:
		id = TalentWheel.at(preview_wheel(), held)
		ring = TalentWheel.ring_of(held)
	if id == "":
		return
	if _ui_on() and TalentWheelUi.has(id):
		_ghost_kit(id)
		return
	var rmid: float = (_r0(ring) + _r1(ring)) * 0.5 * _k * 0.8
	var o: Vector2 = _mouse + Vector2(0.0, rmid)
	var kg: float = _k * 0.8
	var poly: PackedVector2Array = TalentStickerKit.die_shape(HqStickerKit.wedge_outer(o, _r0(ring) * kg,
		_r1(ring) * kg, 0.0, TalentWheelGeom.pitch(ring) - TalentWheelGeom.GAP_DEG), _short(ring, kg))
	_loose(poly, o, ring, kg, id, 0.8)


## A sticker off the wheel (the tray, the one in hand): shadow, body and icon at `kk` of the wheel's size, `origin` its polar centre.
func _loose(poly: PackedVector2Array, origin: Vector2, ring: int, k: float, id: String, kk: float) -> void:
	TalentStickerKit.shadow(self, poly, kk)
	var tint: Color = _fill(id)
	TalentStickerKit.body(self, poly, _short(ring, k), tint, _own(id))
	var m: float = minf(_px(_icon_px(ring)) * kk, _face_room(ring, k))
	var at: Vector2 = _area_mid(poly, origin)
	_icon(id, Rect2(at - Vector2(m, m) * 0.5, Vector2(m, m)), tint)


## The slot (die-cut) outline of segment `c`: the wheel's shape, corners rounded.
func _slot_shape(c: int) -> PackedVector2Array:
	return TalentStickerKit.die_shape(TalentWheelGeom.shape(_c, _k, c, is_w2()), _short(TalentWheelGeom.ring_idx(c).x, _k))


## The placed sticker's outline: the slot's shape as a hand laid it (a fraction of a degree and a pixel off).
func _sticker_shape(c: int) -> PackedVector2Array:
	var deg: float = (TalentStickerKit.hash01(c, 1, 17) - 0.5) * 2.0 * TalentStickerKit.JIT_DEG
	var off := Vector2(TalentStickerKit.hash01(c, 2, 17) - 0.5, TalentStickerKit.hash01(c, 3, 17) - 0.5) * 2.0 * TalentStickerKit.JIT_PX
	return TalentStickerKit.turn(_slot_shape(c), _c, deg, off)


func _core_shape() -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in CORE_STEPS:
		pts.append(_c + Vector2.from_angle(TAU * float(i) / float(CORE_STEPS)) * TalentWheelGeom.CORE_R * _k)
	return pts


## The short side of a sticker of `ring` at scale `k` (px).
func _short(ring: int, k: float) -> float:
	var r0: float = _r0(ring) * k
	var r1: float = _r1(ring) * k
	return minf(r1 - r0, (r0 + r1) * 0.5 * deg_to_rad(TalentWheelGeom.pitch(ring) - TalentWheelGeom.GAP_DEG))


func _sticker(c: int, id: String) -> void:
	var ri: Vector2i = TalentWheelGeom.ring_idx(c)
	var tint: Color = _fill(id)
	var poly: PackedVector2Array = _sticker_shape(c)
	TalentStickerKit.body(self, poly, _short(ri.x, _k), tint, _own(id))
	var m: float = minf(_px(_icon_px(ri.x)), _face_room(ri.x, _k))
	var at: Vector2 = _area_mid(poly, _c)
	_icon(id, Rect2(at - Vector2(m, m) * 0.5, Vector2(m, m)), tint)


## FWB31: the talent's perk-art die (PerkArt, the icon square) when it has one, else its tag's pictogram.
func _icon(id: String, r: Rect2, tint: Color) -> void:
	if not PerkArt.draw(self, id, r):
		TalentStickerKit.icon(self, _motif(id), r, tint, _scale())


func _icon_px(ring: int) -> float:
	return ICON_PX_W2[ring] if is_w2() else ICON_PX[ring]


## The largest icon square (local px) that keeps ICON_CLEAR frame px inside the sticker face of `ring` at scale `k` (radially).
func _face_room(ring: int, k: float) -> float:
	var depth: float = (_r1(ring) - _r0(ring)) * k
	return depth - 2.0 * (TalentStickerKit.DIE_PX + TalentStickerKit.KISS_PX + _px(ICON_CLEAR))


## Frame px per local px.
func _scale() -> float:
	var s: float = get_global_transform().get_scale().x
	return s if s > 0.0 else 1.0


func _px(v: float) -> float:
	return v / _scale()


## The polar area centroid of a ring sticker: the area centroid's direction, at the radius that halves the sticker's area.
static func _area_mid(poly: PackedVector2Array, c0: Vector2) -> Vector2:
	var lo: float = INF
	var hi: float = 0.0
	for p in poly:
		lo = minf(lo, p.distance_to(c0))
		hi = maxf(hi, p.distance_to(c0))
	var dir: Vector2 = (_area_centroid(poly) - c0).normalized()
	return c0 + dir * sqrt((lo * lo + hi * hi) * 0.5)


static func _area_centroid(poly: PackedVector2Array) -> Vector2:
	var a: float = 0.0
	var acc := Vector2.ZERO
	var n: int = poly.size()
	for i in n:
		var p: Vector2 = poly[i]
		var q: Vector2 = poly[(i + 1) % n]
		var cr: float = p.cross(q)
		a += cr
		acc += (p + q) * cr
	return acc / (3.0 * a) if absf(a) > 0.0001 else poly[0]


## The talent's pictogram key: its tag's (TalentPictograms), or the neutral one for a talent with no tag.
func _motif(id: String) -> String:
	return TalentPictograms.key_of(TalentWheel.tag_of(id, content))


## The sticker fill by the talent's tag (the config's tag_colors; black for no tag).
func _fill(id: String) -> Color:
	return TalentStickerKit.tag_fill(TalentWheel.tag_of(id, content))


## The operative's own class talent (marked by the halftone).
func _own(id: String) -> bool:
	if is_w2() and not TalentWheel2.row(id).is_empty():
		return String(TalentWheel2.row(id).get("class_id", "")) == String(rec.get("cls", ""))
	var t: BTalentData = content.talents.get(id) as BTalentData
	return t != null and t.class_id == String(rec.get("cls", ""))


## The core: the round pink sticker (the empty one is a dashed guide, drawn with the slots).
func _core(id: String) -> void:
	var r: float = TalentWheelGeom.CORE_R * _k
	var m: float = _px(CORE_ICON_PX)
	var disc: PackedVector2Array = _core_shape()
	TalentStickerKit.body(self, disc, r * 2.0, Palette.CELL_PINK, true)
	draw_arc(_c, r * BULL_AT, 0.0, TAU, 72, Palette.INK, BULL_PX, true)
	TalentStickerKit.icon(self, _motif(id), Rect2(_c - Vector2(m, m) * 0.5, Vector2(m, m)), Palette.CELL_PINK, _scale())


## The BENCH tag on segment (ring, idx) BESIDE the icon, text along the segment, inside its edge (the font shrinks to fit), as a small paper sticker.
func _bench_on(ring: int, idx: int) -> void:
	var font: Font = Palette.display()
	var words: String = "BENCH"
	var fs: int = BENCH_FS
	var slot: Dictionary = {}
	var sz: Vector2 = Vector2.ZERO
	while fs >= BENCH_FS_MIN:
		sz = TalentStickerKit.bench_size(font, words, fs) + Vector2(4.0, 4.0)
		slot = TalentWheelGeom.tag_slot(ring, _k, sz.x, sz.y, is_w2())
		if bool(slot["ok"]):
			break
		fs -= 1
	if slot.is_empty():
		return
	var mid: float = TalentWheelGeom.mid_deg(ring, idx) + float(slot["off_deg"])
	var rmid: float = (_r0(ring) + _r1(ring)) * 0.5 * _k
	TalentStickerKit.bench_tag(self, HqStickerKit.polar(_c, rmid, mid), mid, sz - Vector2(4.0, 4.0), words, font, maxi(fs, BENCH_FS_MIN))


# ------------------------------------------------------------------ FWB39: the kit look (art NF19)

## The kit look draws the wheel2 layout (the kit's ten slots are its geometry).
func _look_on() -> bool:
	return is_w2() and not TalentWheelLook.data().is_empty()


## {slot id: talent id} of the cells of `w` the kit draws: filled, not in hand, and the talent has its family fill and picto / name.
func _look_assign(w: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	var cells: Array[int] = [TalentWheel.CORE]
	for c in (w["seg"] as Array).size():
		cells.append(c)
	for c in cells:
		var id: String = TalentWheel.at(w, c)
		var sid: String = TalentWheelLook.slot_of_cell(c)
		if id != "" and c != held and TalentWheelLook.drawable(id, sid):
			out[sid] = id
	return out


func _layer_node(node_name: String, drawer: Callable) -> Control:
	var n := Control.new()
	n.name = node_name
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	n.show_behind_parent = true
	n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	n.draw.connect(drawer)
	add_child(n)
	return n


func _sync_look(assign: Dictionary, on: bool) -> void:
	_paint_node.visible = on
	_ink_node.visible = on
	if not on:
		return
	var tex: Texture2D = TalentWheelLook.paint_texture(assign)
	if tex != _paint_tex:
		_paint_tex = tex
		(_ink_node.material as ShaderMaterial).set_shader_parameter("paint", tex)
	_paint_node.queue_redraw()
	_ink_node.queue_redraw()


## Where the kit canvas lies (local px): png px -> reference units is 1 / 2.24, then `_k` px per reference unit.
func _look_rect() -> Rect2:
	var s: float = _k / (TalentWheelLook.PNG_PER_GAME * TalentWheelLook.GAME_PER_REF)
	var side: float = float(TalentWheelLook.CANVAS) * s
	return Rect2(_c - Vector2(side, side) * 0.5, Vector2(side, side))


## The middle of the kit's place `slot_id` (the core or a large one), on this control.
func middle_of(slot_id: String) -> Vector2:
	var at: Array = TalentWheelLook.slot(slot_id)["picto"]["centre"]
	return _c + Vector2(float(at[0]), float(at[1])) * game_px()


## The outline of place `c` (a cell of the wheel), on this control.
func place_shape(c: int) -> PackedVector2Array:
	return _slot_shape(c)


## How dark the ballpoint lines are, 1: as the kit has them. A wheel in small needs more, or its lines fade away.
func press_pen(k: float) -> void:
	(_ink_node.material as ShaderMaterial).set_shader_parameter("press", k)


## How many px one px of the kit's drawing takes here.
func game_px() -> float:
	return _k / TalentWheelLook.GAME_PER_REF


func _draw_paint() -> void:
	if _paint_tex != null and _k > 0.0:
		_paint_node.draw_texture_rect(_paint_tex, _look_rect(), false)


func _draw_ink() -> void:
	var ink: Texture2D = TalentWheelLook.ink_texture()
	if ink != null and _k > 0.0:
		_ink_node.draw_texture_rect(ink, _look_rect(), false)


# ------------------------------------------------------------------ FWB44: tray, drag and highlight (art NF32)

## The kit's tray / drag / highlight draw on the wheel2 layout when the kit look is on.
func _ui_on() -> bool:
	return _look_on() and TalentWheelUi.on()


## A number of ui.json's tray block (`tray_scale`, `tray_gap`).
func _ui_num(key: String) -> float:
	return float((TalentWheelUi.data().get("tray", {}) as Dictionary).get(key, 0.0))


## Local px per png px of the kit (png px are 2x game px, one reference unit is 1.12 game px).
func _png_k() -> float:
	return _k / (TalentWheelLook.PNG_PER_GAME * TalentWheelLook.GAME_PER_REF)


## Local px per png px of a tray item (the kit's tray scale on top).
func _tray_k() -> float:
	return _png_k() * _ui_num("tray_scale")


## The talent id of tray slot j.
func _tray_id(j: int) -> String:
	var st: Array = TalentWheel.stickers(entry)
	return String(st[j]) if j >= 0 and j < st.size() else ""


## Tray item j's tilt (Godot radians; the kit's degrees turn the other way).
func _tray_tilt(j: int) -> float:
	var tilts: Array = (TalentWheelUi.data().get("tray", {}) as Dictionary).get("tray_tilts_deg", [0.0])
	return -deg_to_rad(float(tilts[j % tilts.size()]))


## A node over the wheel with its own shader (the highlight scribble, the stencil card): hidden until used.
func _top_node(node_name: String, drawer: Callable, shader_path: String) -> Control:
	var n := Control.new()
	n.name = node_name
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	n.visible = false
	var mat := ShaderMaterial.new()
	mat.shader = load(shader_path) as Shader
	n.material = mat
	n.draw.connect(drawer)
	add_child(n)
	return n


## The lit (valid) slots get the scribble; none lit, no node.
func _sync_hl(lit: Array[int]) -> void:
	var on: bool = _ui_on() and not lit.is_empty()
	var cells: Array[int] = []
	if on:
		cells.assign(lit)
	IdSort.sort_ids(cells)
	_hl_node.visible = on
	if cells != _hl_cells:
		_hl_cells = cells
		_hl_node.queue_redraw()


func _draw_hl() -> void:
	if _hl_cells.is_empty() or _k <= 0.0:
		return
	var hl: Dictionary = TalentWheelHighlight.recipe()
	var mat: ShaderMaterial = _hl_node.material as ShaderMaterial
	mat.set_shader_parameter("streak", TalentWheelUi.texture(String((hl["streak_tile"] as Dictionary)["png"])))
	var rgb: Array = hl["colour_rgb"]
	mat.set_shader_parameter("acid", Vector3(float(rgb[0]), float(rgb[1]), float(rgb[2])) / 255.0)
	var k: float = _png_k()
	for c in _hl_cells:
		var sid: String = TalentWheelLook.slot_of_cell(c)
		var m: ArrayMesh = TalentWheelHighlight.mesh(sid)
		if m == null:
			continue
		var at: Vector2 = _c + TalentWheelHighlight.centroid_ref(sid) * _k
		_hl_node.draw_mesh(m, null, Transform2D(0.0, Vector2(k, k), 0.0, at))


## The sticker (MINOR) or the stencil card (MAJOR) in hand, by the talent's kind.
func _ghost_kit(id: String) -> void:
	var drag: Dictionary = TalentWheelUi.data()["drag"]
	_card_node.visible = false
	(_card_node.material as ShaderMaterial).set_shader_parameter("on", 0.0)
	if TalentWheelUi.drag_kind(id) == TalentWheelUi.DRAG_STENCIL:
		_stencil(id, drag["major"])
		return
	var mn: Dictionary = drag["minor"]
	var off: Array = mn["offset_from_slot_centroid"]
	var k: float = _png_k()
	var at: Vector2 = _mouse + Vector2(float(off[0]), float(off[1])) * k
	var tilt: float = -deg_to_rad(float(mn["rot_deg"]))
	if _ghost_fx(id, at, k * float(mn["scale"]), tilt, mn["drop_shadow"]):
		return   # the StickerFx draws it lifted
	TalentWheelUiItem.draw(self, id, at, k * float(mn["scale"]), tilt, mn["drop_shadow"])


## STFX2: the MINOR sticker in hand is a StickerFx (lifted while carried); a drop onto a slot slams and dissolves it (`_ghost_end`). One fx
## per carry. True once its snapshot shows (the view draws the sticker itself until then, and headless always).
func _ghost_fx(id: String, at: Vector2, k: float, tilt: float, shadow: Dictionary) -> bool:
	var sz: Vector2 = TalentWheelUiItem.item_size(id) * k
	if sz == Vector2.ZERO:
		return false
	var face := Rect2(at - sz * 0.5, sz)
	if _gfx == null or _gfx_id != id:
		_ghost_free()
		_gfx = StickerFx.attach(self)
		_gfx.hides_host = false
		_gfx_id = id
		var c: Vector2 = at
		_gfx.set_painter(func(ci: CanvasItem, origin: Vector2) -> void: TalentWheelUiItem.draw(ci, id, origin + c, k, tilt, shadow), face, GHOST_MARGIN_PX)
		_gfx.set_lifted(true)
	_gfx.set_rect(face.grow(GHOST_MARGIN_PX))
	return _gfx.visible


## STFX3: a tray sticker under the pointer peels a corner back (the kit's hover); nothing in hand, and only while it is placeable.
func _tray_hover(j: int, on: bool) -> void:
	if not _ui_on() or j < 0 or j >= TalentWheel.stickers(entry).size():
		return
	if not on:
		if _tray_fx.has(j) and is_instance_valid(_tray_fx[j]):
			(_tray_fx[j] as StickerFx).hover_exit()
		return
	if held != TalentWheelGeom.NONE or placed[j] != TalentWheelGeom.NONE or mode != Mode.PLACE:
		return
	var id: String = _tray_id(j)
	var sz: Vector2 = TalentWheelUiItem.item_size(id) * _tray_k()
	if sz == Vector2.ZERO:
		return
	var at: Vector2 = _tray_at(j)
	var face := Rect2(at - sz * 0.5, sz)
	var fx: StickerFx = _tray_fx.get(j, null) as StickerFx
	if fx == null or not is_instance_valid(fx):
		fx = StickerFx.attach(self)
		fx.hides_host = false
		_tray_fx[j] = fx
		fx.visibility_changed.connect(queue_redraw)
		var k: float = _tray_k()
		var tilt: float = _tray_tilt(j)
		fx.set_painter(func(ci: CanvasItem, origin: Vector2) -> void: TalentWheelUiItem.draw(ci, id, origin + at, k, tilt), face, GHOST_MARGIN_PX)
	fx.hover_enter(get_local_mouse_position())


func _tray_free() -> void:
	for j in _tray_fx:
		if is_instance_valid(_tray_fx[j]):
			(_tray_fx[j] as StickerFx).queue_free()
	_tray_fx.clear()


func _ghost_free() -> void:
	if _gfx != null and is_instance_valid(_gfx):
		_gfx.queue_free()
	_gfx = null
	_gfx_id = ""


## STFX2: the carry ended. `dropped` = it landed on a slot: slam + dissolve at its last place (the placed fill stays); else it just goes.
func _ghost_end(dropped: bool) -> void:
	var st: Dictionary = _last_stencil
	_last_stencil = {}
	if _gfx == null:
		if dropped and not st.is_empty():
			_stencil_slam(st)
		return
	var fx: StickerFx = _gfx
	_gfx = null
	_gfx_id = ""
	if dropped and fx.visible and fx.execute():
		fx.dissolved.connect(fx.queue_free)
		if fx.state.phase == StickerFxState.Phase.DONE:
			fx.queue_free()
	else:
		fx.queue_free()


## STFX3: the MAJOR stencil card dropped on a slot: it slams and dissolves at its last place (the slot's fill stays). The card is drawn
## whole (its picto stands in the hole as a dark mark); while it is carried the stencil shader shows the live preview.
func _stencil_slam(st: Dictionary) -> void:
	var csz: Vector2 = st["sz"]
	var k: float = float(st["k"])
	var c: Vector2 = st["c"]
	var rot: float = float(st["rot"])
	var card: Texture2D = st["card"]
	var ticks: Texture2D = st["ticks"]
	if card == null:
		return
	var half: Vector2 = csz * k * 0.5
	var reach: float = half.length()
	var face := Rect2(c - Vector2(reach, reach), Vector2(reach, reach) * 2.0)
	var fx: StickerFx = StickerFx.attach(self)
	fx.hides_host = false
	fx.set_painter(func(ci: CanvasItem, origin: Vector2) -> void:
		ci.draw_set_transform(origin + c, rot, Vector2.ONE)
		ci.draw_texture_rect(card, Rect2(-half, csz * k), false)
		if ticks != null:
			ci.draw_texture_rect(ticks, Rect2(-half, csz * k), false)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE), face, GHOST_MARGIN_PX)
	fx.set_lifted(true)
	fx.dissolved.connect(fx.queue_free)
	if not fx.execute() or fx.state.phase == StickerFxState.Phase.DONE:
		fx.queue_free()


## The stencil card: the shader cuts the picto's holes; the target slot's family fill shows through them at the preview alpha.
func _stencil(id: String, mj: Dictionary) -> void:
	var sc: Dictionary = TalentWheelUi.data()["drag"]["stencil_card"]
	var k: float = _png_k()
	var off: Array = mj["card_offset_from_slot_centroid"]
	var csz := Vector2(float((sc["size"] as Array)[0]), float((sc["size"] as Array)[1]))
	var look: Dictionary = TalentWheelLook.data()
	var pm: Dictionary = (look["pictos"] as Dictionary).get(TalentWheelLook.key_of(id), {})
	if pm.is_empty():
		return
	var rel: float = float(mj["hole_picto_scale_rel_lobe"])
	var ho: Array = mj["hole_offset"]
	var mat: ShaderMaterial = _card_node.material as ShaderMaterial
	mat.set_shader_parameter("card", TalentWheelUi.texture(String(sc["png"])))
	mat.set_shader_parameter("ticks", TalentWheelUi.texture(String(sc["ticks"])))
	mat.set_shader_parameter("picto", TalentWheelLook.texture(String(pm["png"])))
	mat.set_shader_parameter("card_c", _mouse + Vector2(float(off[0]), float(off[1])) * k)
	mat.set_shader_parameter("s", k)
	mat.set_shader_parameter("rot", -deg_to_rad(float(mj["card_rot_deg"])))
	mat.set_shader_parameter("card_sz", csz)
	mat.set_shader_parameter("pic_o", csz * 0.5 + Vector2(float(ho[0]), float(ho[1])) + Vector2(float(pm["x"]), float(pm["y"])) * 2.0 * rel)
	mat.set_shader_parameter("pic_sz", Vector2(float(pm["w"]), float(pm["h"])) * rel)
	_last_stencil = {"id": id, "c": _mouse + Vector2(float(off[0]), float(off[1])) * k, "k": k, "rot": -deg_to_rad(float(mj["card_rot_deg"])), "sz": csz,
		"card": TalentWheelUi.texture(String(sc["png"])), "ticks": TalentWheelUi.texture(String(sc["ticks"])), "picto": TalentWheelLook.texture(String(pm["png"]))}
	var sh: Dictionary = mj["drop_shadow"]
	mat.set_shader_parameter("sh_off", Vector2(float((sh["offset"] as Array)[0]), float((sh["offset"] as Array)[1])))
	mat.set_shader_parameter("sh_sigma", float(sh["blur_sigma"]))
	mat.set_shader_parameter("sh_alpha", float(sh["alpha"]))
	var fa: float = 0.0
	var tc: int = _cell_under(_mouse)
	if tc >= 0 and targets().has(tc):  # the preview: the family fill of the slot under the pointer
		var sid: String = TalentWheelLook.slot_of_cell(tc)
		var fm: Dictionary = ((look["fills"] as Dictionary).get(TalentWheelLook.family_of(id), {}) as Dictionary).get(sid, {})
		var ft: Texture2D = TalentWheelLook.texture(String(fm.get("png", ""))) if not fm.is_empty() else null
		if ft != null:
			fa = TalentWheelUi.PREVIEW_ALPHA
			var origin: Vector2 = _look_rect().position + (Vector2(TalentWheelLook.CANVAS, TalentWheelLook.CANVAS) * 0.5
				+ Vector2(float(fm["x"]), float(fm["y"])) * TalentWheelLook.PNG_PER_GAME) * k
			mat.set_shader_parameter("fill_tex", ft)
			mat.set_shader_parameter("fill_o", origin)
			mat.set_shader_parameter("fill_sz", ft.get_size() * k)
	mat.set_shader_parameter("fill_a", fa)
	mat.set_shader_parameter("on", 1.0)
	_card_node.visible = true
	_card_node.queue_redraw()


func _draw_card() -> void:
	_card_node.draw_rect(Rect2(Vector2.ZERO, size), Palette.NO_TINT)
