class_name PanelSheet
extends PanelPage
## A page that shows things: its leaves (Tab turns them), the lens that enlarges what is under the pointer, and the eye that says that
## one only looks. HQ and CREW are such pages; each builds its leaf from the facts.

const LEAF_AT := Vector2(70, 16)
const LEAF_HIGH := 32.0
const LEAF_PX := 18
const LEAF_GAP := 10.0
const EYE_AT := Vector2(1112, 27)
## Half the eye, its corners apart and its lids; its line, a share of the pencil's width.
const EYE_R := Vector2(15, 9)
const EYE_STEPS := 12
const EYE_W := 0.4
const CARD_GAP := 10.0
const CARD_MOST := 1.3
const BUFF_LARGE := 1.9
const OFFER_GAP := 10.0
## Longer than any flight here: a skip steps this far.
const SKIP := 10.0
const SKIP_SIZE := Vector2(70, 32)

## One of the offers was taken: what for (PanelFacts.choice's "of" and "at") and its id.
signal picked(of: StringName, at: Variant, id: String)
## A sticker of /root was moved from one wedge to another; two change places.
signal moved(from: int, to: int)

var facts: PanelFacts
var mode: StringName
var leaf := 0
var lens := PanelLens.new()
var _paint: Array[Callable] = []
var _paint_first: Array[Callable] = []
var _leaves: Array[String] = []
## Where it opens: a person's id for CREW, &"root" or &"upgrade" for HQ; null: where it always does.
var start: Variant = null
var _flying: Tween = null
var _taken := false
var _built := false


func _init() -> void:
	super()
	first.draw.connect(func() -> void: _run(_paint_first))
	rest.draw.connect(func() -> void: _run(_paint))
	add_child(lens)


func fill(p_mode: StringName, p_facts: PanelFacts) -> void:
	mode = p_mode
	facts = p_facts
	_leaves = _names()
	leaf = clampi(_opens_at(), 0, maxi(0, _leaves.size() - 1))
	build()


## Builds the open leaf anew.
func build() -> void:
	lens.drop()
	_taken = false
	for box: Control in [first, rest]:
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
	_paint.clear()
	_paint_first.clear()
	_build()
	_put_leaves()
	if facts.choice.is_empty():
		pencil(tr("Only looking"), Vector2(1136, 16))
		_eye()
	first.queue_redraw()
	rest.queue_redraw()
	UiTheme.apply(self)
	if _built:
		MotionSkip.complete_all.call_deferred(self, null)  # only the opening writes; a turned page is there
	_built = true


func turn_to(i: int) -> void:
	if i != leaf and i >= 0 and i < _leaves.size():
		leaf = i
		build()


## Asked before anything else: true when `event` belongs to what is under way (a card that flies lands now, a sticker in the hand).
func ends(event: InputEvent) -> bool:
	return MotionSkip.pressed(event) and _end_flight()


func _end_flight() -> bool:
	if _flying == null or not _flying.is_running():
		return false
	_flying.custom_step(SKIP)
	return true


func take_key(event: InputEvent) -> bool:
	if event is InputEventKey and event.is_pressed() and (event as InputEventKey).keycode == KEY_TAB:
		if _leaves.size() > 1:
			turn_to((leaf + 1) % _leaves.size())
		return true
	return false


## The leaves of this page by their words.
func _names() -> Array[String]:
	return []


## The leaf it opens at.
func _opens_at() -> int:
	return 0


func _build() -> void:
	pass


# --- pieces ------------------------------------------------------------------------------------

## Grease pencil over a group of things.
func pencil(words: String, at: Vector2, box: Control = null) -> void:
	var w := PencilWords.new(words, -1.5)
	w.step = UiTheme.TITLE
	w.position = at
	(box if box != null else rest).add_child(w)


## Whatever is at `r` comes up large while the pointer is on it. `own` makes the picture; `press` is what a click does.
func target(r: Rect2, thing: Dictionary, box: Control = null, own: Callable = Callable(), press: Callable = Callable()) -> Control:
	var t := Control.new()
	t.position = r.position
	t.size = r.size
	t.mouse_filter = MOUSE_FILTER_STOP
	if press.is_valid():
		t.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		t.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton and e.is_pressed() and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
				press.call())
	if not thing.is_empty():
		t.mouse_entered.connect(func() -> void: lens.tell(t.get_global_rect(), thing, own.call() if own.is_valid() else null))
		t.mouse_exited.connect(func() -> void:
			if lens.thing == thing:
				lens.drop())
	(box if box != null else rest).add_child(t)
	return t


## Cards `ids` in rows from `at`, as large as `room` lets them be; the same ones lie together with their number when `gather`.
func cards(ids: Array, at: Vector2, room: Vector2, gather: bool, box: Control = null) -> void:
	var piles: Array = []
	if not ids.is_empty() and ids[0] is Dictionary:
		_buffs(ids, at, room, gather, box if box != null else rest)
		return
	for id: StringName in ids:
		if gather and piles.any(func(q: Array) -> bool: return q[0] == id):
			for q: Array in piles:
				if q[0] == id:
					q[1] += 1
		else:
			piles.append([id, 1])
	if piles.is_empty():
		return
	var s := _card_scale(piles.size(), room, ZineCard.STICKER_SIZE)
	var step := ZineCard.STICKER_SIZE * s + Vector2.ONE * CARD_GAP
	var across := maxi(1, floori((room.x + CARD_GAP) / step.x))
	for i in piles.size():
		var data := RunManager.lookup().get_content(piles[i][0]) as CardData
		if data == null:
			continue
		var c := ZineCard.new(TextDb.t(data, "display_name"), data.ram_cost, FaceText.card_text(data), i).scaled(s).with_card(data)
		c.fit_whole = true
		c.hotkey = ""
		c.focus_mode = FOCUS_NONE
		@warning_ignore("integer_division")
		c.position = at + Vector2(i % across, i / across) * step
		(box if box != null else rest).add_child(c)
		if piles[i][1] > 1:
			_number(c, piles[i][1], Vector2(ZineCard.STICKER_SIZE.x * s - 6.0, 8.0))


## The same for the cards of the four-wedge fight.
func _buffs(all: Array, at: Vector2, room: Vector2, gather: bool, box: Control) -> void:
	var piles: Array = []
	for q: Dictionary in all:
		var i := piles.find_custom(func(p: Array) -> bool: return p[0]["id"] == q["id"]) if gather else -1
		if i >= 0:
			piles[i][1] += 1
		else:
			piles.append([q, 1])
	var of := BuffCard.LOOK.size
	var s := _card_scale(piles.size(), room, of)
	var step := of * s + Vector2.ONE * CARD_GAP
	var across := maxi(1, floori((room.x + CARD_GAP) / step.x))
	for i in piles.size():
		var q: Dictionary = piles[i][0]
		var c := BuffCard.new(q, s, i)
		@warning_ignore("integer_division")
		c.position = at + Vector2(i % across, i / across) * step
		box.add_child(c)
		if piles[i][1] > 1:
			_number(c, piles[i][1], of * s - Vector2(14, 18))
		target(Rect2(c.position, c.size), {"sign": {}, "name": q["name"], "says": q["says"]}, box, func() -> Control: return BuffCard.new(q, BUFF_LARGE, 0))


static func _card_scale(n: int, room: Vector2, of: Vector2) -> float:
	var s := CARD_MOST
	while s > 0.5:
		var step := of * s + Vector2.ONE * CARD_GAP
		if floori((room.x + CARD_GAP) / step.x) * floori((room.y + CARD_GAP) / step.y) >= n:
			break
		s -= 0.04
	return s


func _number(on: Control, n: int, at: Vector2) -> void:
	var m := Control.new()
	m.mouse_filter = MOUSE_FILTER_IGNORE
	m.position = at
	m.draw.connect(func() -> void:
		m.draw_circle(Vector2.ZERO, 15, Palette.VINYL_INK, true, -1.0, true)
		m.draw_circle(Vector2.ZERO, 13, Palette.STICKER_FILL_YELLOW[0], true, -1.0, true)
		PanelKit.say(m, "x%d" % n, Vector2(0, 6), 16, Palette.VINYL_INK, 0.5))
	on.add_child(m)


## The things to choose from, in a row at `at`, when a choice for `of` waits here. A taken one flies to its slot (`into`). False: none.
func offers(of: StringName, at: Vector2, into: Vector2) -> bool:
	if facts.choice.get("of", &"") != of:
		return false
	pencil(tr("Choose one"), at - Vector2(0, 58), first)
	var all: Array = facts.choice["offers"]
	var row: Array[PanelOffer] = []
	for i in all.size():
		var thing: Dictionary = (all[i] as Dictionary).duplicate()
		thing["says"] = facts.known_words(tr(String(thing["says"])))
		var o := PanelOffer.new(thing)
		o.position = at + Vector2(i * (PanelOffer.SIZE.x + OFFER_GAP), 0)
		first.add_child(o)
		row.append(o)
		o.taken.connect(_on_offer.bind(o, row, into))
	if facts.choice.get("skip", false):
		_skip(at + Vector2(all.size() * (PanelOffer.SIZE.x + OFFER_GAP) - SKIP_SIZE.x - OFFER_GAP, -SKIP_SIZE.y - 14.0))
	return true


## None of these.
func _skip(at: Vector2) -> void:
	_paint_first.append(func() -> void:
		first.draw_style_box(_leaf_box(false), Rect2(at, SKIP_SIZE))
		PanelKit.say(first, tr("SKIP"), at + Vector2(SKIP_SIZE.x * 0.5, 23), LEAF_PX, Palette.TEXT_HI, 0.5))
	target(Rect2(at, SKIP_SIZE), {}, first, Callable(), func() -> void: picked.emit(facts.choice["of"], facts.choice["at"], ""))


## An offer was pressed: it flies to its slot. /root's hangs at the pointer instead (HqPage).
func _on_offer(o: PanelOffer, row: Array[PanelOffer], into: Vector2) -> void:
	_take(o, row, into)


func _take(o: PanelOffer, row: Array[PanelOffer], into: Vector2) -> void:
	if _taken:
		return
	_taken = true
	for other in row:
		other.mouse_filter = MOUSE_FILTER_IGNORE
		other.visible = other == o
	if not Motion.animating() or not Motion.switched_on(PanelLayer.SWITCH):
		_landed(o)
		return
	_flying = create_tween()
	var s := Motion.seconds(PanelLayer.SWITCH)
	_flying.tween_property(o, "position", into - PanelOffer.SIZE * 0.5, s).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_flying.parallel().tween_property(o, "scale", Vector2.ONE * 0.3, s)
	_flying.tween_callback(_landed.bind(o))


func _landed(o: PanelOffer) -> void:
	_flying = null
	picked.emit(facts.choice["of"], facts.choice["at"], String(o.thing["sign"].get("id", o.thing["name"])))


func _leaf_box(on: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Palette.STICKER_FILL_YELLOW[0] if on else Palette.VINYL_INK
	sb.border_color = Palette.STICKER_DIE_CUT
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	return sb


func _put_leaves() -> void:
	var x := LEAF_AT.x
	for i in _leaves.size():
		var w := Palette.display().get_string_size(tr(_leaves[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, LEAF_PX).x + 26.0
		var r := Rect2(x, LEAF_AT.y, w, LEAF_HIGH)
		var on := i == leaf
		_paint.append(func() -> void:
			rest.draw_style_box(_leaf_box(on), r)
			PanelKit.say(rest, tr(_leaves[i]), r.position + Vector2(13, 23), LEAF_PX, Palette.VINYL_INK if on else Palette.TEXT_HI))
		target(r, {}, null, Callable(), turn_to.bind(i))
		x += w + LEAF_GAP


func _eye() -> void:
	var strokes: Array[PackedVector2Array] = []
	for lid: float in [-1.0, 1.0]:
		var line := PackedVector2Array()
		for i in EYE_STEPS + 1:
			var t := float(i) / EYE_STEPS
			line.append(EYE_AT + Vector2(lerpf(-EYE_R.x, EYE_R.x, t), sin(PI * t) * EYE_R.y * lid))
		strokes.append(line)
	strokes.append(PackedVector2Array([EYE_AT - Vector2(2, 0), EYE_AT, EYE_AT + Vector2(2, 0)]))
	mark(strokes, GreasePencilMark.Ink.PLAN, EYE_W)


## A pencil mark on the page.
func mark(strokes: Array[PackedVector2Array], ink: GreasePencilMark.Ink, share: float) -> void:
	var m := GreasePencilMark.new()
	m.ink = ink
	m.width_share = share
	rest.add_child(m)
	for s in strokes:
		m.add_stroke(s)


func _run(all: Array[Callable]) -> void:
	for q in all:
		q.call()
