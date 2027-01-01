class_name RaidBoardPick
extends Control
## After a raid that went well: upgrades on a sheet of stickers, one of them is yours, and under it what you carry, once there is something. With no room for a
## new one it asks which to peel off: the one pointed at is struck through in red.

## `id` is taken; `drop` ("" = nothing) goes for it.
signal picked(id: String, drop: String)
## What a carried sticker is, while it is pointed at (null = nothing).
signal told(on: Control, title: String, words: String)
## The sheet has dropped after the pick: it goes on (only when it `leaves` by itself).
signal over

const LOOK: RaidEndLookData = preload("res://content/config/raid_end_look.tres")

const SHEET := "UPGRADES // PICK 1 OF %d"
const FOOT := "UNPICKED STICKERS FALL OFF"
const FULL := "NO ROOM. PEEL ONE OFF."
const CARRY := "YOU CARRY"
const GAP := 22
const UNDER := 30.0
const STRIP := Vector2(420, 82)
const TILT := [-1.6, 1.1, -0.7]
const RISE := 360.0
const RISE_SECONDS := 0.35
## How the sheet comes up, and how the sticker that is picked flies to its place.
const RISE_TRANS := Tween.TRANS_CUBIC
const RISE_EASE := Tween.EASE_OUT
const FLY_TRANS := Tween.TRANS_QUAD
const FLY_EASE := Tween.EASE_IN
const SHRINK_TRANS := Tween.TRANS_BACK
## Longer than its motion: a skip steps this far.
const SKIP := 10.0
## How far what falls off falls (px) and turns (degrees).
const FALL := 330.0
const FALL_TURN := 24.0

var sheet: LootSheet
var offers: Dictionary = {}  # id -> RaidUpgradeSticker
var carried: Dictionary = {}  # id -> RaidUpgradeSticker
var _look: RaidBoardLookData
var _book: RaidBoardBook
## After a pick the sheet drops by itself and says it is `over`; else it stays until it is cleared.
var leaves := false
var _order: Array = []  # what was carried before the pick, as it lay on the strip
var _ranks: Dictionary = {}  # id -> its rank then
var _rests := INF  # seconds until the sheet drops
var _chosen := ""
var _tween: Tween
var _full: Dictionary = {}
var _strip := Control.new()
var _back := ColorRect.new()


func _init(look: RaidBoardLookData) -> void:
	_look = look
	name = "Pick"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.set_anchors_preset(Control.PRESET_FULL_RECT)
	_back.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_back)
	_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_strip.draw.connect(_draw_strip)
	add_child(_strip)
	hide()


func clear() -> void:
	hide()
	if sheet != null:
		sheet.queue_free()
	sheet = null
	offers.clear()
	carried.clear()
	_full.clear()
	for c in _strip.get_children():
		c.queue_free()
	_rests = INF
	_chosen = ""


## Lays out frame `f`'s offer; in the frame after the pick (`took`) its slot is empty and the sticker is on your strip.
func open(book: RaidBoardBook, f: Dictionary, jump: bool) -> void:
	clear()
	show()
	_book = book
	_back.modulate.a = 1.0
	_back.color = Color(_look.sky, LOOK.gain_shade)
	var took: Dictionary = f.get("took", {})
	var list: Array = f["offer"]
	var moves := not jump and not Settings.reduce_motion
	sheet = LootSheet.new(String(SHEET) % list.size(), "", String(FOOT))
	sheet.row.add_theme_constant_override("separation", GAP)
	add_child(sheet)
	for i in list.size():
		var q: Dictionary = list[i]
		var b := RaidUpgradeSticker.new(_look, book, q["id"], int(q["rank"]), true)
		b.had = int(q["rank"]) - 1
		if String(q.get("words", "")) != "":
			b.say(q["words"])
		b.rotation_degrees = TILT[i % TILT.size()]
		b.pivot_offset = RaidUpgradeSticker.BIG * 0.5
		b.toggle_mode = true
		_full[q["id"]] = q["full"]
		offers[q["id"]] = b
		b.pressed.connect(_choose.bind(String(q["id"])))
		sheet.row.add_child(b)
		if not took.is_empty():
			b.disabled = true
			b.modulate.a = 1.0 if moves else 0.0  # the one that is taken has left, the others fall off
	for q: Dictionary in _in_order(f["carried"], took):
		var b := RaidUpgradeSticker.new(_look, book, q["id"], int(q["rank"]))
		b.had = int(q["rank"])
		b.pressed.connect(_peel.bind(String(q["id"])))
		b.mouse_entered.connect(_weigh.bind(b, true))
		b.focus_entered.connect(_weigh.bind(b, true))
		b.mouse_exited.connect(_weigh.bind(b, false))
		b.focus_exited.connect(_weigh.bind(b, false))
		carried[q["id"]] = b
		_strip.add_child(b)
	_strip.visible = not carried.is_empty()  # the first time there is nothing to tell of it
	_place()
	if not took.is_empty():
		if moves:
			_land(String(took["id"]), String(took.get("drop", "")))
		elif leaves:
			_rests = LOOK.gain_rest
	elif moves:
		sheet.position.y += RISE
		sheet.modulate.a = 0.0
		var tw := create_tween().set_parallel()
		_tween = tw
		tw.tween_property(sheet, "position:y", sheet.position.y - RISE, RISE_SECONDS).set_trans(RISE_TRANS).set_ease(RISE_EASE)
		tw.tween_property(sheet, "modulate:a", 1.0, RISE_SECONDS * 0.6)


func _enter_tree() -> void:
	MotionSkip.register_passive(self)


func _place() -> void:
	sheet.reset_size()
	var high := sheet.size.y + UNDER + STRIP.y
	sheet.position = Vector2((size.x - sheet.size.x) * 0.5, (size.y - high) * 0.5)
	_strip.size = STRIP
	_strip.position = Vector2((size.x - STRIP.x) * 0.5, sheet.position.y + sheet.size.y + UNDER)
	var i := 0
	for b: RaidUpgradeSticker in carried.values():
		b.position = _seat(i)
		i += 1
	_strip.queue_redraw()


## Where the carried sticker number `i` sits on the strip.
func _seat(i: int) -> Vector2:
	var wide := RaidUpgradeSticker.SMALL.x + 12.0
	return Vector2(STRIP.x - 16.0 - wide * (_book.most - i) + 12.0, (STRIP.y - RaidUpgradeSticker.SMALL.y) * 0.5)


func _draw_strip() -> void:
	if _book == null:
		return
	var sb := StyleBoxFlat.new()
	sb.bg_color = Palette.LABEL_TAPE
	sb.set_corner_radius_all(6)
	sb.shadow_color = Palette.SHADOW
	sb.shadow_size = 6
	_strip.draw_style_box(sb, Rect2(Vector2.ZERO, STRIP))
	var px := UiTheme.font_px(UiTheme.LABEL)
	_strip.draw_string(Palette.mono(), Vector2(18, STRIP.y * 0.5 + px * 0.35), String(CARRY), HORIZONTAL_ALIGNMENT_LEFT, -1, px, Palette.TEXT_HI)
	for i in _book.most:
		var r := Rect2(_seat(i), RaidUpgradeSticker.SMALL)
		_strip.draw_rect(r, Color(Palette.TEXT_LO, 0.55), false, 1.5)


func _choose(id: String) -> void:
	if not _full.get(id, false):
		picked.emit(id, "")
		return
	_chosen = "" if _chosen == id else id
	for other: String in offers:
		var b: RaidUpgradeSticker = offers[other]
		b.set_pressed_no_signal(other == _chosen)
		b.modulate.a = 1.0 if _chosen in ["", other] else 0.45
		b.queue_redraw()
	sheet.foot_text = String(FOOT if _chosen == "" else FULL)
	sheet.queue_redraw()


func _peel(id: String) -> void:
	if _chosen != "":
		picked.emit(_chosen, id)


func _weigh(b: RaidUpgradeSticker, on: bool) -> void:
	b.struck = on and _chosen != ""
	told.emit(b if on else null, b.accessibility_name, _book.upgrade_words(b.id, b.rank))


## What is carried, as it lies on the strip: the new one in the gap the old one left.
func _in_order(list: Array, took: Dictionary) -> Array:
	var before := _order
	_order = list.map(func(q: Dictionary) -> String: return q["id"])
	for q: Dictionary in list:
		_ranks[q["id"]] = int(q["rank"])
	var gap := before.find(took.get("drop", "")) if String(took.get("drop", "")) != "" else -1
	var new := _order.find(took.get("id", ""))
	if gap < 0 or new < 0:
		return list
	var out := list.duplicate()
	out.insert(mini(gap, out.size() - 1), out.pop_at(new))
	return out


## The sticker flies from its slot on the sheet to its place on the strip, after what it takes the place of has dropped out; then what
## was not picked falls off.
func _land(id: String, drop: String) -> void:
	var b: RaidUpgradeSticker = carried.get(id)
	var from: RaidUpgradeSticker = offers.get(id)
	if b == null or from == null:
		return
	b.modulate.a = 0.0
	from.modulate.a = 0.0
	var old: RaidUpgradeSticker = null
	if drop != "" or b.rank > 1:  # what lies there until then: the one given up, or the rank below
		old = RaidUpgradeSticker.new(_look, _book, drop if drop != "" else id, int(_ranks.get(drop, 1)) if drop != "" else b.rank - 1)
		old.had = old.rank
		old.disabled = true
		old.position = b.position
		old.pivot_offset = RaidUpgradeSticker.SMALL * 0.5
		_strip.add_child(old)
		_strip.move_child(old, 0)
	b.had = b.rank - 1
	await get_tree().process_frame
	if not is_instance_valid(b) or not is_instance_valid(from):
		return
	sheet.peel(Rect2(from.position + sheet.row.position, from.size), _look.upgrade_color(StringName(id)))
	var home := b.position
	b.pivot_offset = b.size * 0.5
	b.position = from.global_position + from.size * 0.5 - _strip.global_position - b.size * 0.5
	b.scale = Vector2.ONE * 2.6
	b.modulate.a = 1.0
	var tw := create_tween()
	_tween = tw
	if drop != "":
		_drop_off(tw, old, LOOK.gain_give)
	tw.tween_property(b, "position", home, RISE_SECONDS).set_trans(FLY_TRANS).set_ease(FLY_EASE)
	tw.parallel().tween_property(b, "scale", Vector2.ONE, RISE_SECONDS).set_trans(SHRINK_TRANS).set_ease(FLY_EASE)
	if old != null:
		tw.tween_callback(old.queue_free)
	tw.tween_interval(0.0)
	var others := offers.values().filter(func(o: RaidUpgradeSticker) -> bool: return o != from)
	for i in others.size():
		_drop_off(tw, others[i], LOOK.gain_fall, i > 0, -1.0 if i % 2 == 0 else 1.0)
	tw.tween_callback(func() -> void: _rests = LOOK.gain_rest if leaves else INF)


## Sticker `b` lets go and drops out of the picture; `with` the one before it in `tw`.
func _drop_off(tw: Tween, b: Control, seconds: float, with: bool = false, side: float = 1.0) -> void:
	(tw.parallel() if with else tw).tween_property(b, "position:y", b.position.y + FALL, seconds).set_trans(FLY_TRANS).set_ease(FLY_EASE)
	tw.parallel().tween_property(b, "rotation_degrees", b.rotation_degrees + FALL_TURN * side, seconds).set_trans(FLY_TRANS).set_ease(FLY_EASE)
	tw.parallel().tween_property(b, "modulate:a", 0.0, seconds).set_trans(FLY_TRANS).set_ease(FLY_EASE)


func _process(delta: float) -> void:
	if _rests == INF:
		return
	_rests -= delta
	if _rests > 0.0:
		return
	_rests = INF
	var tw := create_tween().set_parallel()
	_tween = tw
	for c: Control in [sheet, _strip]:
		tw.tween_property(c, "position:y", c.position.y + size.y, LOOK.gain_drop).set_trans(FLY_TRANS).set_ease(FLY_EASE)
	tw.tween_property(_back, "modulate:a", 0.0, LOOK.gain_drop)
	tw.chain().tween_callback(over.emit)


## MotionSkip: true while the sheet comes up or a sticker flies.
func motion_running() -> bool:
	return _tween != null and _tween.is_valid() and _tween.is_running()


## MotionSkip: it is there at once.
func complete_motion() -> void:
	if motion_running():
		_tween.custom_step(SKIP)
	_tween = null
