class_name HqPage
extends PanelSheet
## HQ: what is ours. Its picture is the wheel /root, the health of the HQ; the places are stickers beside it. The second leaf is what we
## have for the raid: what can be laid and where it comes from, the combos landed, the upgrades carried.

const OURS := 0
const RAID := 1
const WHEEL_AT := Vector2(68, 106)
const WHEEL_R := 210.0
const BOSS_AT := Vector2(278, 584)
const BOSS_W := 460.0
const BOSS_PX := 18
const BOSS_LINE := 34.0
const BOSS_GAP := 26.0
## The red slash, a share of the pencil's width.
const SLASH_W := 0.6
## How strong the offers stay while one hangs at the pointer, and what is left of the taken one.
const OFFER_REST := 0.6
const OFFER_GONE := 0.25
const HEAT_AT := Vector2(600, 112)
const HEAT_W := 610.0
const PLACES_AT := Vector2(600, 196)
const PLACE := Vector2(322, 146)
const PLACE_R := 46.0
const TRAP_AT := Vector2(72, 166)
const TRAP_STEP := 130.0
const COMBO_AT := Vector2(66, 446)
const COMBO_SCALE := 0.55
const UP_AT := Vector2(868, 112)
const UP_STEP := 132.0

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


func _build() -> void:
	hand = null
	_row = []
	if leaf == RAID:
		_for_the_raid()
	else:
		_ours()


# --- ours --------------------------------------------------------------------------------------

func _ours() -> void:
	wheel = RootWheel.new(facts.health, facts.wedges, WHEEL_R)
	wheel.position = WHEEL_AT
	wheel.open = facts.root_open
	first.add_child(wheel)
	for i in facts.wedges.size():
		var q: Dictionary = facts.wedges[i]["sticker"]
		if q.is_empty():
			continue
		var r := wheel.sticker_r()
		target(Rect2(WHEEL_AT + wheel.sticker_at(i) - Vector2(r, r), Vector2(r, r) * 2.0), q, first, Callable(), _lift.bind(q, i) if facts.may_move else Callable())
	_boss()
	_paint.append(_heat)
	if offers(&"root", PLACES_AT + Vector2(0, 56), Vector2.ZERO):
		return
	for i in facts.places.size():
		@warning_ignore("integer_division")
		_place(facts.places[i], PLACES_AT + Vector2(i % 2, i / 2) * PLACE)
	if facts.places.is_empty():
		pencil(tr("No place is ours yet"), PLACES_AT + Vector2(0, 20))


# --- a sticker in the hand -----------------------------------------------------------------------

func _on_offer(o: PanelOffer, row: Array[PanelOffer], into: Vector2) -> void:
	if facts.choice["of"] != &"root":
		super(o, row, into)
		return
	_row = row
	_lift(o.thing, -1)
	for other in row:
		other.modulate = Color(1, 1, 1, OFFER_REST)
	o.modulate = Color(1, 1, 1, OFFER_GONE)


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
		o.modulate = Color.WHITE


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


## What their boss can do, struck through where it has lost it for good.
func _boss() -> void:
	if facts.powers.is_empty():
		return
	var gone := facts.powers.filter(func(q: Dictionary) -> bool: return q["gone"]).size()
	_paint.append(func() -> void: PanelKit.say(rest, tr("Their boss has lost %d of %d") % [gone, facts.powers.size()], BOSS_AT, 22, Palette.TEXT_HI, 0.5))
	var rows: Array = [[]]
	var x := 0.0
	for q in facts.powers:
		var w := Palette.display().get_string_size(tr(String(q["name"])).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, BOSS_PX).x
		if x + w > BOSS_W and x > 0.0:
			rows.append([])
			x = 0.0
		rows[-1].append([q, w])
		x += w + BOSS_GAP
	for k in rows.size():
		var wide: float = rows[k].reduce(func(sum: float, e: Array) -> float: return sum + e[1] + BOSS_GAP, -BOSS_GAP)
		var at := BOSS_AT + Vector2(-wide * 0.5, 34.0 + k * BOSS_LINE)
		for e: Array in rows[k]:
			var q: Dictionary = e[0]
			var foot := at
			var r := Rect2(foot - Vector2(0, BOSS_PX), Vector2(e[1], BOSS_PX + 4.0))
			_paint.append(func() -> void:
				PanelKit.say(rest, tr(String(q["name"])).to_upper(), foot, BOSS_PX, Palette.TEXT_LO if q["gone"] else Palette.TEXT_MID))
			if q["gone"]:
				mark([PackedVector2Array([Vector2(r.position.x - 4.0, r.end.y + 1.0), r.get_center(), Vector2(r.end.x + 4.0, r.position.y - 1.0)])], GreasePencilMark.Ink.THREAT, SLASH_W)
			target(r.grow(4.0), q)
			at.x += e[1] + BOSS_GAP


func _place(q: Dictionary, at: Vector2) -> void:
	var c := at + Vector2(PLACE_R + 2, PLACE_R + 6)
	_paint.append(func() -> void:
		PanelKit.sign(rest, q["sign"], c, PLACE_R, not q["down"])
		var x := c.x + PLACE_R + 14.0
		PanelKit.fit(rest, tr(String(q["name"])).to_upper(), Vector2(x, at.y + 30), PLACE.x - PLACE_R * 2.0 - 30.0, 22, Palette.TEXT_HI if not q["down"] else Palette.TEXT_LO)
		PanelKit.block(rest, tr("Broken") if q["down"] else tr(PanelKit.first_line(String(q["says"]))), Vector2(x, at.y + 50), PLACE.x - PLACE_R * 2.0 - 34.0, 14, Palette.TEXT_MID, 4)
		if q["count"] > 1:
			rest.draw_circle(c + Vector2(PLACE_R, -PLACE_R) * 0.72, 14, Palette.VINYL_INK, true, -1.0, true)
			PanelKit.say(rest, "x%d" % q["count"], c + Vector2(PLACE_R, -PLACE_R) * 0.72 + Vector2(0, 6), 17, Palette.STICKER_FILL_YELLOW[0], 0.5))
	var more := q.duplicate()
	if not (q["names"] as Array).is_empty():
		more["says"] = "%s\n%s" % [", ".join(q["names"]), tr(String(q["says"]))]
	target(Rect2(at, PLACE - Vector2(10, 12)), more)
	var n := 0
	for id: StringName in q["who"]:
		for who in facts.people:
			if who["id"] == id:
				_who(who, c + Vector2(-PLACE_R + 12 + n * 26, PLACE_R + 8))
				n += 1


## Who is there: the person's sign at the foot of the place's sticker, the name on asking.
func _who(who: Dictionary, at: Vector2) -> void:
	_paint.append(func() -> void: PanelKit.sign(rest, who["sign"], at, 14))
	target(Rect2(at - Vector2(15, 15), Vector2(30, 30)), {"sign": who["sign"], "name": who["name"], "says": who["job"]})


func _heat() -> void:
	var most := float(maxi(1, facts.heat_most))
	PanelKit.say(rest, tr("HEAT %d") % facts.heat, HEAT_AT + Vector2(0, -12), 24, Palette.HEAT_FLAGGED)
	rest.draw_rect(Rect2(HEAT_AT, Vector2(HEAT_W, 14)), Color(Palette.TEXT_LO, 0.45))
	rest.draw_rect(Rect2(HEAT_AT, Vector2(HEAT_W * minf(1.0, facts.heat / most), 14)), Palette.HEAT_FLAGGED)
	for m in facts.heat_marks:
		var x := HEAT_AT.x + HEAT_W * m / most
		var ink := Palette.TEXT_LO if m <= facts.heat else Palette.TEXT_HI
		rest.draw_line(Vector2(x, HEAT_AT.y - 5), Vector2(x, HEAT_AT.y + 19), ink, 3.0)
		PanelKit.say(rest, tr("RAID %d") % m, Vector2(x, HEAT_AT.y + 38), 16, ink, 0.5 if m < facts.heat_most else 1.0)


# --- for the raid ------------------------------------------------------------------------------

func _for_the_raid() -> void:
	wheel = null
	pencil(tr("Left for this raid") if mode == &"raid" else tr("What we can lay"), TRAP_AT + Vector2(-2, -50), first)
	if facts.traps.is_empty():
		_paint_first.append(func() -> void: PanelKit.say(first, tr("NOTHING YET"), TRAP_AT + Vector2(0, 40), 24, Palette.TEXT_LO))
	var any_from := false
	for i in facts.traps.size():
		any_from = _trap(facts.traps[i], TRAP_AT.x + i * TRAP_STEP) or any_from
	if any_from:
		pencil(tr("from"), Vector2(18, 322))
	var next := UP_AT + Vector2(0, facts.carried.size() * UP_STEP)
	if facts.upgrade_open:
		_paint.append(func() -> void: ChoiceMark.slot(rest, Rect2(next, Vector2(81, 81))))
	if facts.book != null and not offers(&"upgrade", COMBO_AT - Vector2(0, 20), next + Vector2(40, 40)):
		_combos()
	if not facts.carried.is_empty():
		pencil(tr("What we carry"), UP_AT + Vector2(-2, -44))
		for i in facts.carried.size():
			_upgrade(facts.carried[i], UP_AT + Vector2(0, i * UP_STEP))


func _trap(q: Dictionary, x: float) -> bool:
	var id := String(q["sign"]["id"])
	var left := int(q["left"])
	var card_like: bool = q["sign"]["of"] == "trap"
	if card_like:
		var card := RaidBoardCard.new(id, String(q["name"]), PanelKit.tone(q["sign"]))
		card.mouse_filter = MOUSE_FILTER_IGNORE
		card.focus_mode = FOCUS_NONE
		card.position = Vector2(x, TRAP_AT.y)
		first.add_child(card)
		card.set_count(left)
	_paint_first.append(func() -> void:
		if not card_like:
			PanelKit.sign(first, q["sign"], Vector2(x + 43, TRAP_AT.y + 40), 36, left > 0)
			PanelKit.fit(first, tr(String(q["name"])), Vector2(x + 43, TRAP_AT.y + 100), 118.0, 18, Palette.TEXT_HI, 0.5)
		PanelKit.say(first, str(left), Vector2(x + 43, TRAP_AT.y + 136), 36, Palette.TEXT_HI if left > 0 else Palette.TEXT_LO, 0.5))
	target(Rect2(x, TRAP_AT.y, 86, 140), q, first)
	var from: Array = q["from"]
	for n in from.size():
		var at := Vector2(x + 14 + n * 34, 336)
		_paint.append(func() -> void: PanelKit.sign(rest, from[n]["sign"], at, 15))
		target(Rect2(at - Vector2(16, 16), Vector2(32, 32)), from[n])
	return not from.is_empty()


func _combos() -> void:
	var sheet := LinerPanel.new(tr("COMBOS WE LANDED"), "%d / %d" % [facts.combos.size(), facts.book.combos.size()])
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	sheet.body.add_child(grid)
	sheet.slots_host = grid
	for q: Dictionary in facts.book.combos:
		var hold := Control.new()
		hold.custom_minimum_size = RaidComboSticker.SIZE * COMBO_SCALE
		grid.add_child(hold)
		if not facts.combos.has(String(q["id"])):
			continue
		hold.add_child(_combo(q["id"], COMBO_SCALE))
		var ups := facts.carried.map(func(u: Dictionary) -> Dictionary: return {"id": u["sign"]["id"], "rank": u["rank"]})
		target(Rect2(Vector2.ZERO, hold.custom_minimum_size), {"sign": {}, "name": q["name"], "says": facts.book.combo_words(q["id"], ups)}, hold, _combo.bind(q["id"], 1.45))
	sheet.position = COMBO_AT
	rest.add_child(sheet)


func _combo(id: String, s: float) -> Control:
	var c := RaidComboSticker.new(PanelKit.LOOK, facts.book, id)
	c.pivot_offset = Vector2.ZERO
	c.scale = Vector2.ONE * s
	c.mouse_filter = MOUSE_FILTER_IGNORE
	return c


func _upgrade(q: Dictionary, at: Vector2) -> void:
	var s := RaidUpgradeSticker.new(PanelKit.LOOK, facts.book, q["sign"]["id"], int(q["rank"]))
	s.mouse_filter = MOUSE_FILTER_IGNORE
	s.focus_mode = FOCUS_NONE
	s.scale = Vector2.ONE * 1.5
	s.position = at
	rest.add_child(s)
	_paint.append(func() -> void:
		PanelKit.fit(rest, "%s %d" % [tr(String(q["name"])), int(q["rank"])], at + Vector2(98, 26), 290.0, 24, Palette.TEXT_HI)
		PanelKit.block(rest, facts.known_words(tr(String(q.get("short", q["says"])))), at + Vector2(98, 48), 290.0, 15, Palette.TEXT_MID, 3))
	target(Rect2(at, Vector2(390, 96)), {"sign": q["sign"], "name": "%s %d" % [tr(String(q["name"])), int(q["rank"])], "says": facts.known_words(tr(String(q["says"])))})
