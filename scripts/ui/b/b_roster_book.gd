class_name BRosterBook
extends Control
## PNA1 NB5 / NB6: the ROSTER notebook, open over the city map (a click on the closed ROSTER book). Page one is the crew: each
## operative a taped instant photo with its graffiti name and a few pen notes (class, level, station); a click opens that
## operative's own spread: the left page a big taped photo, the name in graffiti, pen notes (class, HP, station), the traits
## as circled tags and the weapons as post-its; the right page their talents as a pen-drawn circuit (TalentCircuit: the
## taken ones lit and highlighted), then their implants taped to the page. The mouse on a talent or a weapon lays its rule text on
## a post-it. The runner's deck (the old Slap Stack sheet) is one sticker away (`deck_requested`). A view: every number
## and word is the session's / the content's; it changes no state. Signals go up: `closed` (ESC, BACK on the crew page),
## `deck_requested(op_id)`, `picked(op_id)` (a runner opened, the map's own selection follows).

## Its pages were laid anew: other people, or one person's.
signal laid
signal closed
signal deck_requested(op_id: int)
signal picked(op_id: int)
## The level waiting for the open person is to be given (`open_pick`).
signal pick_asked
## PRS2: a crew move the player asked for (`bench:ID`, `field:ID`, `sell:ID`); the map view passes it up.
signal intent(move: String)

## PHB2 (designer 2026-11-29, A): the ROSTER spread is the same size as the reward screen's deck page: the kit's one open-book size
## (NotebookLook.book_rect), the same paper margins (its page_inset).
static func book_size() -> Vector2:
	return NotebookLook.shared().book_rect.size
## The crew page: a photo's width, one cell (px), the pen notes' offset beside the photo, the grid's top under the page header.
const CREW_PHOTO_W := 100.0
const CREW_CELL := Vector2(128.0, 300.0)
const CREW_TOP := 24.0
## A person's cell on the crew page at most (px; four to a page are narrower), the photo's share of it, BENCH and SELL (px of their words, the place
## of each), the words below them (px) and the room left free at the foot of the page for BACK.
const MATE_W := 166.0
const MATE_PHOTO := 0.88
const MATE_VERB_PX := 16.0
const MATE_VERB_H := 30.0
const MATE_VERBS_W := 92.0
## The two jobs as prints: at most so wide and at least, their height by that, the gap; the line about the next level; how wide the notes of one alone are.
const JOB_W := 216.0
const JOB_H := 0.72
const JOB_LEAST := 80.0
const JOB_GAP := 14.0
const NEXT_PX := 19
const ALONE_NOTES := 112.0
const MATE_PX := 15
const MATE_FOOT := 62.0
## LEVEL UP on a person's right page (px).
const LEVEL := Vector2(130.0, 44.0)
const LEVELS_PX := 20
const LEVELS_X := 150.0
## People to a page before they get less room. With fewer than three to a page the notes stand beside the photo; how much of the cell the photo has
## then, and where the notes start under its top.
const MATES_ROOMY := 2
const MATE_PHOTO_BESIDE := 0.5
const MATE_NOTES := 14.0
## And of one who has the page to themselves.
const MATE_PHOTO_ALONE := 0.36
## What a person carries: their wheel in small, at most so wide (px), and the implants beside it.
const CARRY_WHEEL := 210.0
const CARRY_CHIP := 46.0
const CARRY_GAP := 8.0
## The places still free, in small at the foot of the right page (px): a frame, the gap between two.
const FREE := Vector2(40.0, 52.0)
const FREE_GAP := 10.0
## The tickets of what was taken: right of the page's red line, at the foot, and how many places the empty page keeps for them.
const DEEDS_X := 18.0
## The room of the leaves' stickers over it on the table of HQ.
const LEAVES_H := 46.0
const DEEDS_FOOT_X := 48.0
const DEEDS_FREE := 4
const DEEDS_LATEST := 3
const TALLY_TOP := 24.0
const TALLY_H := 38.0
const TALLY_GAP := 14.0
const TALLY_FROM := 250.0
const TALLY_PX := 20
const PAGE_PAD := Vector2(24.0, 18.0)
## A trap somebody brings: so much larger than in the raid's hand.
const BRINGS_GROW := 1.3
const BRINGS_JOB := 180.0
const HEAD_H := 44.0
## The operative's spread: the big photo's width, the notes' left edge, the weapons' post-it, the weapons' top, the implants' top,
## the circuit's box in the right page, the chip's die.
const BIG_PHOTO_W := 246.0
const NOTES_X := 290.0
const WEAPON_POST := Vector2(147.0, 76.0)
## The post-it of one or two weapons, which have the row to themselves, and its letters; the one that says what they carry, beside the photo.
const WEAPON_LARGE := Vector2(222.0, 124.0)
const WEAPON_LARGE_PX := 26
const CARRY_POST := Vector2(196.0, 64.0)
const CARRY_AT := Vector2(296.0, 262.0)
const WEAPONS_Y := 440.0
const CIRCUIT_AT := Vector2(14.0, 22.0)
const CIRCUIT_SIZE := Vector2(490.0, 296.0)
## PTT2b: the wheel's top on the right page (under its heading).
const WHEEL_TOP := 44.0
## PNC1 (2.7): a trait's tag sticker: the strip's height, the word's size and the strip's padding beside it (px).
const TAG_H := 24.0
const TAG_PX := 17
const TAG_PAD := 12.0
const RULE_W := 210.0
const RULE_PAD := 12.0
## The circuit's leaves per group at most (the taken ones first, then the ones open to pick).
const LEAVES_MAX := 5
const SCRIM_A := 0.55
## A lost person's cell (px), and the black bar over their photo: how far it stands out at each side, its height, its place as a share of the width.
const LOST_CELL_H := 252.0
const REDACTED_OVER := 5.0
const REDACTED_H := 22.0
const REDACTED_AT := 0.5

## Off where the book lies on a page that darkens the screen itself.
var own_scrim: bool = true
## The Slap Stack can be laid out from here.
var decks: bool = true
## The book lies on the table of HQ: its leaves' stickers stand at the head of the right page, and the table has its own BACK.
var on_table: bool = false
## The leaf of those who did not come back is open instead of the crew's.
var lost_leaf: bool = false
var gs: BCampaignSession = null
## The operative whose spread is open (-1 = the crew page).
var op_id: int = -1
## Whom the pointer was on last: BENCH and SELL show there.
var _at: int = -1
var _stage: Control = null
var _book: NotebookBook = null
var _rule: Control = null


func _init() -> void:
	name = "RosterBook"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL


## Call Down: the session this book reads, and the operative opened first (-1: the crew page).
func setup(session: BCampaignSession, p_op: int = -1) -> BRosterBook:
	gs = session
	op_id = p_op
	_rebuild()
	return self


func _ready() -> void:
	_take_focus.call_deferred()


## PHB1: a book closed at once (or under a focus-disabled parent) never takes focus. A method: the engine drops its call with the book, a lambda's it reports.
func _take_focus() -> void:
	if is_inside_tree() and is_visible_in_tree() and get_focus_mode_with_override() != Control.FOCUS_NONE:
		grab_focus()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_place()


## PNC1 (2.4): the open book's node (the book on its desk, without the scrim), what the notebook stage opens and closes.
func stage_node() -> Control:
	return _stage


## Opens operative `id`'s spread (false when they are not in the crew).
func open_op(id: int) -> bool:
	if gs == null or gs.c.op(id) == null:
		return false
	var was: int = op_id
	op_id = id
	picked.emit(id)
	if was == id:
		_rebuild()
	else:
		_turned(&"page_turn", -1, _rebuild)
	return true


## Back to the crew page (true), or out of the book when already there (false; `closed` was sent).
func back() -> bool:
	if op_id >= 0 or lost_leaf:
		op_id = -1
		lost_leaf = false
		_turned(&"sheet_back", 1, _rebuild)
		return true
	closed.emit()
	return false


## FX5-3 seam (notes #126-#128): runs `change` (it rebuilds the book) under page turn `ev`, LEFT (`dir` -1: on) or RIGHT
## (+1: back): the still of the spread as it was, then the turn over the rebuilt one. Motion off: just the rebuild.
func _turned(ev: StringName, dir: int, change: Callable) -> void:
	var old: Texture2D = FxESeams.still(self)
	change.call()
	if old == null or _book == null:
		return
	var rs: Array[Rect2] = FxESeams.page_rects(self, _book)
	FxESeams.turn(self, ev, dir, old, rs[0], rs[1])


## PRS3: a SELL press asks first; only SELL on the post-it sends the move.
func _ask_sell(who: String, price: int, move: String) -> void:
	if has_node("SellConfirm"):
		return
	BSellConfirm.open(self, who, price).accepted.connect(func() -> void: intent.emit(move))


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k != null and k.pressed and not k.echo and k.keycode == KEY_ESCAPE:
		accept_event()
		back()


func _place() -> void:
	if _stage == null:
		return
	_stage.position = ((size - book_size()) * 0.5).round()


func _rebuild() -> void:
	for ch in get_children():
		ch.queue_free()
	_rule = null
	if gs == null:
		return
	var scrim := ColorRect.new()
	scrim.name = "Scrim"
	scrim.color = Color(BMapLook.GLASS, SCRIM_A)
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	scrim.visible = own_scrim
	add_child(scrim)
	_stage = Control.new()
	_stage.name = "Stage"
	_stage.size = book_size()
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage)
	_book = NotebookPieces.book(Vector2.ZERO, book_size().y, true)  # PHB3: equal pages
	_stage.add_child(_book)
	if op_id >= 0 and gs.c.op(op_id) != null:
		_spread(gs.c.op(op_id))
	elif lost_leaf:
		_lost_pages()
	else:
		op_id = -1
		_crew_pages()
	_place()
	laid.emit()


# ------------------------------------------------------------------ the crew page

func _crew_pages() -> void:
	var crew: Array = gs.c.crew
	var slots: int = maxi(gs.roster_cap(), crew.size())
	_heading(_book.left_page, "ROSTER")
	if gs.c.levels > 0 and crew.any(func(o: BOperativeState) -> bool: return level_why(o).is_empty()):
		var l := NotebookPieces.pen("%s to give" % Counted.of(gs.c.levels, "level"), LEVELS_PX)
		l.name = "LevelsToGive"
		l.position = PAGE_PAD + Vector2(LEVELS_X, 6.0)
		_book.left_page.add_child(l)
	if gs.c.op(_at) == null and not crew.is_empty():
		_at = crew[0].id
	var i: int = 0
	var per_page: int = 1 if crew.size() == 1 else maxi(MATES_ROOMY, ceili(crew.size() / 2.0))
	for page in [_book.left_page, _book.right_page]:
		var pg: Control = page
		var cols: int = maxi(1, mini(per_page, floori(pg.size.x / CREW_CELL.x)))
		var wide: float = floorf(pg.size.x / cols)
		var x0: float = (pg.size.x - cols * wide) * 0.5
		var top: float = PAGE_PAD.y + HEAD_H + CREW_TOP
		var room := Vector2(wide, (pg.size.y - top - MATE_FOOT) / maxf(1.0, ceilf(per_page / float(cols))))
		for n in per_page:
			if i >= crew.size():
				break
			@warning_ignore("integer_division")
			var origin := Vector2(x0 + (n % cols) * room.x, top + (n / cols) * room.y)
			pg.add_child(_crew_cell(crew[i], origin, room))
			i += 1
	for n in mini(1, slots - crew.size()):  # one dashed place says that somebody may still come
		var frame := DashedFrame.new(FREE)
		frame.name = "Empty_%d" % n
		var foot := _book.right_page.size - PAGE_PAD - FREE
		frame.position = foot
		_book.right_page.add_child(frame)
	_deeds(crew.size(), per_page)
	if not on_table:
		_back_sticker(false)
	if not gs.archive.lost.is_empty():
		var b: VerbSticker = BVerb.sticker("LOST", VerbSticker.Fill.WHITE, 15.0, 0.0)
		b.name = "LostSticker"
		BVerb.seat(b, Vector2(160.0, book_size().y - 52.0), Vector2(100.0, 32.0))
		b.pressed.connect(open_lost)
		_stage.add_child(b)


## What the cell has done so far. While nobody stands on the right page it is all of that page: ticket stubs of the places taken, and under them its
## netruns, raids and hacks kept with strokes. Else the newest stubs lie along the foot under the people.
func _deeds(people: int, per_page: int) -> void:
	var page: Control = _book.right_page
	var taken := TakenTicket.taken(gs)
	var one := NotebookLook.shared().ticket
	if people > per_page:
		var y := page.size.y - PAGE_PAD.y - one.y
		var n := TakenTicket.lay(_book.left_page, taken.slice(0, 1), Rect2(page.size.x - DEEDS_X - one.x, y, one.x, one.y))
		TakenTicket.lay(page, taken.slice(n), Rect2(DEEDS_FOOT_X, y, page.size.x - DEEDS_FOOT_X - (FREE.x + FREE_GAP) * clampi(gs.roster_cap() - people, 0, 1) - PAGE_PAD.x, one.y))
		return
	var down := LEAVES_H if on_table else 0.0
	_heading(page, "TAKEN SO FAR", down)
	var top := PAGE_PAD.y + HEAD_H + CREW_TOP + down
	var x := PAGE_PAD.x + DEEDS_X
	var foot := page.size.y - PAGE_PAD.y - FREE.y - FREE_GAP
	TakenTicket.lay(page, taken, Rect2(x, top, page.size.x - PAGE_PAD.x - x, foot - top), DEEDS_FREE, DEEDS_LATEST)
	var rows := ceili(DEEDS_FREE / 2.0)
	var y := top + rows * (one.y + NotebookLook.shared().ticket_gap.y) + TALLY_TOP
	for part: Array in [["NETRUNS WON", gs.c.doc_runs], ["RAIDS HELD OFF", gs.c.doc_held], ["HACKS BROUGHT HOME", gs.c.hacks.size()]]:
		if y + TALLY_H > foot:
			return
		if int(part[1]) == 0:  # it comes with its first stroke
			continue
		var t := TallyRow.new(part[0], part[1], Vector2(page.size.x - PAGE_PAD.x - x, TALLY_H), TALLY_FROM, TALLY_PX)
		t.name = "Tally_" + String(part[0]).get_slice(" ", 0)
		t.position = Vector2(x, y)
		page.add_child(t)
		y += TALLY_H + TALLY_GAP


## Turns to those who did not come back.
func open_lost() -> void:
	lost_leaf = true
	_turned(&"page_turn", -1, _rebuild)


## Those who did not come back, the last one first: the photo under a black bar, who they were, where it was and who was there.
func _lost_pages() -> void:
	var gone: Array[Dictionary] = gs.archive.lost.duplicate()
	gone.reverse()
	_heading(_book.left_page, "LOST")
	var at: int = 0
	for pg: Control in [_book.left_page, _book.right_page]:
		var cols: int = maxi(1, floori(pg.size.x / CREW_CELL.x))
		var rows: int = maxi(1, floori((pg.size.y - PAGE_PAD.y - HEAD_H - CREW_TOP) / LOST_CELL_H))
		var x0: float = (pg.size.x - cols * CREW_CELL.x) * 0.5
		for n in cols * rows:
			if at >= gone.size():
				break
			@warning_ignore("integer_division")
			pg.add_child(_lost_cell(gone[at], Vector2(x0 + (n % cols) * CREW_CELL.x, PAGE_PAD.y + HEAD_H + CREW_TOP + (n / cols) * LOST_CELL_H)))
			at += 1
	_back_sticker(true)


func _lost_cell(e: Dictionary, origin: Vector2) -> Control:
	var o: BOperativeState = BArchiveLog.person_of(e)
	var cell := Control.new()
	cell.name = "Lost_%d" % o.id
	cell.position = origin
	cell.size = Vector2(CREW_CELL.x, LOST_CELL_H)
	cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ph: Control = NotebookPieces.photo(o.cls, o.cs, o.cs.to_upper(), CREW_PHOTO_W, o.id, _tilt(o.id))
	ph.position = Vector2((CREW_CELL.x - CREW_PHOTO_W) * 0.5, 8.0)
	cell.add_child(ph)
	var bar := ColorRect.new()
	bar.name = "Redacted"
	bar.color = Palette.INK
	bar.size = Vector2(CREW_PHOTO_W + REDACTED_OVER * 2.0, REDACTED_H)
	bar.position = ph.position + Vector2(-REDACTED_OVER, CREW_PHOTO_W * REDACTED_AT)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var word := Label.new()
	word.text = "REDACTED"
	word.add_theme_font_override("font", Palette.mono())
	word.add_theme_font_size_override("font_size", NotebookLook.shared().note_px)
	word.add_theme_color_override("font_color", Palette.PAPER)
	word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	word.set_anchors_preset(Control.PRESET_FULL_RECT)
	bar.add_child(word)
	cell.add_child(bar)
	var foe := FwContent.shared().enemies.get(String(e["enemy"])) as FwEnemyData
	var y: float = ph.position.y + ph.size.y + 8.0
	for ln: String in ["%s  LV%d" % [_class_name(o.cls).to_upper(), o.lv], String(e["place"]).to_upper(), foe.display_name if foe != null else ""]:
		if ln == "":
			continue
		var l: Label = NotebookPieces.pen(ln, 15, CREW_CELL.x - 12.0)
		l.position = Vector2(8.0, y)
		cell.add_child(l)
		y += l.size.y + 2.0
	return cell


## The word at the top of page `pg`, on a swipe of the highlighter.
func _heading(pg: Control, words: String, down := 0.0) -> void:
	var head: Label = NotebookPieces.pen(words, 26)
	head.name = "Header"
	head.position = PAGE_PAD + Vector2(0, down)
	var sw: ColorRect = NotebookPieces.highlight(Vector2(head.size.x + 24.0, head.size.y * 0.8), 0, -1.2)
	sw.position = head.position + Vector2(-8.0, head.size.y * 0.15)
	pg.add_child(sw)
	pg.add_child(head)


## True for whoever is on the netrun now.
func is_out(o: BOperativeState) -> bool:
	return gs.c.street != null and gs.c.street.op == o.id


## Where `o` is: at a post of the map, or out on a street.
func where_words(o: BOperativeState) -> String:
	if is_out(o):
		return "OUT: %s" % gs.c.street.name.to_upper()
	var post := gs.c.station_of(o.id)
	return "AT " + (post if post == BCampaignState.HQ else TakenTicket.called(gs, post))


## The health of `o`: as it is now while they are out; else what they set out with. With the four-wedge fight both are on that fight's scale.
func health_words(o: BOperativeState) -> String:
	if is_out(o):
		var now: Dictionary = gs.run_health()
		return "HP %d / %d" % [now["hp"], now["max"]]
	return ""


func _crew_cell(o: BOperativeState, origin: Vector2, room: Vector2) -> Control:
	var cell := Control.new()
	cell.name = "Crew_%d" % o.id
	cell.position = origin
	cell.size = room
	cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var beside: bool = room.x > MATE_W * 1.2
	var alone: bool = room.x > MATE_W * 2.0
	var photo_w: float = room.x * (MATE_PHOTO_ALONE if alone else MATE_PHOTO_BESIDE if beside else MATE_PHOTO)
	var ph: Control = NotebookPieces.photo(o.cls, o.cs, o.cs.to_upper(), photo_w, o.id, _tilt(o.id))
	ph.position = Vector2(8.0 if beside else (room.x - photo_w) * 0.5, 8.0)
	cell.add_child(ph)
	var x: float = ph.position.x + photo_w + 12.0 if beside else 8.0
	var y: float = ph.position.y + (MATE_NOTES if beside else ph.size.y + 8.0)
	var notes: float = ALONE_NOTES - 6.0 if alone else room.x - x - 4.0
	var said: Array[String] = [_class_name(o.cls).to_upper() + "  " + BHqWhy.tr_fmt("LV%d", [o.lv])]
	if is_out(o):
		said.append("OUT")
	elif gs.c.station_of(o.id) != BCampaignState.HQ:  # at home is as it should be: nothing to say
		said.append(where_words(o))
	for ln in said:
		var l: Label = NotebookPieces.pen(String(ln), MATE_PX, notes)
		l.position = Vector2(x, y)
		cell.add_child(l)
		y += l.size.y + 2.0
	var hit := Control.new()
	hit.name = "Hit"
	hit.set_anchors_preset(Control.PRESET_FULL_RECT)
	hit.mouse_filter = Control.MOUSE_FILTER_STOP
	hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var oid: int = o.id
	ArchiveLookup.tag(hit, ArchiveLookup.OPERATIVES, o.cls)  # PHB1: right-click looks the class up
	hit.gui_input.connect(func(e: InputEvent) -> void:
		var mb := e as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			open_op(oid))
	cell.add_child(hit)
	# PRS2: ACTIVE (fights in a raid) or BENCH (does not), a sticker to switch it, and SELL with its price
	var benched: bool = gs.is_benched(o.id)
	var tag: Label = NotebookPieces.pen(health_words(o) if is_out(o) else "ON THE BENCH" if benched else "", MATE_PX, notes)
	tag.name = "Tag_%d" % o.id
	tag.position = Vector2(x, y)
	cell.add_child(tag)
	var under: float = y + tag.size.y + CARRY_GAP
	var foot: float = ph.position.y + ph.size.y
	var line := Rect2(6.0, y + tag.size.y, room.x - 12.0, MATE_VERB_H)
	if beside:  # next to the name, one under the other
		line = Rect2(x, foot - MATE_VERB_H * 2.0, minf(notes, MATE_VERBS_W), MATE_VERB_H * 2.0)
	var verbs := _verbs(o, line, benched)
	cell.add_child(verbs)
	verbs.visible = o.id == _at
	hit.mouse_entered.connect(_point_at.bind(o.id))
	y = maxf(under, line.end.y) + CARRY_GAP if beside else line.end.y
	if alone:  # the page has the room beside the photo
		y = maxf(y, _carried(cell, o, 8.0, x + ALONE_NOTES) + CARRY_GAP)
		_known(cell, o, _next_level(cell, o, _jobs(cell, o, y, 0.0)))
	else:
		_known(cell, o, _carried(cell, o, _jobs(cell, o, y)))
	return cell


## BENCH (or FIELD) and SELL of `o` in `line`, small: side by side, or one under the other where that is narrow. They show only on whoever the
## pointer was on last (`_point_at`), so that the page does not repeat them for everybody.
func _verbs(o: BOperativeState, line: Rect2, benched: bool) -> Control:
	var box := Control.new()
	box.name = "Verbs_%d" % o.id
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.position = line.position
	box.size = line.size
	var under := line.size.y > MATE_VERB_H
	var one := Vector2(line.size.x if under else line.size.x * 0.5, MATE_VERB_H)
	var move := "%s:%d" % ["field" if benched else "bench", o.id]
	var turn: VerbSticker = BVerb.sticker("FIELD" if benched else "BENCH", VerbSticker.Fill.YELLOW, MATE_VERB_PX)
	turn.pressed.connect(func() -> void: intent.emit(move))
	var price: int = gs.sell_price(o)
	var gone := "sell:%d" % o.id
	var sell: VerbSticker = BVerb.sticker("SELL +%d" % price, VerbSticker.Fill.WHITE, MATE_VERB_PX)
	sell.pressed.connect(func() -> void: _ask_sell(o.cs.to_upper(), price, gone))
	for part: Array in [[turn, move, Vector2.ZERO], [sell, gone, Vector2(0.0, MATE_VERB_H) if under else Vector2(one.x, 0.0)]]:
		var b: VerbSticker = part[0]
		b.name = "Move_" + String(part[1]).replace(":", "_")
		b.set_meta("move", part[1])
		b.disabled = not gs.crew_why(String(part[1]).get_slice(":", 0), str(o.id)).is_empty()
		BVerb.seat(b, part[2], one)
		box.add_child(b)
	return box


## The pointer is on `id`: BENCH and SELL are there now.
func _point_at(id: int) -> void:
	_at = id
	for box: Control in _book.find_children("Verbs_*", "Control", true, false):
		box.visible = box.name == "Verbs_%d" % id


## The two jobs of `o` as prints side by side from `y` down, where the cell has the room and `leave` px remain under them. As long as traits and
## weapons are in the game they have that room. Where they end.
func _jobs(cell: Control, o: BOperativeState, y: float, leave := CARRY_CHIP * 2.0) -> float:
	var one := Vector2.ONE * minf(JOB_W, (cell.size.x - 16.0 - JOB_GAP) * 0.5)
	one.y = floorf(one.x * JOB_H)
	if not gs.old_raid_out or not gs.fw_perks() or one.x < JOB_LEAST or cell.size.y - y - one.y < leave:
		return y
	var fight := JobPrint.new(JobPrint.FIGHT, JobPrint.fight_of(gs, o), one, _tilt(o.id + 1) * 0.6)
	fight.position = Vector2(8.0, y + JOB_GAP * 0.5)
	cell.add_child(fight)
	var raid := JobPrint.new(JobPrint.RAID, JobPrint.raid_of(o.cls), one, _tilt(o.id + 2) * 0.6)
	raid.position = fight.position + Vector2(one.x + JOB_GAP, 0.0)
	cell.add_child(raid)
	return y + one.y + JOB_GAP * 2.0


## What the next level of `o` offers, by name, and what gives it. Where it ends.
func _next_level(cell: Control, o: BOperativeState, y: float) -> float:
	var names := PackedStringArray(gs.levels.offer(o.id).map(func(e: Dictionary) -> String: return _talent_name(String(e["k"])).to_upper()))
	if not gs.old_raid_out or names.is_empty() or o.lv >= gs.levels.cfg.level_max:
		return y
	var ready := level_why(o).is_empty()
	var head := NotebookPieces.pen("NEXT LEVEL" + (", TO GIVE NOW" if ready else ": WIN A RUN"), NEXT_PX)
	head.name = "NextLevel"
	head.position = Vector2(8.0, y)
	if ready:
		var mark := NotebookPieces.highlight(Vector2(head.size.x + 16.0, head.size.y * 0.8), 0, -1.0)
		mark.position = head.position + Vector2(-6.0, head.size.y * 0.15)
		cell.add_child(mark)
	cell.add_child(head)
	var l := NotebookPieces.pen(" / ".join(names), NEXT_PX, cell.size.x - 16.0)
	l.name = "NextNames"
	l.position = Vector2(8.0, y + head.size.y)
	cell.add_child(l)
	return l.position.y + l.size.y


## What `o` carries, as large as the cell allows, from `y` down: their wheel of talents, and the implants that work for them. Where it ends.
func _carried(cell: Control, o: BOperativeState, y: float, x := 0.0) -> float:
	var chips: Array[BImplantData] = []
	for k in gs.c.imps:
		if BCarrierLine.on(gs) and gs.c.carrier_of(String(k)) == o.id and gs.K.implants.has(String(k)):
			chips.append(gs.K.implants[String(k)])
	var below := x > 0.0 or cell.size.x < MATE_W * 1.2  # where it is narrow the chips lie under the wheel, else on its right
	var side: float = CARRY_CHIP + CARRY_GAP if not chips.is_empty() and not below else 0.0
	var wide: float = minf(minf(CARRY_WHEEL, cell.size.x - side - x), cell.size.y - y)
	if gs.wheel_on() and wide > CARRY_CHIP:
		var wheel := TalentWheelView.new()
		wheel.name = "SmallWheel"
		wheel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wheel.position = Vector2(x, y)
		wheel.size = Vector2.ONE * wide
		cell.add_child(wheel.setup(gs.RK, gs.raid.op_seen(o), TalentWheelView.Mode.VIEW))
		if wheel.is_w2():
			var pencil := TalentPencil.new(wheel, gs.levels.offer(o.id), o.lv, gs.levels.cfg.level_max, level_why(o).is_empty())
			pencil.level_asked.connect(_ask_level.bind(o.id))
			wheel.add_child(pencil)
			pencil.small = true
	for i in chips.size():
		var chip := Control.new()
		chip.name = "Chip_" + chips[i].id
		chip.position = Vector2(x + i * (CARRY_CHIP + CARRY_GAP), y + wide + CARRY_GAP) if below else Vector2(x + wide + CARRY_GAP, y + i * (CARRY_CHIP + CARRY_GAP))
		chip.size = Vector2.ONE * CARRY_CHIP
		if not cell.get_rect().grow(1.0).encloses(Rect2(cell.position + chip.position, chip.size)):
			chip.free()
			break
		var d := chips[i]
		chip.draw.connect(func() -> void: NotebookChip.paint(chip, Rect2(Vector2.ZERO, chip.size), d.build.substr(0, 1) if d.build != "" else "I", d.rarity, false, d.id))
		UiTip.note(chip, "%s\n%s" % [ContentText.t(d, "display_name"), ImplantChipDress.description(d)])
		cell.add_child(chip)
	return y + wide + CARRY_GAP + (CARRY_CHIP + CARRY_GAP if below and not chips.is_empty() else 0.0)

## What is known of `o`, in pen from `y` down as far as the cell has room: weapons with their stars, talents, traits.
func _known(cell: Control, o: BOperativeState, y: float) -> void:
	var parts: Array = [["WEAPONS", _arms(o)], ["TALENTS", Array(o.tal).map(_talent_name)], ["TRAITS", Array(o.traits).map(_talent_name)]]
	if gs.old_raid_out:
		parts = [parts[1]]
	for part: Array in parts:
		var words: Array = part[1]
		if words.is_empty() or part[0] == "TALENTS" and gs.wheel_on():  # the wheel says them
			continue
		var head: Label = NotebookPieces.pen(part[0], MATE_PX, 0.0, NotebookLook.shared().grey_pen)
		var l: Label = NotebookPieces.pen(", ".join(PackedStringArray(words)), MATE_PX, cell.size.x - 12.0)
		l.name = "Known_%s" % part[0]
		if y + head.size.y + l.size.y > cell.size.y:
			head.free()
			l.free()
			return
		head.position = Vector2(8.0, y)
		l.position = Vector2(8.0, y + head.size.y - 2.0)
		cell.add_child(head)
		cell.add_child(l)
		y = l.position.y + l.size.y + 6.0


## Stars in pen, one for each.
static func _stars(count: int) -> String:
	return "★".repeat(maxi(1, count))


## The weapons `o` carries, with their stars where they have more than one.
func _arms(o: BOperativeState) -> Array:
	var out: Array = []
	var stars: Array = o.sst if o.sst is Array else []
	for j in o.starters.size():
		var st: int = int(stars[j]) if j < stars.size() and stars[j] != null else 1
		out.append(_weapon_name(o.starters[j]) + (" " + _stars(st) if st > 1 else ""))
	for kp: Dictionary in o.keep:
		var st2: int = int(kp.get("st", 1))
		out.append(_weapon_name(String(kp["k"])) + (" " + _stars(st2) if st2 > 1 else ""))
	return out


# ------------------------------------------------------------------ one operative's spread

func _spread(o: BOperativeState) -> void:
	var L: Control = _book.left_page
	var R: Control = _book.right_page
	var ph: Control = NotebookPieces.photo(o.cls, o.cs, o.cs.to_upper(), BIG_PHOTO_W, o.id, -_tilt(o.id))
	ph.name = "BigPhoto"
	ph.position = Vector2(PAGE_PAD.x, PAGE_PAD.y + 8.0)
	L.add_child(ph)
	# pen notes beside the photo
	var look: NotebookLook = NotebookLook.shared()
	var y: float = PAGE_PAD.y + 26.0
	var nw: float = L.size.x - NOTES_X - 14.0
	var lines: Array = [_class_name(o.cls).to_upper() + "  " + BHqWhy.tr_fmt("LV%d", [o.lv]),
		health_words(o), where_words(o)]
	var ai: int = 0
	for ln in lines.filter(func(words: String) -> bool: return words != ""):
		var l: Label = NotebookPieces.pen(String(ln), 16, nw)
		l.name = "Note"
		l.position = Vector2(NOTES_X, y)
		L.add_child(l)
		L.add_child(NotebookPieces.arrow(Vector2(NOTES_X - 4.0, y + l.size.y * 0.5), Vector2(NOTES_X - 26.0, y + l.size.y * 0.5 + 8.0), 0.2, o.id + ai))
		ai += 1
		y += l.size.y + 6.0
	# the traits as circled tags
	y += 8.0
	var seed: int = o.id * 31
	for k in ([] if gs.old_raid_out else Array(o.traits)):
		# PNC1 (2.7): a trait is a TAG sticker (the masking-tape strip with the word, as the implant chips' tags), not a written word
		var tw: String = _talent_name(String(k)).to_upper()
		var tag_w: float = Palette.hand().get_string_size(tw, HORIZONTAL_ALIGNMENT_LEFT, -1, TAG_PX).x + TAG_PAD * 2.0
		var strip: Control = ImplantChipDress.tag_strip(tw, Vector2(tag_w, TAG_H), -2.0 + float(seed % 5))
		strip.name = "Tag"
		strip.position = Vector2(NOTES_X + 4.0, y)
		L.add_child(strip)
		L.add_child(ArchiveLookup.tag(_tip_area(Rect2(strip.position, strip.size), _talent_text(String(k))), ArchiveLookup.TRAITS, String(k)))
		y += TAG_H + 6.0
		seed += 1
	if gs.old_raid_out:
		_brings(o, L)
	else:
		_weapons(o, L)
	# AV1 (SV1): the implants this operative carries (they work when it runs the street), one pen line under the weapons
	var carry: String = BCarrierLine.carries(gs, o.id, func(k: String) -> String:
		var d: Resource = gs.K.implants.get(k, null)
		return ContentText.t(d, "display_name") if d != null else k)
	if carry != "":
		var cl: Control = NotebookPieces.post_it(carry, CARRY_POST, 2, _tilt(o.id + 1) * 2.0, WEAPON_LARGE_PX - 4)
		cl.name = "CarriesLine"
		cl.position = CARRY_AT
		L.add_child(cl)
	_deck_and_back(o)
	# the right page: the talent wheel (PTT2b; the implants are not on the operative page, 5A). The prototype keeps its pen circuit.
	if gs.wheel_on():
		_wheel_page(o, R)
	else:
		var circuit := TalentCircuit.new()
		circuit.name = "Circuit"
		circuit.position = CIRCUIT_AT
		circuit.size = CIRCUIT_SIZE
		R.add_child(circuit.setup(circuit_groups(o)))
		circuit.leaf_hovered.connect(func(leaf: Dictionary, r: Rect2) -> void:
			_show_rule(String(leaf["text"]), String(leaf["tip"]), CIRCUIT_AT + r.position + Vector2(r.size.x * 0.2, r.size.y), R))


## The traps `o` brings to a raid, as the cards they are in its hand, on the left page `L`; who brings none has the print of what they do there.
func _brings(o: BOperativeState, L: Control) -> void:
	var head: Label = NotebookPieces.pen("BRINGS TO A RAID", 18)
	head.position = Vector2(PAGE_PAD.x, WEAPONS_Y - 28.0)
	var line: ColorRect = NotebookPieces.highlight(Vector2(head.size.x + 16.0, head.size.y * 0.7), 1, -1.0)
	line.position = head.position + Vector2(-6.0, head.size.y * 0.2)
	L.add_child(line)
	L.add_child(head)
	var at := Vector2(PAGE_PAD.x, WEAPONS_Y + 6.0)
	var brings := (load(RaidBData.CONFIG_PATH) as RaidBData).class_of(o.cls).brings
	if brings.is_empty():
		var job := JobPrint.new(JobPrint.RAID, JobPrint.raid_of(o.cls), Vector2(BRINGS_JOB, BRINGS_JOB * JOB_H), _tilt(o.id + 2) * 0.6)
		job.position = at
		L.add_child(job)
		var word := NotebookPieces.pen(job.word(), NEXT_PX)
		word.position = at + Vector2(job.size.x + 14.0, (job.size.y - word.size.y) * 0.5)
		L.add_child(word)
	for kind: String in brings:
		var titled: Array = RaidBoardView.CARDS.filter(func(q: Array) -> bool: return q[0] == kind)[0]
		var card := RaidBoardCard.new(kind, titled[1], RaidBoardView.LOOK.trap_color(kind))
		card.name = "Brings_" + kind
		card.focus_mode = Control.FOCUS_NONE
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.size = RaidBoardCard.SIZE
		card.scale = Vector2.ONE * BRINGS_GROW
		card.position = at
		card.set_count(1)
		L.add_child(card)
		L.add_child(_tip_area(Rect2(at, card.size * BRINGS_GROW), RaidBoardCard.says(gs, kind)))
		at.x += card.size.x * BRINGS_GROW + 14.0


## The raid weapons of `o` on post-its, on the left page `L`.
func _weapons(o: BOperativeState, L: Control) -> void:
	var wh: Label = NotebookPieces.pen("WEAPONS", 18)
	wh.position = Vector2(PAGE_PAD.x, WEAPONS_Y - 28.0)
	var wsw: ColorRect = NotebookPieces.highlight(Vector2(wh.size.x + 16.0, wh.size.y * 0.7), 1, -1.0)
	wsw.position = wh.position + Vector2(-6.0, wh.size.y * 0.2)
	L.add_child(wsw)
	L.add_child(wh)
	var ws: Array = []
	for k in o.starters:
		ws.append([String(k), 0])
	for kp in o.keep:
		ws.append([String(kp["k"]), int(kp.get("st", 1))])
	var large: bool = ws.size() <= 2
	var post: Vector2 = WEAPON_LARGE if large else WEAPON_POST
	var cols: int = maxi(1, floori((L.size.x - PAGE_PAD.x * 2.0) / (post.x + 6.0)))
	for n in mini(ws.size(), cols * 2):
		var k: String = String(ws[n][0])
		var st: int = int(ws[n][1])
		var text: String = _weapon_name(k).to_upper() + ("\n" + _stars(st) if st > 0 else "")
		var p: Control = NotebookPieces.post_it(text, post, n + 1, _tilt(n + o.id) * 2.0, WEAPON_LARGE_PX if large else 0)
		p.name = "Weapon_%d" % n
		var at := Vector2(PAGE_PAD.x + (n % cols) * (post.x + 6.0), WEAPONS_Y + (n / cols) * (post.y + 8.0))
		p.position = at
		L.add_child(p)
		L.add_child(ArchiveLookup.tag(_tip_area(Rect2(at, post), _weapon_text(k)), ArchiveLookup.WEAPONS, k))


## Where the photo of the person whose spread is open stands on the screen; empty in the crew's list.
func photo_rect() -> Rect2:
	var ph := _book.left_page.get_node_or_null("BigPhoto") as Control if _book != null and is_instance_valid(_book) else null
	return ph.get_global_rect() if ph != null else Rect2()


## PTT2b: the operative's talent sticker wheel on the right page. Stickers are fixed (PK1 / T2: no drag-to-move); a right-click on a sticker opens its ARCHIVE entry.
func _wheel_page(o: BOperativeState, R: Control) -> void:
	var head: Label = NotebookPieces.pen("TALENTS", 20)
	head.name = "WheelHeader"
	head.position = Vector2(PAGE_PAD.x, PAGE_PAD.y)
	var sw: ColorRect = NotebookPieces.highlight(Vector2(head.size.x + 16.0, head.size.y * 0.7), 0, -1.0)
	sw.position = head.position + Vector2(-6.0, head.size.y * 0.2)
	R.add_child(sw)
	R.add_child(head)
	var rec: Dictionary = gs.raid.op_seen(o)
	var wv := TalentWheelView.new()
	wv.name = "Wheel"
	wv.position = Vector2(0.0, WHEEL_TOP)
	wv.size = Vector2(R.size.x, R.size.y - WHEEL_TOP)
	wv.bench_of = func(id: String) -> bool: return gs.cell != null and not gs.cell.bench_of(id).is_empty()
	R.add_child(wv.setup(gs.RK, rec, TalentWheelView.Mode.VIEW))
	if wv.is_w2():
		var pencil := TalentPencil.new(wv, gs.levels.offer(o.id), o.lv, gs.levels.cfg.level_max, level_why(o).is_empty())
		pencil.level_asked.connect(_ask_level.bind(o.id))
		wv.add_child(pencil)
	_level_sticker(o, R)


## LEVEL UP: opens the pick of the level that waits for `o` (BLevels: an offer left from a raid, else one of the cell's pool); grey with the reason.
func _level_sticker(o: BOperativeState, page: Control) -> void:
	var b := BVerb.sticker("LEVEL UP", VerbSticker.Fill.YELLOW, MATE_VERB_PX, 0.0)
	b.name = "LevelSticker"
	var no := level_why(o)
	b.disabled = not no.is_empty()
	b.pressed.connect(pick_asked.emit)
	BVerb.seat(b, Vector2(page.size.x - PAGE_PAD.x - LEVEL.x, PAGE_PAD.y), LEVEL)
	page.add_child(b)
	UiTip.note(b, BHqWhy.text(no))
	if not b.disabled:
		var l := NotebookPieces.pen("%d to give" % maxi(gs.c.levels, o.offers.size()), LEVELS_PX)
		l.name = "LevelsToGive"
		l.position = Vector2(b.position.x - l.size.x - 12.0, PAGE_PAD.y + (LEVEL.y - l.size.y) * 0.5)
		page.add_child(l)


## The sign on the wheel of `id` was pressed: their pages, and the pick of their level over them.
func _ask_level(id: int) -> void:
	if op_id != id:
		op_id = id
		picked.emit(id)
		_rebuild()
	pick_asked.emit()


## Why `o` cannot be given a level now, {}: they can. The port's own aftermath page still takes the offers its raid left.
func level_why(o: BOperativeState) -> Dictionary:
	if gs.c.screen == BCampaignState.SCREEN_AFTER and not o.offers.is_empty():
		return {}
	return gs.levels.why(o.id)


## Lays the level that waits for the open person over the page (TalentPickPanel); `send` gets the move. False when nobody is open or nothing waits.
func open_pick(send: Callable) -> bool:
	var o := gs.c.op(op_id)
	if o == null or not gs.wheel_on() or not level_why(o).is_empty():
		return false
	_show_rule("", "", Vector2.ZERO, _book.left_page)  # no note of this page lies over the pick
	var seen: Dictionary = gs.raid.op_seen(o)
	seen["offers"] = [gs.levels.offer(o.id)]
	TalentPickPanel.open(self, gs.RK, seen, func(id: String) -> bool: return gs.cell != null and not gs.cell.bench_of(id).is_empty(),
			TalentWheel.sheet_full_of(gs.cc), send)
	return true


## The talent circuit's groups for `o`: one hub for the class's own talents, one for the any-class ones the operative has (and the
## ones open to pick now), each leaf {text, tip, taken}. Pure of the view (tests read it).
func circuit_groups(o: BOperativeState) -> Array:
	var own: Array = []
	var any: Array = []
	var offered: Array = []
	if not o.offers.is_empty():
		for off in o.offers[0]:
			offered.append(String(off.get("k", "")))
	var ids: Array = gs.RK.talents.keys()
	IdSort.sort_ids(ids)
	for id in ids:
		var t: BTalentData = gs.RK.talents[id]
		var taken: bool = o.tal.has(String(id))
		# PCW1: a talent with a BENCH entry carries the BENCH tag sticker and its bench line (it works while the operative sits out)
		var bench: String = BHqLook.bench_text(gs.cell.bench_of(String(id)) if gs.cell != null else {})
		var leaf: Dictionary = {"text": ContentText.t(t, "display_name").to_upper(), "tip": TalentW2Text.words(String(id), t) + ("\n" + bench if bench != "" else ""),
			"taken": taken, "bench": bench != ""}
		if t.class_id == o.cls:
			own.append(leaf)
		elif t.class_id == "" and (taken or offered.has(String(id))):
			any.append(leaf)
	own.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return bool(a["taken"]) and not bool(b["taken"]))
	any.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return bool(a["taken"]) and not bool(b["taken"]))
	var out: Array = []
	if not own.is_empty():
		out.append({"name": _class_name(o.cls).to_upper(), "ink": 1, "leaves": own.slice(0, LEAVES_MAX)})
	if not any.is_empty():
		out.append({"name": "ANY CLASS", "ink": 0, "leaves": any.slice(0, LEAVES_MAX)})
	return out


func _deck_and_back(o: BOperativeState) -> void:
	_back_sticker(true)
	if not decks:
		return
	var dk: VerbSticker = BVerb.sticker("Deck", VerbSticker.Fill.YELLOW, 15.0, 0.0)
	dk.name = "DeckSticker"
	BVerb.seat(dk, Vector2(160.0, book_size().y - 52.0), Vector2(140.0, 32.0))
	var oid: int = o.id
	dk.pressed.connect(func() -> void: deck_requested.emit(oid))
	_stage.add_child(dk)


func _back_sticker(in_spread: bool) -> void:
	if on_table:  # the table has one, and it does the same
		return
	var b: VerbSticker = BVerb.sticker("BACK", VerbSticker.Fill.WHITE, 15.0, 0.0)
	b.name = "BackSticker"
	b.set_meta(&"in_spread", in_spread)
	BVerb.seat(b, Vector2(40.0, book_size().y - 52.0), Vector2(100.0, 32.0))
	b.pressed.connect(func() -> void: back())
	_stage.add_child(b)


## A hit area over `r` (in the left page) that lays `tip` on a post-it when the mouse is on it.
func _tip_area(r: Rect2, tip: String) -> Control:
	var c := Control.new()
	c.name = "Tip"
	c.position = r.position
	c.size = r.size
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	c.mouse_entered.connect(func() -> void: _show_rule("", tip, r.position + Vector2(r.size.x * 0.3, r.size.y), _book.left_page))
	return c


## Lays `tip` (under `head` when given) on a post-it near `at` (in the page `host`'s px), kept inside the book.
func _show_rule(head: String, tip: String, at: Vector2, host: Control) -> void:
	if _rule != null:
		_rule.queue_free()
		_rule = null
	if tip == "" or has_node("TalentPickPanel"):
		return
	var text: String = (head + "\n" + tip) if head != "" else tip
	var px: int = NotebookLook.shared().note_px
	var th: float = Palette.hand().get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, RULE_W - RULE_PAD * 2.0, px).y
	var sz := Vector2(RULE_W, th + RULE_PAD * 2.0)
	_rule = NotebookPieces.post_it(text, sz, 0, -2.0, px)
	_rule.name = "RulePostIt"
	var p: Vector2 = at + host.position
	p.x = clampf(p.x, 10.0, book_size().x - sz.x - 10.0)
	p.y = clampf(p.y, 10.0, book_size().y - sz.y - 10.0)
	_rule.position = p
	_rule.z_index = 5
	_stage.add_child(_rule)


func _tilt(k: int) -> float:
	return float(absi(hash(k)) % 2001) / 1000.0 - 1.0


func _class_name(k: String) -> String:
	var d: Resource = gs.K.classes.get(k)
	return ContentText.t(d, "display_name") if d != null else k


func _weapon_name(k: String) -> String:
	var w: BWeaponData = gs.RK.weapons.get(k)
	return ContentText.t(w, "display_name") if w != null else k


func _weapon_text(k: String) -> String:
	var w: BWeaponData = gs.RK.weapons.get(k)
	return ContentText.t(w, "text") if w != null else ""


func _talent_name(k: String) -> String:
	var d: Resource = gs.RK.talents.get(k)
	if d == null:
		d = gs.RK.traits.get(k)
	return ContentText.t(d, "display_name") if d != null else TalentW2Text.name_of(k)  # what is learned of another class stands only on the wheel


func _talent_text(k: String) -> String:
	var d: Resource = gs.RK.talents.get(k)
	if d != null:
		return TalentW2Text.words(k, d)
	d = gs.RK.traits.get(k)
	return ContentText.t(d, "text") if d != null else String(TalentWheel2.row(k).get("text_netrun", ""))
