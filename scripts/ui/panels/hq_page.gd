class_name HqPage
extends PanelSheet
## HQ: what is ours. On the inside of the cover the wheel /root, the health of the HQ, and below it their boss's paper, taped in. The right
## page has our places, or, on its second leaf, what we have for the raid: what can be laid and where it comes from, what we carry, the
## combos landed. A choice that waits takes the right page.

const OURS := 0
const RAID := 1
const WHEEL_AT := Vector2(356, 292)
const WHEEL_R := 184.0
const BOSS := Rect2(102, 554, 508, 136)
const BOSS_PX := 17
const BOSS_LINE := 27.0
const BOSS_COLUMNS := 2
const BAR := Vector2(7, 5)
const TILT := 0.8
## How strong the offers stay while one hangs at the pointer, and what is left of the taken one.
const OFFER_REST := 0.6
const OFFER_GONE := 0.25
const HEAT_AT := Vector2(1040, 104)
const HEAT_W := 140.0
const PLACES_AT := Vector2(694, 134)
const PLACE_STEP := Vector2(252, 184)
const PLACE_R := 36.0
const PLACE_NOTE := Vector2(240, 118)
## With more than three rows the sticker lies on the note's left end.
const TIGHT_NOTE := Vector2(240, 84)
const TIGHT_R := 26.0
const TRAP_AT := Vector2(694, 138)
const TRAP_STEP := 83.0
const TRAP_SCALE := 0.88
const CARRY_AT := Vector2(694, 326)
const CARRY_STEP := Vector2(252, 62)
const COMBO_AT := Vector2(694, 494)
const COMBO_SCALE := 0.4
const COMBO_STEP := Vector2(84, 60)
## Where an upgrade that waits will lie while the choice has the page.
const OPEN_AT := Vector2(1050, 98)

var wheel: RootWheel = null
var hand: StickerHand = null
var _row: Array[PanelOffer] = []


func _names() -> Array[String]:
	var out: Array[String] = [TextDb.mark("OURS")]
	if facts.upgrade_open or not facts.traps.is_empty() or not facts.carried.is_empty() or facts.book != null:
		out.append(TextDb.mark("FOR THE RAID"))
	return out


func _opens_at() -> int:
	if start == &"upgrade":
		return RAID
	if start == &"root":
		return OURS
	return RAID if mode == &"raid" else OURS


func _cover_inside() -> bool:
	return true


func _build() -> void:
	hand = null
	_row = []
	_the_wheel()
	_boss()
	if leaf == RAID:
		_for_the_raid()
	else:
		_ours()


# --- the cover ---------------------------------------------------------------------------------

func _the_wheel() -> void:
	wheel = RootWheel.new(facts.health, facts.wedges, WHEEL_R)
	wheel.position = WHEEL_AT - wheel.size * 0.5
	wheel.open = facts.root_open
	first.add_child(wheel)
	for i in facts.wedges.size():
		var q: Dictionary = facts.wedges[i]["sticker"]
		if q.is_empty():
			continue
		var r := wheel.sticker_r()
		var spot := wheel.position + wheel.sticker_at(i)
		var t := target(Rect2(spot - Vector2(r, r), Vector2(r, r) * 2.0), q, first, Callable(), _lift.bind(q, i) if facts.may_move else Callable())
		if facts.may_move:
			_peels(t, r)


## A sticker that can be taken: a corner comes off under the pointer.
func _peels(t: Control, r: float) -> void:
	t.draw.connect(func() -> void:
		if t.get_meta("over", false):
			NotebookKit.peel(t, Vector2(r * 1.75, r * 0.25), r * 0.5, Vector2(1, -1).normalized()))
	for on: bool in [true, false]:
		(t.mouse_entered if on else t.mouse_exited).connect(func() -> void:
			t.set_meta("over", on)
			t.queue_redraw())


# --- ours --------------------------------------------------------------------------------------

func _ours() -> void:
	if offers(&"root", Vector2.ZERO):
		return
	title(tr("Our places"), TITLE_AT)
	_paint.append(_heat)
	var rows := ceili(facts.places.size() / 2.0)
	for i in facts.places.size():
		@warning_ignore("integer_division")
		_place(facts.places[i], i, PLACES_AT + Vector2(i % 2 * PLACE_STEP.x, i / 2 * minf(PLACE_STEP.y, PLACE_STEP.y * 3.0 / maxi(1, rows))), rows > 3)
	if facts.places.is_empty():
		_paint.append(func() -> void: NotebookKit.pen(rest, tr("No place is ours yet"), PLACES_AT + Vector2(0, 40), 22))


# --- a sticker in the hand -----------------------------------------------------------------------

func _on_offer(o: PanelOffer, row: Array[PanelOffer], into: Vector2) -> void:
	if facts.choice["of"] != &"root":
		super(o, row, into)
		return
	_row = row
	_lift(o.thing, -1)
	for other in row:
		other.modulate.a = OFFER_REST
	o.modulate.a = OFFER_GONE


func _lift(thing: Dictionary, from: int) -> void:
	_put_back()
	lens.drop()
	hand = StickerHand.new(thing, from, get_local_mouse_position(), wheel.sticker_r())
	add_child(hand)
	wheel.calling = true
	wheel.lifted = from


func _put_back() -> void:
	if hand == null:
		return
	hand.queue_free()
	hand = null
	wheel.calling = false
	wheel.lifted = -1
	for o in _row:
		o.modulate.a = 1.0


## Puts what is in the hand on wedge `i`: an offer on a free one, a sticker of the wheel on any other.
func put_on(i: int) -> void:
	var from := hand.from
	if i < 0 or i == from or (from < 0 and not (facts.wedges[i]["sticker"] as Dictionary).is_empty()):
		return
	var id := String(hand.thing["sign"]["id"])
	_put_back()
	if from < 0:
		picked.emit(&"root", i, id)
	else:
		moved.emit(from, i)


func ends(event: InputEvent) -> bool:
	if hand == null:
		return super(event)
	if event is InputEventMouseMotion:
		hand.at = (event as InputEventMouseMotion).position
		return true
	var b := event as InputEventMouseButton
	if b == null:
		if event.is_action_pressed(&"open_settings") or event.is_action_pressed(&"ui_cancel"):
			_put_back()
			return true
		return false
	hand.at = b.position
	var i := wheel.wedge_at(b.position - wheel.global_position)
	if b.button_index == MOUSE_BUTTON_RIGHT and b.pressed:
		_put_back()
	elif b.button_index != MOUSE_BUTTON_LEFT:
		return true
	elif i >= 0:
		put_on(i)
	elif b.pressed:
		_put_back()  # beside the wheel; another card is taken with the same press
		return false if _over_offer(b.position) else true
	return true


func _over_offer(at: Vector2) -> bool:
	return _row.any(func(o: PanelOffer) -> bool: return o.get_global_rect().has_point(at))


## What their boss can do, on their own paper; what it has lost for good is redacted.
func _boss() -> void:
	if facts.powers.is_empty():
		return
	var gone := facts.powers.filter(func(q: Dictionary) -> bool: return q["gone"]).size()
	var turn := deg_to_rad(TILT)
	_paint_first.append(func() -> void:
		first.draw_set_transform(BOSS.get_center(), turn)
		var b := Rect2(-BOSS.size * 0.5, BOSS.size)
		first.draw_rect(Rect2(b.position + Vector2(4, 6), b.size), Palette.SHADOW)
		first.draw_rect(b, NotebookKit.look.printed)
		PanelKit.say(first, tr("Their boss has lost %d of %d") % [gone, facts.powers.size()], b.position + Vector2(18, 28), BOSS_PX, Palette.INK, 0.0, Palette.mono())
		first.draw_line(b.position + Vector2(16, 37), b.position + Vector2(b.size.x - 16, 37), Palette.INK, 1.5)
		first.draw_set_transform(Vector2.ZERO))
	for i in facts.powers.size():
		var q := facts.powers[i]
		@warning_ignore("integer_division")
		var at := BOSS.position + Vector2(18 + i % BOSS_COLUMNS * (BOSS.size.x - 26) / BOSS_COLUMNS, 62 + i / BOSS_COLUMNS * BOSS_LINE)
		var words := tr(String(q["name"])).to_upper()
		var room := (BOSS.size.x - 44) / BOSS_COLUMNS
		var px := BOSS_PX
		while px > 11 and Palette.mono().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
			px -= 1
		var w := Palette.mono().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		_paint_first.append(func() -> void:
			PanelKit.say(first, words, at, px, Palette.INK, 0.0, Palette.mono())
			if q["gone"]:
				first.draw_rect(Rect2(at - Vector2(BAR.x, px * 0.86), Vector2(w + BAR.x * 2.0, px + BAR.y)), Palette.INK))
		target(Rect2(at - Vector2(4, px), Vector2(w + 8, px + 8)), q, first)
	_paint_first.append(func() -> void:
		NotebookKit.tape(first, BOSS.position + Vector2(8, 4), -38.0)
		NotebookKit.tape(first, Vector2(BOSS.end.x - 8, BOSS.position.y + 8), 36.0))


func _place(q: Dictionary, n: int, at: Vector2, tight: bool) -> void:
	var r := TIGHT_R if tight else PLACE_R
	var c := at + (Vector2(r + 2, TIGHT_NOTE.y * 0.5 + 4) if tight else Vector2(54, r + 2))
	var paper := Rect2(at + (Vector2(6, 4) if tight else Vector2(4, r + 18)), TIGHT_NOTE if tight else PLACE_NOTE)
	_paint.append(func() -> void:
		var says := tr("Broken") if q["down"] else tr(PanelKit.first_line(String(q["says"])))
		NotebookKit.note(rest, paper, n + int(n / 2.0), [-1.2, 1.4, 0.9, -1.1][n % 4], tr(String(q["name"])).to_upper(), says, Vector2(r * 2.0 + 6, 24) if tight else Vector2(12, 41))
		PanelKit.sign(rest, q["sign"], c, r, not q["down"])
		if q["count"] > 1:
			NotebookKit.pen(rest, "x%d" % q["count"], c + (Vector2(-4, r + 12) if tight else Vector2(r + 10, 8)), 18 if tight else 26))
	var more := q.duplicate()
	if not (q["names"] as Array).is_empty():
		more["says"] = "%s\n%s" % [", ".join(q["names"]), tr(String(q["says"]))]
	target(Rect2(at, Vector2(PLACE_NOTE.x + 6, paper.end.y - at.y)), more)
	var here := 0
	for id: StringName in q["who"]:
		for who in facts.people:
			if who["id"] == id:
				_who(who, Vector2(paper.end.x - 18 - here * 32, paper.position.y + 2))
				here += 1


## Who is there: the person's sign at the edge of the place's note, the name on asking.
func _who(who: Dictionary, at: Vector2) -> void:
	_paint.append(func() -> void: PanelKit.sign(rest, who["sign"], at, 15))
	target(Rect2(at - Vector2(15, 15), Vector2(30, 30)), {"sign": who["sign"], "name": who["name"], "says": who["job"]})


## The Heat as a pen line with its marks; the next raid's is named.
func _heat() -> void:
	var most := float(maxi(1, facts.heat_most))
	var look := NotebookKit.look
	NotebookKit.pen(rest, tr("HEAT %d") % facts.heat, HEAT_AT + Vector2(-14, 8), 22, look.pen_red, 1.0)
	rest.draw_line(HEAT_AT + Vector2(0, 1), HEAT_AT + Vector2(HEAT_W, 1), look.pen, 2.0)
	rest.draw_line(HEAT_AT, HEAT_AT + Vector2(HEAT_W * minf(1.0, facts.heat / most), 0), Palette.HEAT_FLAGGED, 10.0)
	var named := false
	for m in facts.heat_marks:
		var x := HEAT_AT.x + HEAT_W * m / most
		rest.draw_line(Vector2(x, HEAT_AT.y - 10), Vector2(x, HEAT_AT.y + 11), look.pen, 2.5)
		if m > facts.heat and not named:
			named = true
			NotebookKit.pen(rest, tr("RAID %d") % m, Vector2(minf(x, HEAT_AT.x + HEAT_W - 24), HEAT_AT.y - 15), 15, look.pen, 0.5)


# --- for the raid ------------------------------------------------------------------------------

func _for_the_raid() -> void:
	if facts.upgrade_open:
		if offers(&"upgrade", OPEN_AT):
			for i in facts.carried.size():
				_carried_small(facts.carried[i], OPEN_AT - Vector2((facts.carried.size() - i) * 46.0, 0))
			_paint.append(func() -> void: ChoiceMark.round_slot(rest, OPEN_AT, 19.0))
			return
	title(tr("Left for this raid") if mode == &"raid" else tr("What we can lay"), TITLE_AT)
	if facts.traps.is_empty():
		_paint.append(func() -> void: NotebookKit.pen(rest, tr("NOTHING YET"), TRAP_AT + Vector2(0, 40), 22))
	var step := minf(TRAP_STEP, 500.0 / maxi(1, facts.traps.size()))
	var any_from := false
	for i in facts.traps.size():
		any_from = _trap(facts.traps[i], TRAP_AT.x + i * step, step) or any_from
	if any_from:
		_paint.append(func() -> void: NotebookKit.pen(rest, tr("from"), Vector2(TRAP_AT.x - 8, TRAP_AT.y + 146), 15, NotebookKit.look.pen, 1.0))
	if not facts.carried.is_empty() or facts.upgrade_open:
		title(tr("What we carry"), CARRY_AT, null, 24)
	for i in facts.carried.size():
		@warning_ignore("integer_division")
		_upgrade(facts.carried[i], CARRY_AT + Vector2(i % 2 * CARRY_STEP.x, 18 + i / 2 * CARRY_STEP.y))
	if facts.upgrade_open:
		var n := facts.carried.size()
		@warning_ignore("integer_division")
		var at := CARRY_AT + Vector2(n % 2 * CARRY_STEP.x + 26, 44 + n / 2 * CARRY_STEP.y)
		_paint.append(func() -> void: ChoiceMark.round_slot(rest, at, 24.0))
	if facts.book != null:
		_combos()


func _trap(q: Dictionary, x: float, step: float) -> bool:
	var id := String(q["sign"]["id"])
	var left := int(q["left"])
	var mid := x + RaidBoardCard.SIZE.x * TRAP_SCALE * 0.5
	var card_like: bool = q["sign"]["of"] == "trap"
	if card_like:
		var card := RaidBoardCard.new(id, String(q["name"]), PanelKit.tone(q["sign"]))
		card.mouse_filter = MOUSE_FILTER_IGNORE
		card.focus_mode = FOCUS_NONE
		card.pivot_offset = Vector2.ZERO
		card.scale = Vector2.ONE * TRAP_SCALE
		card.position = Vector2(x, TRAP_AT.y)
		rest.add_child(card)
		card.set_count(left)
	_paint.append(func() -> void:
		if not card_like:
			PanelKit.sign(rest, q["sign"], Vector2(mid, TRAP_AT.y + 34), 30, left > 0)
			NotebookKit.pen_fit(rest, tr(String(q["name"])), Vector2(mid, TRAP_AT.y + 80), step - 6.0, 15, NotebookKit.look.pen, 0.5)
		NotebookKit.pen(rest, str(left), Vector2(mid, TRAP_AT.y + 114), 30, NotebookKit.look.pen if left > 0 else Palette.PAPER_INK_SOFT, 0.5))
	target(Rect2(x, TRAP_AT.y, minf(step, RaidBoardCard.SIZE.x * TRAP_SCALE), 118), q)
	var from: Array = q["from"]
	for n in from.size():
		var at := Vector2(mid + (n - (from.size() - 1) * 0.5) * 25.0, TRAP_AT.y + 139)
		_paint.append(func() -> void: PanelKit.sign(rest, from[n]["sign"], at, 12))
		target(Rect2(at - Vector2(12, 12), Vector2(24, 24)), from[n])
	return not from.is_empty()


func _combos() -> void:
	title("%s %d / %d" % [tr("Combos we landed"), facts.combos.size(), facts.book.combos.size()], COMBO_AT, null, 24)
	var all := facts.book.combos
	for i in all.size():
		var q: Dictionary = all[i]
		@warning_ignore("integer_division")
		var r := Rect2(COMBO_AT + Vector2(i % 6 * COMBO_STEP.x, 22 + i / 6 * (COMBO_STEP.y + 26)), RaidComboSticker.SIZE * COMBO_SCALE)
		if not facts.combos.has(String(q["id"])):
			_paint.append(_blank.bind(r))
			continue
		var s := _combo(q["id"], COMBO_SCALE)
		s.position = r.position
		rest.add_child(s)
		var ups := facts.carried.map(func(u: Dictionary) -> Dictionary: return {"id": u["sign"]["id"], "rank": u["rank"]})
		target(r, {"sign": {}, "name": q["name"], "says": facts.book.combo_words(q["id"], ups)}, null, _combo.bind(q["id"], 1.45))


## The place of a combo nobody has landed.
func _blank(r: Rect2) -> void:
	var c := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for i in 4:
		rest.draw_dashed_line(c[i], c[(i + 1) % 4], NotebookKit.look.pen, 1.5, 5.0)


func _combo(id: String, s: float) -> Control:
	var c := RaidComboSticker.new(PanelKit.LOOK, facts.book, id)
	c.pivot_offset = Vector2.ZERO
	c.scale = Vector2.ONE * s
	c.mouse_filter = MOUSE_FILTER_IGNORE
	return c


func _upgrade_sticker(q: Dictionary, at: Vector2, s: float) -> void:
	var u := RaidUpgradeSticker.new(PanelKit.LOOK, facts.book, q["sign"]["id"], int(q["rank"]))
	u.mouse_filter = MOUSE_FILTER_IGNORE
	u.focus_mode = FOCUS_NONE
	u.scale = Vector2.ONE * s
	u.position = at
	rest.add_child(u)


func _told(q: Dictionary) -> Dictionary:
	return {"sign": q["sign"], "name": "%s %d" % [tr(String(q["name"])), int(q["rank"])], "says": facts.known_words(tr(String(q["says"])))}


func _upgrade(q: Dictionary, at: Vector2) -> void:
	_upgrade_sticker(q, at, 0.96)
	_paint.append(func() -> void: NotebookKit.pen_fit(rest, "%s %d" % [tr(String(q["name"])), int(q["rank"])], at + Vector2(62, 34), CARRY_STEP.x - 70.0, 20))
	target(Rect2(at, CARRY_STEP - Vector2(8, 6)), _told(q))


func _carried_small(q: Dictionary, at: Vector2) -> void:
	_upgrade_sticker(q, at - Vector2(19, 19), 0.7)
	target(Rect2(at - Vector2(19, 19), Vector2(38, 38)), _told(q))
