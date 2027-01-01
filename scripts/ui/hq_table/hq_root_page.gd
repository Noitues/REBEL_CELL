class_name HqRootPage
extends HqTablePage
## /root open on the table of HQ: the wheel with REPAIR under it on the left; on the right the doctrines on offer, torn pieces of the wheel, or, when
## none waits, what those on the wheel do. A piece is picked up, then a free place on the wheel pressed.

## See HqTable.picked.
signal picked(n: int, wedge: int, from: Vector2, radius: float)

const LOOK := HqTable.LOOK

var wheel := HqWheel.new()
## The offers as they lie on the page, each with its number in the campaign's offer.
var pieces: Dictionary = {}
## The offer that is picked up, -1 for none.
var held := -1:
	set(n):
		held = n
		wheel.brush = Palette.CLEAR if n < 0 else LOOK.paint_glow.get(_paint(gs.c.doc_offer[n]), Palette.CLEAR)
var repair: VerbSticker
var _right := Control.new()
var _left := Control.new()


func lay() -> void:
	book = NotebookBook.new(0.0, true)
	book.position = ((LOOK.area - book.size) * 0.5).floor()
	add_child(book)
	book.left_page.add_child(_left)
	book.right_page.add_child(_right)
	var page := book.left_page.size
	var r := page.x * LOOK.open_wheel
	wheel.size = Vector2(r, r) * 2.0
	wheel.position = Vector2(page.x * 0.5, page.y * LOOK.open_wheel_down) - Vector2(r, r)
	wheel.pickable = true
	wheel.on_paper = true
	wheel.wedge_pressed.connect(_on_wedge)
	wheel.pointed.connect(_tell)
	book.left_page.add_child(wheel)
	again()


func again() -> void:
	var c := gs.c
	wheel.show_state(c.doc, c.root_dmg, c.doc_combos, c.hq_max)
	if held >= c.doc_offer.size():
		held = -1
	if not c.root_dmg.has(wheel.aim) or not _can_aim():
		wheel.aim = -1
	for of: Control in [_left, _right]:
		for n in of.get_children():
			BView.bury(n)
	pieces.clear()
	_repair_row()
	if c.doc_offer.is_empty():
		_ours()
	else:
		_offers()


## The order the offers lie in: two of one colour never side by side when another order avoids it.
static func apart(ids: PackedStringArray) -> Array[int]:
	var out: Array[int] = []
	var left := range(ids.size())
	while not left.is_empty():
		var next: int = left[0]
		for i: int in left:
			if out.is_empty():
				# the colour that comes twice goes first
				if _twice(ids, i) and not _twice(ids, next):
					next = i
			elif _paint(ids[i]) != _paint(ids[out[-1]]):
				next = i
				break
		out.append(next)
		left.erase(next)
	return out


static func _paint(id: String) -> String:
	return String(LOOK.paint_of.get(HqStickerKit.motif_key(id), id))


static func _twice(ids: PackedStringArray, i: int) -> bool:
	for j in ids.size():
		if j != i and _paint(ids[j]) == _paint(ids[i]):
			return true
	return false


## Whether the player may say which wedge is mended.
func _can_aim() -> bool:
	return gs.c.mend_q > 0 or gs.cell.aim_on()


## REPAIR and its price; while a MENDER's repair waits it costs nothing and is the only one offered.
func _repair_row() -> void:
	var free := gs.c.mend_q > 0 and not gs.c.root_dmg.is_empty()
	var aim := str(wheel.aim) if wheel.aim >= 0 else ""
	var why := {} if free else gs.ws_why("repair", aim)
	repair = BVerb.sticker("MEND" if free else "REPAIR", VerbSticker.Fill.PINK, LOOK.open_repair_px, 0.0)
	repair.name = "Repair"
	var page := book.left_page.size
	BVerb.seat(repair, Vector2(page.x * 0.5, page.y * LOOK.open_repair_down) - LOOK.open_repair * 0.5, LOOK.open_repair)
	repair.disabled = not why.is_empty()
	UiTip.note(repair, "" if why.is_empty() else BHqWhy.text(why))
	var move := "ws:repair" if aim == "" else "ws:repair:" + aim
	if free:
		move = "mend:%d" % (wheel.aim if wheel.aim >= 0 else gs.c.root_dmg[0])
	repair.set_meta(&"move", move)
	repair.pressed.connect(intent.emit.bind(move))
	_left.add_child(repair)
	if not why.is_empty():
		var said := NotebookPieces.pen(BHqWhy.text(why), LOOK.rule_px, 0.0, NotebookLook.shared().grey_pen)
		said.name = "Why"
		said.position = Vector2((page.x - said.size.x) * 0.5, repair.position.y + repair.size.y)
		_left.add_child(said)
	if gs.c.root_dmg.is_empty():
		return  # nothing to pay for
	BCostPen.attach(_left, BCostPen.credit_text(0 if free else gs.ws_cost("repair")), repair.position + repair.size * 0.5 + LOOK.price_from, 0.0, GreasePencilMark.Ink.CREDIT)


func _offers() -> void:
	_head("PICK A DOCTRINE")
	var row := 0
	for n in apart(gs.c.doc_offer):
		var id := gs.c.doc_offer[n]
		var p := HqPiece.new(id, LOOK.piece, true)
		p.name = "Offer%d" % n
		p.pressed.connect(_take.bind(n))
		pieces[n] = p
		_row(p, id, row, LOOK.row_offer, "")
		row += 1
	if held >= 0:
		(pieces[held] as HqPiece).take(true)


func _ours() -> void:
	_head("%d OF %d PICKED" % [gs.c.doc.size(), gs.cell.slots()])  # the word DOCTRINE stands in the wheel
	if gs.c.doc.is_empty():
		var none := NotebookPieces.pen("None yet", LOOK.name_px)
		none.position = LOOK.rows_at
		_right.add_child(none)
	var top := _next()
	var high := clampf((top - LOOK.rows_at.y - LOOK.sketch_gap * 2.0 - LOOK.sketch.y) / maxf(1.0, gs.c.doc.size()), LOOK.row_ours, LOOK.row_ours_most)
	_sketches(LOOK.rows_at.y + maxf(high * gs.c.doc.size(), LOOK.next_row) + LOOK.sketch_gap, top - LOOK.sketch_gap)
	var row := 0
	for w in wheel.wedge_of:
		if gs.c.doc.has(w):
			_row(HqPiece.new(String(gs.c.doc[w]), Vector2.ONE * high * LOOK.piece_ours, false), String(gs.c.doc[w]), row, high,
					"OFF UNTIL MENDED" if gs.c.root_dmg.has(w) else "")
			row += 1


## What the cell still has to do for another doctrine, at the foot of the page; where it starts.
func _next() -> float:
	var open: Array[String] = []
	for m in gs.cell.cfg.milestones:
		if not gs.c.doc_ms.has(m):
			open.append(_deed(m))
	var y := book.right_page.size.y - LOOK.next_foot - (ceilf(open.size() / 2.0) + 1.0) * LOOK.next_row
	if open.is_empty() or gs.c.doc.size() >= gs.cell.cfg.slots_max:
		return book.right_page.size.y - LOOK.next_foot
	open.push_front("ANOTHER ONE FOR")
	for i in open.size():
		var l := NotebookPieces.pen(open[i], LOOK.next_px, 0.0, NotebookLook.shared().grey_pen if i == 0 else Palette.NO_TINT)
		l.name = "Next%d" % i
		l.position = Vector2(LOOK.rows_at.x, y)
		if i > 0:  # two beside each other
			@warning_ignore("integer_division")
			l.position += Vector2((i - 1) % 2 * (book.right_page.size.x - LOOK.rows_at.x) * 0.5, ((i - 1) / 2 + 1) * LOOK.next_row)
		_right.add_child(l)
	return y


## The doctrines the cell does not have, small in pencil from `y` down to `foot`: what else there is to win.
func _sketches(y: float, foot: float) -> void:
	var ids: Array[String] = []
	for id: String in BCellDoctrine.docs():
		if gs.cell.offered(id) and not gs.c.doc.values().has(id):
			ids.append(id)
	IdSort.sort_ids(ids)
	var wide := book.right_page.size.x - LOOK.rows_at.x * 2.0
	var across := floori(wide / LOOK.sketch.x)
	var down := floori((foot - y) / LOOK.sketch.y)
	if down < 1 or ids.is_empty():
		return
	down = mini(down, ceili(ids.size() / float(across)))
	var high := minf((foot - y) / down, LOOK.sketch_most)
	var sign := high - (LOOK.sketch.y - LOOK.sketch_sign)
	var grey := NotebookLook.shared().grey_pen
	for i in mini(ids.size(), across * down):
		var d := BCellDoctrine.doc_of(ids[i])
		var s := Control.new()
		s.name = "Sketch_" + HqStickerKit.motif_key(ids[i])
		s.size = Vector2(LOOK.sketch.x, high)
		@warning_ignore("integer_division")
		s.position = Vector2(LOOK.rows_at.x + (i % across) * wide / across, y + (i / across) * high)
		UiTip.note(s, "%s\n%s" % [d.display_name, gs.cell.text_of(d)])
		var word := NotebookPieces.pen(d.display_name, LOOK.sketch_px, 0.0, grey)
		word.position = Vector2((s.size.x - word.size.x) * 0.5, sign + 4.0)
		s.add_child(word)
		var mark := Rect2((s.size.x - sign) * 0.5, 0, sign, sign)
		s.draw.connect(func() -> void: DoctrineStencil.paint(s, HqStickerKit.motif_key(String(d.id)), mark, Color(grey, LOOK.sketch_ink)))
		_right.add_child(s)


## Milestone `m` ("kind:n", BCellConfigData) in words, with how far the cell is.
func _deed(m: String) -> String:
	var n := int(m.get_slice(":", 1))
	match m.get_slice(":", 0):
		BCellConfigData.MS_TIER:
			return "a site of tier %d" % n
		BCellConfigData.MS_HELD:
			return _so_far("a raid held off", "%d raids held off", gs.c.doc_held, n)
		BCellConfigData.MS_HACK:
			return _so_far("a hack brought home", "%d hacks brought home", gs.c.hacks.size(), n)
		_:
			return _so_far("a netrun won", "%d netruns won", gs.c.doc_runs, n)


static func _so_far(one: String, many: String, done: int, n: int) -> String:
	return one if n == 1 else (many % n) + "  %d/%d" % [done, n]


## One doctrine: its piece, its name and what it does.
func _row(p: HqPiece, id: String, row: int, high: float, state: String) -> void:
	var d := BCellDoctrine.doc_of(id)
	p.position = LOOK.rows_at + Vector2(0, row * high)
	p.rotation_degrees = LOOK.piece_turns[row % LOOK.piece_turns.size()]
	_right.add_child(p)
	var x := p.position.x + p.size.x + LOOK.words_gap
	var wide := book.right_page.size.x - x - LOOK.words_gap
	var called := NotebookPieces.pen(d.display_name, LOOK.name_px, wide)
	var says := gs.cell.text_of(d) if state == "" else state
	var rule := NotebookPieces.pen(says, LOOK.rule_px, _even(says, LOOK.rule_px, wide))
	called.position = Vector2(x, p.position.y + maxf(0.0, (p.size.y - called.size.y - rule.size.y) * 0.5))
	rule.position = called.position + Vector2(0, called.size.y)
	_right.add_child(called)
	_right.add_child(rule)
	if p.fx != null:
		_right.add_child(_press_on(p, Rect2(called.position, Vector2(wide, called.size.y + rule.size.y))))


## The words beside a piece are pressed like the piece itself.
func _press_on(p: HqPiece, at: Rect2) -> Control:
	var out := Control.new()
	out.name = "Words" + p.name
	out.position = at.position
	out.size = at.size
	out.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	out.gui_input.connect(p.take_press)
	return out


## The narrowest width, `wide` at most, at which `words` take no more lines than there: so the last line is never one word alone.
static func _even(words: String, px: int, wide: float) -> float:
	var f := Palette.hand()
	var high := f.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, wide, px).y
	if high <= f.get_height(px) * 1.5:
		return wide
	var w := wide
	while w > wide * 0.5 and f.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, w - 6.0, px).y <= high:
		w -= 6.0
	return w


func _head(words: String) -> void:
	var head := NotebookPieces.pen(words, LOOK.head_px)
	head.name = "Header"
	head.position = LOOK.head_at
	var line := NotebookPieces.highlight(Vector2(head.size.x + 24.0, head.size.y * 0.8), 0, -1.2)
	line.position = head.position + Vector2(-8.0, head.size.y * 0.15)
	_right.add_child(line)
	_right.add_child(head)


func _take(n: int) -> void:
	if held >= 0:
		(pieces[held] as HqPiece).take(false)
	held = -1 if held == n else n
	if held >= 0:
		(pieces[held] as HqPiece).take(true)


func _on_wedge(w: int) -> void:
	if held >= 0 and not gs.c.doc.has(w):
		var move := "pick:%d@%d" % [held, w]
		if gs.cell.why(move).is_empty():
			var p := pieces[held] as HqPiece
			picked.emit(held, w, p.get_global_transform() * (p.size * 0.5), minf(p.size.x, p.size.y) * 0.5)
		held = -1
		intent.emit("doc:" + move)
	elif gs.c.root_dmg.has(w) and _can_aim():
		wheel.aim = -1 if wheel.aim == w else w
		again()


## The pointer on a wedge says what lies there.
func _tell(w: int) -> void:
	var d := BCellDoctrine.doc_of(String(gs.c.doc.get(w, "")))
	wheel.tooltip_text = "" if d == null else "%s\n%s" % [d.display_name, gs.cell.text_of(d)]
