class_name HqTable
extends Control
## HQ as a table of notebooks (docs/storyboards/HQ_TABLE.md): four closed books in a fan on a tagged desk. A picked one slides to the middle, turns
## upright and opens (or the keys 1 to 4, as the books lie from left to right); Esc, BACK or a press beside it puts it back; with none open the same three close HQ. It shows the campaign and sends its moves up (`intent`);
## what came of them comes back through `show_result`.

const LOOK: HqTableLook = preload("res://content/config/hq_table_look.tres")
enum { ROOT, ROSTER, ARCHIVE, CHEST }

signal intent(move: String)
signal closed
## Offer `n` of the waiting doctrines goes on `wedge` and the rules will take it: just before the move is sent. The piece was held at `from` (screen
## px), `radius` from its middle to its edge.
signal picked(n: int, wedge: int, from: Vector2, radius: float)

var gs: BCampaignSession
## The four books in the look file's order.
var books: Array[HqClosedBook] = []
var strips: Array[HqStrip] = []
## The book that is picked, from the moment it leaves its place until it lies there again; -1 for none.
var picked_place := -1
var stage: NotebookStage
## What the open book shows.
var page: HqTablePage
var _desk: TextureRect
## The raids its picture shows.
var _held := 0
## Where the open book is drawn before it is shown.
var _press: SubViewport
var _note := HqStrip.new()
var _way_back: VerbSticker
## The open book is on its way back.
var _going_home := false


func _init() -> void:
	name = "HqTable"
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP


## The four covers as `NbCoversAhead` paints them.
static func covers() -> Array[Array]:
	return HqClosedBook.covers()


## Call Down: the campaign this table shows (read only).
func setup(session: BCampaignSession) -> void:
	gs = session
	if is_node_ready():
		refresh()


## Call Down: the game applied `move`; `r` is its answer. A refusal is said on a strip.
func show_result(_move: String, r: Dictionary) -> void:
	_say("" if bool(r.get("ok", false)) else BHqWhy.text(r))
	refresh()


func _ready() -> void:
	_lay_desk()
	for i in 4:
		var s := HqStrip.new()
		s.rotation_degrees = LOOK.strip_turns[i]
		s.ink = [Palette.HEAT_B, Palette.STICKER_FILL_PINK[1], Palette.CELL_ACID, Palette.CLEAR][i]
		s.rimmed = i == 2  # our lime needs the dark round it
		strips.append(s)
		add_child(s)
	for i in 4:
		var b := HqRootBook.new() if i == ROOT else HqClosedBook.new(i)
		b.pressed.connect(func() -> void: pick(i))
		books.append(b)
	for i in LOOK.stack:
		add_child(books[i])
	_note.visible = false
	add_child(_note)
	_way_back = BVerb.sticker("BACK", VerbSticker.Fill.WHITE, LOOK.back_px)
	_way_back.name = "Back"
	_way_back.pressed.connect(back)
	BVerb.seat(_way_back, LOOK.back_at.position, LOOK.back_at.size)
	add_child(_way_back)
	if gs != null:
		refresh()


## The table with a stroke in it for each raid held off; its picture is made anew only when there is one more.
func _lay_desk() -> void:
	var held := gs.c.doc_held if gs != null else 0
	if _desk != null:
		if _held == held:
			return
		_desk.queue_free()
	_held = held
	_desk = HqDesk.baked(LOOK.area, held)
	_desk.modulate = _grey(LOOK.level(picked_place >= 0))
	_desk.gui_input.connect(_beside)
	add_child(_desk)
	move_child(_desk, 0)


## Reads the campaign again: the strips, the wheel on /root, the open page.
func refresh() -> void:
	var c := gs.c
	_lay_desk()
	var now: Array[String] = ["HEAT %d" % c.heat, "HQ %d/%d" % [c.hq_hp, c.hq_max], "$%d" % c.credits, "CREW %d/%d" % [c.crew.size(), gs.roster_cap()]]
	for i in strips.size():
		strips[i].say(now[i])
	_lay_strips(false)
	(books[ROOT] as HqRootBook).wheel.show_state(c.doc, c.root_dmg, c.doc_combos, c.hq_max)
	if page != null:
		page.gs = gs
		page.again()


## Takes book `place` from the table and opens it, at its leaf `at_leaf`. False when one is picked already.
func pick(place: int, at_leaf: int = 0) -> bool:
	if picked_place >= 0:
		return false
	picked_place = place
	var b := books[place]
	b.set_hot(false)
	move_child(b, -1)
	_make_page()
	if page is HqLeavesPage:
		(page as HqLeavesPage).turn(at_leaf)
	_light(true)
	_slide(b, LOOK.open_at - b.size * 0.5, 0.0, _open)
	return true


## Call Down: the way in from the city map's MARKET door, WAR CHEST at its ARMORY.
func to_market() -> void:
	pick(CHEST, HqChestPage.leaves_of(gs).size() - 1)


## Opens book `place` at once, whatever is open now (a tester's move, GameMoves).
func turn_to(place: int) -> void:
	finish()
	put_back()
	finish()
	pick(place)
	finish()


## Closes the open book and puts it back. False when none is open yet.
func put_back() -> bool:
	if stage == null or stage.state != NotebookStage.State.OPEN:
		return false
	_say("")
	stage.close()
	return true


## The end of whatever moves, at once.
func finish() -> void:
	for i in 2:
		if _sliding != null and _sliding.is_valid():
			_sliding.custom_step(INF)
		if stage != null and stage.moving():
			stage.skip()


## Whether something is on its way.
func moving() -> bool:
	return picked_place >= 0 and (stage == null or stage.state != NotebookStage.State.OPEN)


# --- for what happens to /root and lies over this table (the answer group) ---

## The wheel that can be seen: the open book's, or the one on the closed cover.
func wheel() -> HqWheel:
	return (page as HqRootPage).wheel if page is HqRootPage and page.is_visible_in_tree() else (books[ROOT] as HqRootBook).wheel


## Where the wheel stands on the screen.
func root_rect() -> Rect2:
	return wheel().get_global_rect()


## The edge of the campaign's wedge `w` on the screen; empty when the painted wheel has no place for it.
func wedge_outline(w: int) -> PackedVector2Array:
	var on := wheel()
	return on.get_global_transform() * on.outline(on.wedge_of.find(w)) if on.wedge_of.has(w) else PackedVector2Array()


## The middle of wedge `w` on the screen, the wheel's own when it has no place for it.
func wedge_middle(w: int) -> Vector2:
	var on := wheel()
	var out := Vector2.UP.rotated(on.turn_of(on.wedge_of.find(w))) * on.radius() * LOOK.stencil_out if on.wedge_of.has(w) else Vector2.ZERO
	return on.get_global_transform() * (on.size * 0.5 + out)


## The wheel once more as a plain picture with the stickers `doc` (wedge -> doctrine id); it takes no press. The caller adds, places and frees it.
func root_picture(doc: Dictionary) -> Control:
	var out := HqWheel.new()
	out.size = wheel().size
	out.on_paper = wheel().on_paper
	out.show_state(doc, gs.c.root_dmg, gs.c.doc_combos.filter(func(cb: Dictionary) -> bool:
		return (cb["wedges"] as Array).all(func(w: int) -> bool: return doc.has(w))), gs.c.hq_max)
	return out


## Shows or hides the wheel; hidden it takes no press.
func root_visible(on: bool) -> void:
	wheel().visible = on


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if picked_place < 0 and key != null and key.pressed and not key.echo and key.keycode >= KEY_1 and key.keycode < KEY_1 + books.size():
		get_viewport().set_input_as_handled()
		pick(LOOK.reading[key.keycode - KEY_1])
		return
	if not event.is_action_pressed(&"ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	back()


## One step back, by key or mouse: what moves ends, an open book goes back to its place, with none open HQ closes.
func back() -> void:
	if moving():
		finish()
	elif not (page != null and page.step_back()) and not put_back():
		closed.emit()


func _beside(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		if moving() or page == null or not page.paper().has_point(click.position):  # a press on the open book's own paper is no press beside it
			back()


var _sliding: Tween


func _slide(b: HqClosedBook, to: Vector2, turn: float, then: Callable) -> void:
	if not Motion.live(&"hq_book_slide"):
		b.position = to
		b.rotation_degrees = turn
		then.call()
		return
	var e := Motion.entry(&"hq_book_slide")
	_sliding = create_tween().set_parallel().set_trans(e.trans).set_ease(e.ease)
	_sliding.tween_property(b, ^"position", to, Motion.seconds(&"hq_book_slide"))
	_sliding.tween_property(b, ^"rotation_degrees", turn, Motion.seconds(&"hq_book_slide"))
	_sliding.finished.connect(then, CONNECT_ONE_SHOT)


## Lays out the open book out of sight, while the closed one is on its way.
func _make_page() -> void:
	page = _page_of(picked_place)
	page.gs = gs
	page.intent.connect(func(m: String) -> void: intent.emit(m))
	page.done.connect(put_back)
	if page is HqRootPage:
		(page as HqRootPage).picked.connect(func(n: int, w: int, from: Vector2, r: float) -> void: picked.emit(n, w, from, r))
	_press = SubViewport.new()
	_press.size = Vector2i(LOOK.area)
	_press.transparent_bg = true
	_press.disable_3d = true
	_press.gui_disable_input = true
	_press.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_press)
	_press.add_child(page)
	page.lay()


func _open() -> void:
	var b := books[picked_place]
	stage = NotebookStage.new()
	add_child(stage)
	var shown := _press.get_texture().get_image() if Motion.animating() else null
	page.reparent(stage, false)
	_press.queue_free()
	remove_child(b)
	var at := Rect2(b.position, b.size)
	stage.attach(b, page, NotebookOpenMotion.Style.SPLAY, at, at)
	stage.spread_rect = page.paper()
	stage.pages_image = shown if shown != null and not shown.is_empty() else null
	stage.fx_event = &"table"
	stage.closed.connect(_home)
	move_child(_note, -1)
	for s in strips:
		move_child(s, -1)
	move_child(_way_back, -1)
	stage.open()


func _page_of(place: int) -> HqTablePage:
	match place:
		ROOT:
			return HqRootPage.new()
		CHEST:
			return HqChestPage.new()
		ROSTER:
			return HqRosterPage.new()
		ARCHIVE:
			return HqArchivePage.new()
	return HqTablePage.new()


func _home() -> void:
	var b := books[picked_place]
	stage.remove_child(b)
	stage.queue_free()
	stage = null
	page = null
	add_child(b)
	_light(false)
	_slide(b, LOOK.places[picked_place] - b.size * 0.5, LOOK.turns[picked_place], _lie)


## Everything lies as it did.
func _lie() -> void:
	for i in LOOK.stack:
		move_child(books[i], -1)
	move_child(_note, -1)
	move_child(_way_back, -1)
	picked_place = -1


## The strips lie in a row over the desk, and beside the book while one is open.
func _lay_strips(move: bool) -> void:
	var beside := picked_place >= 0 and not _going_home
	var x := LOOK.strips_at.x
	for i in strips.size():
		var s := strips[i]
		var small := LOOK.strips_small if beside else 1.0
		var to := Vector2(x, LOOK.strips_at.y)
		if beside:
			to = LOOK.strips_beside + Vector2(0, LOOK.strips_down * i) - s.size * 0.5 * (1.0 - small)  # it shrinks round its middle
		x += s.size.x + LOOK.strip_gap
		for part: Array in [[^"position", to], [^"scale", Vector2.ONE * small]]:
			if not move or Motion.run(&"hq_book_slide", s, part[0], part[1]) == null:
				s.set_indexed(part[0], part[1])


## Darkens the desk and the other books while one is picked.
func _light(dark: bool) -> void:
	_going_home = not dark
	_lay_strips(true)
	var rest: Array[Control] = [_desk]
	rest.append_array(books)
	for c in rest:
		var full := LOOK.level(false) if c == _desk else 1.0
		var to := _grey(full * (LOOK.level(true) / LOOK.level(false) if dark and (picked_place < 0 or c != books[picked_place]) else 1.0))
		if Motion.run(&"hq_book_slide", c, ^"modulate", to) == null:
			c.modulate = to


## Why the rules did not take the last move; empty when they did.
func refusal() -> String:
	return _note.words if _note.visible else ""


func _say(words: String) -> void:
	_note.visible = words != ""
	if words != "":
		_note.say(words)
		_note.position = Vector2((LOOK.area.x - _note.size.x) * 0.5, LOOK.area.y - _note.size.y - LOOK.strips_at.y)


static func _grey(level: float) -> Color:
	return Color(level, level, level)
