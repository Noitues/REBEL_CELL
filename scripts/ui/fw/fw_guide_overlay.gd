class_name FwGuideOverlay
extends Control
## FWB36 (engine v25): the guided first fight's coach. One short sticker (the current line, in the kit's plate look; a press goes on to the next line
## of the moment, and NEXT hangs on it while there is one) and a grease-pen arrow from the sticker to what the line is about. A refused move during a forced step does nothing but
## pulse the arrow (a heavier red stroke until the next change; no timed motion). A SKIP button leaves the fight. View only: it shows what the
## screen hands it (Call Down) and says only that SKIP was pressed (Signal Up).

signal skip_pressed

const STICKER_LEFT := Rect2(40, 366, 520, 140)   ## FWB42: moved down 76 px, under SKIP
const STICKER_RIGHT := Rect2(1380, 250, 500, 140)
const STICKER_CARD := Rect2(40, 740, 600, 84)
const STICKER_SEND := Rect2(1370, 790, 520, 84)
const SKIP_RECT := Rect2(48, 300, 204, 51)   ## NF44P: the skip plate's body (136 x 34 kit px x 1.5), at the kit's (32, 200)
const NEXT := "NEXT"
## How far NEXT hangs out of the note's lower right corner (px).
const NEXT_OUT := Vector2(14.0, 30.0)
## Whose colour is whose, said once in the hub under the count of wedges: where each word's middle is from the hub's, how large.
const OURS := "OURS"
const THEIRS := "THEIRS"
const OURS_AT := Vector2(-52.0, 58.0)
const THEIRS_AT := Vector2(48.0, 58.0)
const SIDES_PX := 27
const SHAFT_POINTS: int = 20
const MIN_PX: float = 11.0
const SKIP_PAD: float = 8.0

var sticker: Button = null
var skip_button: Button = null
var next: RaidSticker = null
var sides: Control = null
var mouse := FwGuideMouse.new()
## The card a right press is taught at once the last line is read (its middle; INF: none), and the card the pencil goes over to its target.
var teaches := Vector2.INF
var over := Vector2.INF
## The line shown now, where the arrow points (frame px) and where the sticker sits.
var line: String = ""
var more: bool = false
var tip: Vector2 = Vector2.ZERO
var from_rect: Rect2 = STICKER_LEFT
var pulsing: bool = false
## The sticker's lines' text block (for the clip test): its size in kit px and the room it had.
var text_node: FwNf44Text = null
var text_room: float = 0.0
var _seq: Array[Dictionary] = []
var _idx: int = 0
var _key: String = ""
var _art: Control = null
var _skip_art: Control = null
var _shaft: Line2D = null
var _head: TextureRect = null
var _lift: Array[Control] = []
var _skip_lift: Array[Control] = []
var skip_fx: StickerFx = null   ## STFX4: the SKIP GUIDE sticker's peel
var _tip_for: Callable = Callable()
var _over_for: Callable = Callable()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	sticker = _clear_button("Sticker")
	sticker.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sticker.pressed.connect(_on_sticker)
	sticker.mouse_entered.connect(func() -> void: _hover(_lift, true))
	sticker.mouse_exited.connect(func() -> void: _hover(_lift, false))
	add_child(sticker)
	skip_button = _clear_button("Skip")
	skip_button.text = TextDb.mark("SKIP GUIDE")
	skip_button.position = SKIP_RECT.position
	skip_button.size = SKIP_RECT.size
	skip_button.pressed.connect(func() -> void: skip_pressed.emit())
	add_child(skip_button)
	_build_skip()
	_shaft = Line2D.new()
	_shaft.name = "Shaft"
	_shaft.texture_mode = Line2D.LINE_TEXTURE_TILE
	_shaft.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_shaft.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_shaft.joint_mode = Line2D.LINE_JOINT_ROUND
	_shaft.begin_cap_mode = Line2D.LINE_CAP_ROUND
	_shaft.end_cap_mode = Line2D.LINE_CAP_NONE
	add_child(_shaft)
	_head = FwNf44.image("fight_guide", "arrow_head", Vector2.ZERO)
	_head.name = "Head"
	add_child(_head)
	next = RaidSticker.new(NEXT, UiTheme.DISPLAY)
	next.name = "Next"
	next.pressed.connect(_on_sticker)
	add_child(next)
	add_child(mouse)
	hide_all()


## A button that only keeps the hit area, the label and the signals: the kit's art is drawn by its child (no outline, no box).
func _clear_button(n: String) -> Button:
	var b := Button.new()
	b.name = n
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.clip_text = true
	var clear := Color(FwKit.WHITE, 0.0)
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, clear)
	var empty := StyleBoxEmpty.new()
	for st: String in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		b.add_theme_stylebox_override(st, empty)
	return b


func _hover(pair: Array[Control], on: bool) -> void:
	if pair.size() == 2:
		FwNf44.set_lifted(pair[0], pair[1], on)


## The SKIP GUIDE sticker: the kit's skip plate (a blank sticker, its paper rim and shadow in the png) and the word in Anton.
func _build_skip() -> void:
	var d: Dictionary = FwNf44.data("fight_guide")["skip"]
	var body: Rect2 = FwNf44.rect(d["body_rect_in_png"])
	_skip_art = Control.new()
	_skip_art.name = "Art"
	_skip_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_skip_art.scale = Vector2(FwNf44.K, FwNf44.K)
	skip_button.add_child(_skip_art)
	var at: Vector2 = -body.position
	var shadow: TextureRect = FwNf44.shadow_of("fight_guide", "skip_plate", at, 0.0)
	_skip_art.add_child(shadow)
	var bn: Control = FwNf44.body_node(Vector2.ZERO)
	_skip_art.add_child(bn)
	bn.add_child(FwNf44.image("fight_guide", "skip_plate", at))
	var t: Dictionary = d["text"]
	var tx := FwNf44Text.new()
	tx.name = "Word"
	tx.setup(skip_button.text, "Anton-Regular", float(t["px"]), float(t["px"]), FwNf44.colour(t["colour"]), body.size.x, 0.0, float(t["tracking_px"]), 0.0, HORIZONTAL_ALIGNMENT_CENTER)
	var cen: Array = t["centre_in_body"]
	tx.position = Vector2(0.0, float(cen[1]) - tx.height() * 0.5)
	bn.add_child(tx)
	_skip_lift = [bn, shadow]
	# STFX4: the SKIP GUIDE sticker is a die-cut sticker: hover peels a corner (no lift of its own)
	skip_fx = FwNf44.wear_sticker(skip_button, Rect2(shadow.position * FwNf44.K, shadow.size * FwNf44.K))


## Hides the sticker, the arrow and SKIP (the fight is over, or it is not guided).
func hide_all() -> void:
	line = ""
	_seq.clear()
	_key = ""
	if sticker != null:
		sticker.visible = false
		skip_button.visible = false
		_shaft.visible = false
		_head.visible = false
		next.hide()
		mouse.teach(Vector2.INF)
		tell_sides(Vector2.INF)


## Call Down: shows the moment. `seq` = FwGuideModel.lines; `key` = FwGuideModel.key (a new key starts at the first line); `tip_for` = Callable(at) -> frame point,
## `over_for` the same for the card the pencil goes over (INF: none).
func show_moment(seq: Array[Dictionary], key: String, tip_for: Callable, over_for: Callable) -> void:
	if seq.is_empty():
		hide_all()
		return
	if key != _key:
		_key = key
		_idx = 0
		pulsing = false
	_seq = seq
	_idx = mini(_idx, seq.size() - 1)
	_tip_for = tip_for
	_over_for = over_for
	_apply()


## A card is held in free play: the wheel says where it may go, the guide says nothing until it is down again.
func hush() -> void:
	sticker.hide()
	next.hide()
	mouse.teach(Vector2.INF)
	_shaft.hide()
	_head.hide()


func _apply() -> void:
	var row: Dictionary = _seq[_idx]
	var at: String = String(row["at"])
	line = TextDb.ui(String(row["line"]), String(row["line"]))
	more = _idx < _seq.size() - 1
	tip = _tip_for.call(at)
	over = _over_for.call(at)
	mouse.teach(Vector2.INF if more else teaches)
	from_rect = rect_for(at)
	sticker.text = line
	next.visible = more
	next.reset_size()
	next.position = from_rect.end + NEXT_OUT - next.size
	sticker.position = from_rect.position
	sticker.size = from_rect.size
	sticker.visible = true
	skip_button.visible = true
	_build_sticker()
	_refresh_arrow()


## The note tape (shadow, tape, the line in marker) in kit px, scaled up into the sticker's rect.
func _build_sticker() -> void:
	if _art != null:
		sticker.remove_child(_art)
		_art.free()
	var d: Dictionary = FwNf44.data("fight_guide")
	var nt: Dictionary = d["note_tape"]
	var sh: Dictionary = nt["shadow"]
	var rk: Vector2 = from_rect.size / FwNf44.K
	_art = Control.new()
	_art.name = "Art"
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.scale = Vector2(FwNf44.K, FwNf44.K)
	_art.size = rk
	_art.pivot_offset = rk * 0.5
	_art.position = rk * (FwNf44.K - 1.0) * 0.5   # a scale about the centre keeps the centre: put it where the scaled rect's centre is
	_art.rotation_degrees = -float(nt["tilt_deg_ccw"])
	sticker.add_child(_art)
	var pad: float = float(sh["pad"])
	var off: Array = sh["offset"]
	var shadow: NinePatchRect = FwNf44.nine("fight_guide", "note_shadow", sh["nine_slice_margin"], rk + Vector2(pad, pad) * 2.0, Vector2(-pad + float(off[0]), -pad + float(off[1])))
	shadow.set_meta("rest", shadow.position)
	shadow.set_meta("alpha", 1.0)
	shadow.set_meta("alpha_lift", 1.0)
	_art.add_child(shadow)
	var bn: Control = FwNf44.body_node(Vector2.ZERO)
	_art.add_child(bn)
	bn.add_child(FwNf44.nine("fight_guide", "note_tape", nt["nine_slice_margin"], rk, Vector2.ZERO))
	var t: Dictionary = nt["text"]
	var inset: Array = t["inset"]
	var room: float = rk.y - float(inset[1]) * 2.0
	var tx := FwNf44Text.new()
	tx.name = "Line"
	tx.setup(line, "PermanentMarker-Regular", float(t["px"]), MIN_PX, FwNf44.colour(t["colour"]), rk.x - float(inset[0]) * 2.0, room)
	tx.position = Vector2(float(inset[0]), float(inset[1]))
	bn.add_child(tx)
	text_node = tx
	text_room = room
	_lift = [bn, shadow]
	_hover(_lift, false)


## OURS and THEIRS under the count in the hub, whose middle is `hub`, in the colours the wheel has for both; Vector2.INF: not there.
func tell_sides(hub: Vector2) -> void:
	if sides != null:
		sides.queue_free()
		sides = null
	if not hub.is_finite():
		return
	sides = Control.new()
	sides.name = "Sides"
	sides.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sides)
	var wv: Dictionary = FwWheelSvg.glyphs()["WV"]
	for q: Array in [[OURS, OURS_AT, "you"], [THEIRS, THEIRS_AT, "corp"]]:
		var l := Label.new()
		l.name = String(q[0]).capitalize()
		l.text = q[0]
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.add_theme_font_override(&"font", Palette.pencil())
		l.add_theme_font_size_override(&"font_size", SIDES_PX)
		l.add_theme_color_override(&"font_color", Color(String(wv[q[2]])))
		sides.add_child(l)
		l.reset_size()
		l.position = hub + (q[1] as Vector2) - l.size * 0.5


func _input(event: InputEvent) -> void:
	var b := event as InputEventMouseButton
	if b != null and b.pressed and b.button_index == MOUSE_BUTTON_RIGHT and mouse.is_at(get_global_transform_with_canvas().affine_inverse() * b.position):
		mouse.done()  # what the press opens is not this one's


## The sticker's room for target `at`: near the hand for a card, over the SEND IT button for the send, right of the wheel for the forecast, the
## needle and what is ours, left of it for what is theirs: so its line is short and crosses as little of the wheel as it can.
static func rect_for(at: String) -> Rect2:
	if at == "card":
		return STICKER_CARD
	if at == "send":
		return STICKER_SEND
	if at in ["forecast", "needle", "taken", "defend"]:
		return STICKER_RIGHT
	return STICKER_LEFT


## A press on the sticker goes on to the next line of the moment (the last one stays).
func _on_sticker() -> void:
	if _idx < _seq.size() - 1:
		_idx += 1
		pulsing = false
		_apply()


## A refused move: the arrow pulses (the hot pen, heavier and red) until the moment changes.
func pulse() -> void:
	pulsing = true
	_refresh_arrow()


## The arrow's start: the sticker's edge point facing the tip.
func start_point() -> Vector2:
	var c: Vector2 = from_rect.get_center()
	var d: Vector2 = (_card_edge() if over.is_finite() else tip) - c
	if d == Vector2.ZERO:
		return c
	var half: Vector2 = from_rect.size * 0.5
	var k: float = minf(half.x / maxf(absf(d.x), 0.001), half.y / maxf(absf(d.y), 0.001))
	return c + d * k


## Where the pencil touches the card on its way.
func _card_edge() -> Vector2:
	return over - Vector2(0.0, FwHandCard.CARD_PX * 0.5)


## The shaft's points: from the sticker to just short of the tip, and over the card if there is one.
func shaft() -> PackedVector2Array:
	if not over.is_finite():
		return _bowed(start_point(), tip)
	var pts := _bowed(start_point(), _card_edge(), 0.0)
	pts.append_array(_bowed(_card_edge(), tip))
	return pts


## A bowed stroke from `a` to `short` (kit px; under 0: the kit's own) before `to`, with a seeded wobble (the wax is not a ruler).
func _bowed(a: Vector2, to: Vector2, short: float = -1.0) -> PackedVector2Array:
	var g: Dictionary = FwNf44.data("fight_guide")["arrow"]
	var stop_short: float = (float(g["stop_short_px"]) if short < 0.0 else short) * FwNf44.K
	var bow_k: float = float(g["bow"])
	var d: Vector2 = to - a
	var len: float = d.length()
	var pts := PackedVector2Array()
	if len < stop_short * 2.0:
		return pts
	var b: Vector2 = a + d * ((len - stop_short) / len)
	var n: Vector2 = Vector2(-d.y, d.x).normalized()
	for k in SHAFT_POINTS + 1:
		var t: float = float(k) / SHAFT_POINTS
		var bow: float = sin(t * PI) * len * bow_k
		var wob: float = sin(t * 17.0 + len) * WOBBLE_PX
		pts.append(a.lerp(b, t) + n * (bow + wob))
	return pts


const WOBBLE_PX: float = 2.5


## The grease-pen arrow: the shaft texture tiled along the polyline, the head turned to its last segment (the hot pair while a refusal pulses).
func _refresh_arrow() -> void:
	var pts: PackedVector2Array = shaft()
	_shaft.visible = pts.size() >= 2 and line != ""
	_head.visible = _shaft.visible
	if not _shaft.visible:
		return
	var g: Dictionary = FwNf44.data("fight_guide")["arrow"]
	var sd: Dictionary = g["shaft_hot"] if pulsing else g["shaft"]
	var hd: Dictionary = g["head_hot"] if pulsing else g["head"]
	_shaft.texture = FwNf44.tex("fight_guide", String(sd["file"]))
	_shaft.width = float(sd["size"][1]) * FwNf44.K
	_shaft.points = pts
	var ht: Texture2D = FwNf44.tex("fight_guide", String(hd["file"]))
	_head.texture = ht
	var tip_kit: Vector2 = Vector2(float(hd["tip"][0]), float(hd["tip"][1]))
	_head.size = Vector2(float(hd["size"][0]), float(hd["size"][1])) * FwNf44.K
	_head.pivot_offset = tip_kit * FwNf44.K
	var end: Vector2 = pts[pts.size() - 1]
	_head.position = end - tip_kit * FwNf44.K
	_head.rotation = (end - pts[pts.size() - 2]).angle()


## Every line of tools/proto_web/export_fourwedge/data/guide.json as a code literal, so the text export puts it in strings.csv (the key is the English);
## the sticker shows it through TextDb.ui. test_fwb36_guide checks this list equals the guide data's lines (a line changed in the export fails there).
static func words() -> PackedStringArray:
	return PackedStringArray([
		TextDb.mark("Play AMP on your ATTACK wedge."),
		TextDb.mark("This is what will happen."),
		TextDb.mark("SEND IT."),
		TextDb.mark("The wheel turned. Under a needle, a wedge acts twice."),
		TextDb.mark("Play AMP on it."),
		TextDb.mark("At 0 it is yours."),
		TextDb.mark("This is what the corp will do."),
		TextDb.mark("Your DEFEND wedges block."),
		TextDb.mark("Take every wedge."),
	])
