class_name PanelSheet
extends PanelPage
## A spread of the cell's notebook (docs/storyboards/transitions/PN_notebook.md): `first` is its left page, `rest` its right one. Its leaves are
## index stickers at the book's top edge (Tab turns them), the lens enlarges what is under the pointer, and the eye says that one only
## looks. HQ and CREW are such spreads; each builds its leaf from the facts. The look is NotebookLook's.

## The index stickers stick out from under the book.
const LEAF_AT := Vector2(100, 32)
const LEAF_UP := 4.0
const LEAF_HIGH := 40.0
const LEAF_SEEN := 27.0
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
## Where titles, the first of the offers and the word for none of them stand on the right page.
const TITLE_AT := Vector2(694, 114)
const OFFERS_AT := Vector2(690, 118)
const OFFER_STEP := 189.0
## How large a taken offer still is when it lands in its slot.
const OFFER_LANDS := 0.3
const SKIP_AT := Vector2(1108, 82)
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
var _paint_edge: Array[Callable] = []
var _paint_first: Array[Callable] = []
var _leaves: Array[String] = []
## Where it opens: a person's id for CREW, &"root" or &"upgrade" for HQ; null: where it always does.
var start: Variant = null
var _flying: Tween = null
var _taken := false
var _built := false


## Under the book: the index stickers and the eye.
var edge := Control.new()
var shut := NotebookCover.new()
## The page that is being turned over: [left or null, right].
var _turning: Array = []


func _init() -> void:
	super()
	texture_repeat = TEXTURE_REPEAT_ENABLED  # marble and spray are tiled
	edge.mouse_filter = MOUSE_FILTER_IGNORE
	edge.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	edge.draw.connect(func() -> void: _run(_paint_edge))
	add_child(edge)
	move_child(edge, 0)
	_draw_pages()
	add_child(shut)
	add_child(lens)


func _draw_pages() -> void:
	var left := first
	var right := rest
	left.draw.connect(func() -> void:
		if left == first:
			NotebookKit.ground(left, true, _cover_inside())
			_run(_paint_first))
	right.draw.connect(func() -> void:
		if right == rest:
			NotebookKit.ground(right, false)
			_run(_paint))


## Whether the left page of the open leaf is the inside of the cover.
func _cover_inside() -> bool:
	return false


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
	for box: Control in [first, rest, edge]:
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
	_paint.clear()
	_paint_edge.clear()
	_paint_first.clear()
	_build()
	_put_leaves()
	if facts.choice.is_empty():
		pencil("Only looking", Vector2(1136, 16), edge)
		_eye()
	first.queue_redraw()
	rest.queue_redraw()
	edge.queue_redraw()
	UiTheme.apply(self)
	if _built:
		MotionSkip.complete_all.call_deferred(self, null)  # only the opening writes; a turned page is there
	_built = true


func turn_to(i: int) -> void:
	if i == leaf or i < 0 or i >= _leaves.size():
		return
	_end_flight()
	var onward := i > leaf
	leaf = i
	if not _built or not Motion.animating() or not Motion.switched_on(PanelLayer.SWITCH):
		build()
		return
	_turning = [first, rest]
	for c: Control in _turning:
		c.mouse_filter = MOUSE_FILTER_IGNORE
	first = _new_page()
	rest = _new_page()
	_draw_pages()
	build()
	_turn_leaf(0.0, onward)
	_fly(_turn_leaf.bind(onward), NotebookKit.look.leaf_share, _leaf_lies)


func _new_page() -> Control:
	var c := Control.new()
	c.mouse_filter = MOUSE_FILTER_IGNORE
	c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(c)
	move_child(c, shut.get_index())
	return c


func _turn_leaf(t: float, onward: bool) -> void:
	if _cover_inside():  # a leaf on the cover: only the right page goes, or comes, over the other one
		_turning[0].hide()
		var top: Control = _turning[1] if onward else rest
		var below: Control = rest if onward else _turning[1]
		_put_page(first, 1.0)
		_put_page(below, 1.0)
		_put_page(top, 1.0 - t if onward else t)
		top.z_index = 1 if t < 1.0 else 0
		return
	_over_each_other(_turning[0], _turning[1], first, rest, t, onward)


func _leaf_lies() -> void:
	_flying = null
	for c: Control in _turning:
		c.queue_free()
	_turning = []
	_open_flat()


# --- the book moves --------------------------------------------------------------------------------

func arrive(t: float, _look: PanelLook) -> void:
	var look := NotebookKit.look
	shut.hide()
	edge.visible = t >= look.open_by
	if t < look.knock_by:
		first.hide()
		rest.hide()
		shut.fly(pow(clampf(t / look.lands_at, 0.0, 1.0), 1.6))
		if t >= look.lands_at:
			shut.position.y += look.knock
		return
	var u := clampf((t - look.knock_by) / (look.open_by - look.knock_by), 0.0, 1.0)
	_put_page(rest, 1.0)
	_put_page(first, u * 2.0 - 1.0)
	shut.stand(1.0 - u * 2.0)


func go(t: float, _look: PanelLook) -> void:
	var look := NotebookKit.look
	edge.hide()
	lens.drop()
	if t < look.shut_by:
		var u := t / look.shut_by
		_put_page(rest, 1.0)
		_put_page(first, 1.0 - u * 2.0)
		shut.stand(u * 2.0 - 1.0)
		return
	first.hide()
	rest.hide()
	shut.fly(1.0 - pow((t - look.shut_by) / (1.0 - look.shut_by), 1.4))
	shut.modulate.a = 1.0 - clampf((t - look.fades_from) / (1.0 - look.fades_from), 0.0, 1.0)


## From spread `old` to spread `new` in the open book; `onward`: the right page goes over to the left, else back.
static func turn_over(old: PanelSheet, new: PanelSheet, t: float, onward: bool) -> void:
	old.edge.hide()
	old.lens.drop()
	old.shut.hide()
	new.shut.hide()
	new.edge.show()
	old.z_index = 1 if t < 0.5 else 0
	new.z_index = 1 - old.z_index if t < 1.0 else 0
	_over_each_other(old.first, old.rest, new.first, new.rest, t, onward)


static func _over_each_other(old_left: Control, old_right: Control, new_left: Control, new_right: Control, t: float, onward: bool) -> void:
	var up := 1.0 - t * 2.0  # the old page, until it stands on edge
	var down := t * 2.0 - 1.0  # then it is the new one
	_put_page(old_left, 1.0 if onward else up)
	_put_page(old_right, up if onward else 1.0)
	_put_page(new_left, down if onward else 1.0)
	_put_page(new_right, 1.0 if onward else down)
	if old_left.get_parent() == new_left.get_parent():
		old_left.z_index = 1 if not onward and t < 0.5 else 0
		old_right.z_index = 1 if onward and t < 0.5 else 0
		new_left.z_index = 1 if onward and t < 1.0 else 0
		new_right.z_index = 1 if not onward and t < 1.0 else 0


## A page about the gutter: 1 lies, 0 stands on edge, below it is gone.
static func _put_page(c: Control, share: float) -> void:
	c.visible = share > 0.0
	c.pivot_offset = Vector2(NotebookKit.look.spine(), NotebookKit.look.book.get_center().y)
	NotebookKit.look.put_on_edge(c, minf(share, 1.0))


func _open_flat() -> void:
	for c: Control in [first, rest]:
		_put_page(c, 1.0)
		c.z_index = 0


func holds(at: Vector2) -> bool:
	if NotebookKit.look.book.has_point(at):
		return true
	return edge.get_children().any(func(c: Node) -> bool: return c is Control and (c as Control).mouse_filter == MOUSE_FILTER_STOP and (c as Control).get_global_rect().has_point(at))


## Asked before anything else: true when `event` belongs to what is under way (a card that flies lands now, a sticker in the hand).
func ends(event: InputEvent) -> bool:
	return MotionSkip.pressed(event) and _end_flight()


## Something of the page moves by `step` (0 to 1) in this share of the time from panel to panel; then `lands`.
func _fly(step: Callable, share: float, lands: Callable = Callable()) -> void:
	var how := Motion.entry(PanelLayer.SWITCH)
	_flying = create_tween()
	_flying.tween_method(step, 0.0, 1.0, Motion.seconds(PanelLayer.SWITCH) * share).set_trans(how.trans).set_ease(how.ease)
	_flying.tween_callback(func() -> void:
		_flying = null
		if lands.is_valid():
			lands.call())


## For MotionSkip: a press that another motion takes ends this one too.
func motion_running() -> bool:
	return _flying != null and _flying.is_running()


func complete_motion() -> void:
	_end_flight()


func _ready() -> void:
	MotionSkip.register_passive(self)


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


## A title by hand on highlighter, on the page `box` (the right one when none is given).
func title(words: String, at: Vector2, box: Control = null, px: int = NotebookKit.TITLE_PX) -> void:
	var on := box if box != null else rest
	(_paint_first if on == first else _paint).append(func() -> void: NotebookKit.title(on, words, at, px))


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
	var of := BuffCard.look.size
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
			_number(c, piles[i][1], Vector2(of.x - 6.0, of.y * 0.42) * s)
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


## The things to choose from, one below the other on the right page, when a choice for `of` waits here. A taken one flies to its slot
## (`into`). False: none.
func offers(of: StringName, into: Vector2) -> bool:
	if facts.choice.get("of", &"") != of:
		return false
	title("Pick one", TITLE_AT)
	var all: Array = facts.choice["offers"]
	var row: Array[PanelOffer] = []
	for i in all.size():
		var thing: Dictionary = (all[i] as Dictionary).duplicate()
		thing["says"] = facts.known_words(String(thing["says"]))
		var o := PanelOffer.new(thing, i)
		o.position = OFFERS_AT + Vector2(0, i * OFFER_STEP)
		rest.add_child(o)
		row.append(o)
		o.taken.connect(_on_offer.bind(o, row, into))
		if not o.says_all():
			o.mouse_entered.connect(func() -> void: lens.tell(o.get_global_rect(), thing, null))
			o.mouse_exited.connect(lens.drop)
		var small: Array = thing.get("minors", [])
		for k in small.size():
			var r := PanelOffer.small_rect(k)
			target(Rect2(o.position + r.position, r.size), small[k], rest, Callable(), o.taken.emit)
	if facts.choice.get("skip", false):
		_skip(SKIP_AT)
	return true


## None of these.
func _skip(at: Vector2) -> void:
	_paint.append(func() -> void:
		rest.draw_style_box(_leaf_box(false), Rect2(at, SKIP_SIZE))
		PanelKit.say(rest, "SKIP", at + Vector2(SKIP_SIZE.x * 0.5, 23), LEAF_PX, Palette.TEXT_HI, 0.5))
	target(Rect2(at, SKIP_SIZE), {}, rest, Callable(), func() -> void: picked.emit(facts.choice["of"], facts.choice["at"], ""))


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
	var from := o.position
	_fly(func(t: float) -> void:
		o.position = from.lerp(into - PanelOffer.SIZE * 0.5, t)
		o.scale = Vector2.ONE * lerpf(1.0, OFFER_LANDS, t), 1.0, _landed.bind(o))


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
		var w := Palette.display().get_string_size(_leaves[i], HORIZONTAL_ALIGNMENT_LEFT, -1, LEAF_PX).x + 26.0
		var on := i == leaf
		var r := Rect2(x, LEAF_AT.y - (LEAF_UP if on else 0.0), w, LEAF_HIGH)
		_paint_edge.append(func() -> void:
			edge.draw_style_box(_leaf_box(on), r)
			PanelKit.say(edge, _leaves[i], r.position + Vector2(13, 23), LEAF_PX, Palette.VINYL_INK if on else Palette.TEXT_HI))
		target(Rect2(r.position, Vector2(w, LEAF_SEEN)), {}, edge, Callable(), turn_to.bind(i))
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
	mark(strokes, GreasePencilMark.Ink.PLAN, EYE_W, edge)


## A pencil mark on the page.
func mark(strokes: Array[PackedVector2Array], ink: GreasePencilMark.Ink, share: float, box: Control = null) -> void:
	var m := GreasePencilMark.new()
	m.ink = ink
	m.width_share = share
	(box if box != null else rest).add_child(m)
	for s in strokes:
		m.add_stroke(s)


func _run(all: Array[Callable]) -> void:
	for q in all:
		q.call()
