class_name CrewPage
extends PanelSheet
## CREW: who we are. One person large with the photo, the hand or the deck, the wheel or the talents, and the others below; a press or an
## arrow key takes the next one. In a raid all of them stand side by side at their posts. The second leaf is those who did not come back.

const US := 0
const LOST := 1
const PHOTO_AT := Vector2(64, 92)
const PHOTO := Vector2(190, 236)
const CARDS_AT := Vector2(300, 86)
const CARDS_W := 612.0
const DECK_H := 412.0
const HAND_H := 146.0
const COME_H := 192.0
const RIGHT := 940.0
const RIGHT_W := 300.0
const OTHERS_AT := Vector2(300, 566)
const OTHERS_W := 920.0
const OTHER := Vector2(88, 112)
const POST_STEP := 296.0
const POST_PHOTO := Vector2(196, 242)
const LOST_AT := Vector2(72, 96)
const LOST_STEP := Vector2(236, 292)
const WHEEL_SCALE := 1.7
const SLOT_H := 42.0
## From one talent or implant to the next, and the same when there are many.
const THING_STEP := 62.0
const THING_TIGHT := 52.0

## The one shown large.
var chosen: StringName = &""
var _step := THING_STEP


func _names() -> Array[String]:
	return [TextDb.mark("US"), TextDb.mark("LOST")]


func take_key(event: InputEvent) -> bool:
	var step := 1 if event.is_action_pressed(&"ui_right") else -1 if event.is_action_pressed(&"ui_left") else 0
	if step != 0 and leaf == US and mode != &"raid" and facts.people.size() > 1:
		choose(facts.people[posmod(_at() + step, facts.people.size())]["id"])
		return true
	return super(event)


## Shows `id` large.
func choose(id: StringName) -> void:
	if id != chosen:
		chosen = id
		build()


func _at() -> int:
	for i in facts.people.size():
		if facts.people[i]["id"] == chosen:
			return i
	return 0


func fill(p_mode: StringName, p_facts: PanelFacts) -> void:
	if start is StringName:
		chosen = start
	super(p_mode, p_facts)


func _build() -> void:
	if leaf == LOST:
		_the_lost()
	elif facts.people.is_empty():
		pencil(tr("Nobody is here yet"), PHOTO_AT)
	elif mode == &"raid":
		_at_their_posts()
	else:
		var q := facts.people[_at()]
		chosen = q["id"]
		_large(q)
		_right(q)
		_others()


# --- one of them -------------------------------------------------------------------------------

func _large(q: Dictionary) -> void:
	var many: int = q["talents"].size() + q["implants"].size() + int(q.get("open", false))
	_step = THING_STEP if many <= 4 else THING_TIGHT
	_photo(q, PHOTO_AT, PHOTO, -2.5, first)
	_paint_first.append(func() -> void:
		var w := PanelKit.say(first, tr(String(q["job"])).to_upper(), Vector2(66, 374), 36, Palette.TEXT_HI)
		PanelKit.say(first, tr(String(q["level"])), Vector2(76 + w, 373), 20, Palette.STICKER_FILL_YELLOW[0])
		_heart(Vector2(78, 398), 11, Palette.CELL_ACID)
		PanelKit.say(first, "%d / %d" % [q["hp"], q["hp_most"]], Vector2(98, 406), 22, Palette.TEXT_HI)
		if q["out"] != "":
			PanelKit.say(first, tr(String(q["out"])), Vector2(66, 432), 16, Palette.NET_CYAN)
		elif q["post"].is_empty():
			PanelKit.say(first, tr("FREE, AT HQ"), Vector2(66, 432), 16, PanelKit.LOOK.border)
		else:
			PanelKit.sign(first, q["post"]["sign"], Vector2(78, 427), 12)
			PanelKit.fit(first, tr(String(q["post"]["name"])), Vector2(98, 433), 180, 16, PanelKit.LOOK.border))
	pencil(tr("So far"), Vector2(70, 446))
	_paint.append(func() -> void: _record(q, Vector2(92, 502), 26.0))
	if facts.choice.get("at", &"") == q["id"] and offers(&"talent", CARDS_AT + Vector2(0, 90), Vector2(RIGHT + 150, _slot_y(q) + 20)):
		return
	if mode == &"fight" and not (q["hand"] as Array).is_empty():
		pencil(tr("In hand"), CARDS_AT, first)
		cards(q["hand"], CARDS_AT + Vector2(0, 36), Vector2(CARDS_W, HAND_H), false, first)
		pencil(tr("To come, shuffled"), CARDS_AT + Vector2(0, 206))
		cards(q["to_come"], CARDS_AT + Vector2(0, 246), Vector2(CARDS_W, COME_H), true)
	else:
		pencil(tr("Deck"), CARDS_AT, first)
		cards(q["deck"], CARDS_AT + Vector2(0, 36), Vector2(CARDS_W, DECK_H), true, first)


func _record(q: Dictionary, at: Vector2, step: float) -> void:
	for i in (q["record"] as Array).size():
		var r: Array = q["record"][i]
		PanelKit.say(rest, str(r[0]), at + Vector2(0, i * step), 20, Palette.TEXT_HI, 1.0)
		PanelKit.say(rest, tr(String(r[1])), at + Vector2(10, i * step), 16, Palette.TEXT_HI, 0.0, Palette.body_medium())


func _right(q: Dictionary) -> void:
	var y := 74.0
	if not (q["wheel"] as Dictionary).is_empty() and mode != &"fight":
		_wheel(q["wheel"], Vector2(RIGHT + 50, y + 8))
		y += 220.0
	if not (q["talents"] as Array).is_empty() or q.get("open", false):
		pencil(tr("Talents"), Vector2(RIGHT - 4, y))
		y = _things(q["talents"], y + 52.0)
		if q.get("open", false):
			var slot := Rect2(RIGHT, y - 18.0, RIGHT_W, SLOT_H)
			_paint.append(func() -> void: ChoiceMark.slot(rest, slot))
			y += 58.0
		y += 12.0
	if not (q["implants"] as Array).is_empty():
		pencil(tr("Implants"), Vector2(RIGHT - 4, y))
		y = _things(q["implants"], y + 52.0) + 12.0
	var helps: Dictionary = q.get("helps", {})
	if q["out"] == "" and not helps.is_empty():
		pencil(tr("In the fights of others, once"), Vector2(RIGHT - 4, y))
		y = _things([helps], y + 52.0) + 12.0
	elif q["says"] != "":
		pencil(tr("At a place, in a raid"), Vector2(RIGHT - 4, y))
		var words := tr(String(q["says"]))
		_paint.append(func() -> void:
			PanelKit.sign(rest, q["sign"], Vector2(RIGHT + 16, y + 56), 16)
			PanelKit.block(rest, words, Vector2(RIGHT + 44, y + 52), RIGHT_W - 44.0, 15, Palette.TEXT_HI))


## Things as names with one line each; all of their words come up under the pointer. Returns where the next group may begin.
func _things(all: Array, from: float) -> float:
	var y := from
	for q: Dictionary in all:
		var has_sign: bool = not (q["sign"] as Dictionary).is_empty()
		var x := RIGHT + (44.0 if has_sign else 0.0)
		var words := tr(PanelKit.first_line(String(q["says"])))
		var at := y
		_paint.append(func() -> void:
			if has_sign:
				PanelKit.sign(rest, q["sign"], Vector2(RIGHT + 17, at + 4), 16)
			PanelKit.fit(rest, tr(String(q["name"])).to_upper(), Vector2(x, at), RIGHT_W - (x - RIGHT), 18, Palette.TEXT_MID)
			PanelKit.block(rest, words, Vector2(x, at + 19), RIGHT_W - (x - RIGHT), 14, Palette.TEXT_LO, 2))
		target(Rect2(RIGHT - 6, at - 20, RIGHT_W + 12, 58), q)
		y += _step
	return y


## Where the open slot under the talents begins.
func _slot_y(q: Dictionary) -> float:
	return 74.0 + 52.0 + _step * (q["talents"] as Array).size() - 18.0


func _wheel(w: Dictionary, at: Vector2) -> void:
	var slices: Array[StringName] = []
	slices.assign(w["slices"])
	var chips: Array[StringName] = []
	chips.assign(w["firmware"])
	var lookup := RunManager.lookup()
	var mini_wheel := SpinnerMini.new(slices, chips, lookup)
	mini_wheel.scale = Vector2.ONE * WHEEL_SCALE
	mini_wheel.position = at
	rest.add_child(mini_wheel)
	for k in slices.size():
		var s := lookup.get_content(slices[k]) as SliceData
		if s == null:
			continue
		var words := TextDb.t(s, "description")
		var chip := lookup.get_content(chips[k]) as FirmwareData if k < chips.size() and chips[k] != &"" else null
		if chip != null:
			words += "\n%s: %s" % [TextDb.t(chip, "display_name"), TextDb.t(chip, "description")]
		var pad := mini_wheel.pad(k)
		var side := pad.size * WHEEL_SCALE
		target(Rect2(at + pad.position * WHEEL_SCALE, side), {"sign": {}, "name": TextDb.t(s, "display_name"), "says": words})


func _others() -> void:
	var others := facts.people.filter(func(q: Dictionary) -> bool: return q["id"] != chosen)
	if others.is_empty():
		return
	pencil(tr("The others"), Vector2(70, OTHERS_AT.y + 4))
	var step := minf(306.0, OTHERS_W / others.size())
	for i in others.size():
		var q: Dictionary = others[i]
		var x := OTHERS_AT.x + i * step
		_photo(q, Vector2(x, OTHERS_AT.y - 6), OTHER, 1.5, rest).modulate.a = PanelLayer.LOOK.aside
		_paint.append(func() -> void: _beside(q, Vector2(x + OTHER.x + 40, OTHERS_AT.y), step - OTHER.x - 48.0))
		target(Rect2(x, OTHERS_AT.y - 6, step - 8.0, OTHER.y + 8), {}, null, Callable(), choose.bind(q["id"]))


func _beside(q: Dictionary, at: Vector2, room: float) -> void:
	if room < 60.0:
		return
	PanelKit.sign(rest, q["sign"], at + Vector2(4, 20), 15)
	if q.get("open", false):
		ChoiceMark.draw(rest, at + Vector2(-40, 0))
	PanelKit.fit(rest, tr(String(q["job"])).to_upper(), at + Vector2(26, 27), room - 26.0, 17, Palette.TEXT_MID)
	PanelKit.say(rest, tr(String(q["level"])), at + Vector2(-10, 54), 15, Palette.TEXT_MID)
	if q["out"] != "":
		PanelKit.say(rest, tr(String(q["out"])), at + Vector2(-10, 80), 16, Palette.NET_CYAN)
	elif q["post"].is_empty():
		PanelKit.say(rest, tr("FREE, AT HQ"), at + Vector2(-10, 80), 16, PanelKit.LOOK.border)
	else:
		PanelKit.sign(rest, q["post"]["sign"], at + Vector2(2, 74), 13)
		PanelKit.fit(rest, tr(String(q["post"]["name"])), at + Vector2(22, 80), room - 22.0, 15, PanelKit.LOOK.border)
		if q["post"]["says"] != "" and (q.get("helps", {}) as Dictionary).is_empty():
			PanelKit.say(rest, tr(String(q["post"]["says"])), at + Vector2(-10, 100), 13, Palette.TEXT_MID, 0.0, Palette.body_medium())
	var helps: Dictionary = q.get("helps", {})
	if q["out"] == "" and not helps.is_empty():
		var used: bool = helps.get("used", false)
		PanelKit.fit(rest, tr("HAS HELPED") if used else tr("CAN HELP: %s") % tr(String(helps["name"])), at + Vector2(-10, 104), room + 10.0, 16, Palette.TEXT_LO if used else Palette.STICKER_FILL_YELLOW[0])


# --- in a raid ---------------------------------------------------------------------------------

func _at_their_posts() -> void:
	var step := minf(POST_STEP, 1184.0 / facts.people.size())
	for i in facts.people.size():
		var q := facts.people[i]
		var x := 72.0 + i * step
		_photo(q, Vector2(x, 158), POST_PHOTO, [-2.0, 1.4, -1.2, 1.8][i % 4], first)
		_paint_first.append(_post_over.bind(q, x))
		_paint.append(_brings_under.bind(q, x, step - 30.0))
		for k in (q["brings"] as Array).size():
			target(Rect2(x, 474 + k * 40, 200, 34), q["brings"][k])


func _post_over(q: Dictionary, x: float) -> void:
	var post: Dictionary = q["post"]
	if post.is_empty():
		PanelKit.say(first, tr("FREE, AT HQ"), Vector2(x, 125), 20, PanelKit.LOOK.border)
		return
	PanelKit.sign(first, post["sign"], Vector2(x + 18, 118), 18)
	PanelKit.fit(first, tr(String(post["name"])), Vector2(x + 44, 125), 210, 20, PanelKit.LOOK.border)
	if post.get("hit", false):
		PanelKit.say(first, tr("RAID HERE"), Vector2(x, 90), 20, Palette.HARM)
		first.draw_arc(Vector2(x + 18, 118), 24, 0, TAU, 32, Palette.HARM, 3.0, true)


func _brings_under(q: Dictionary, x: float, wide: float) -> void:
	PanelKit.sign(rest, q["sign"], Vector2(x + 18, 434), 17)
	var w := PanelKit.say(rest, tr(String(q["job"])).to_upper(), Vector2(x + 44, 443), 24, Palette.TEXT_HI)
	PanelKit.say(rest, tr(String(q["level"])), Vector2(x + 54 + w, 442), 18, Palette.STICKER_FILL_YELLOW[0])
	var brings: Array = q["brings"]
	for k in brings.size():
		PanelKit.sign(rest, brings[k]["sign"], Vector2(x + 18, 488 + k * 40), 15)
		PanelKit.say(rest, tr(String(brings[k]["name"])), Vector2(x + 46, 495 + k * 40), 18, PanelKit.tone(brings[k]["sign"]))
	PanelKit.block(rest, tr(String(q["says"])), Vector2(x, 488 + brings.size() * 40 + 8), wide, 16, Palette.TEXT_HI)


# --- those who did not come back ---------------------------------------------------------------

func _the_lost() -> void:
	if facts.lost.is_empty():
		pencil(tr("Nobody. Keep it that way."), LOST_AT)
	for i in facts.lost.size():
		var q := facts.lost[i]
		@warning_ignore("integer_division")
		var at := LOST_AT + Vector2(i % 5, i / 5) * LOST_STEP
		_photo(q, at, Vector2(140, 176), [-2.0, 1.4, -1.2, 1.8][i % 4], first).kia = true
		_paint.append(func() -> void:
			PanelKit.fit(rest, "%s, %s" % [tr(String(q["job"])).to_upper(), tr(String(q["level"]))], at + Vector2(2, 208), 210, 18, Palette.TEXT_HI)
			var words := PackedStringArray()
			for r: Array in q["record"]:
				words.append("%s %d" % [tr(String(r[1])), r[0]])
			PanelKit.block(rest, ", ".join(words), at + Vector2(2, 230), 220, 15, Palette.TEXT_MID))
	if facts.last_run != "":
		_paint.append(func() -> void: PanelKit.say(rest, facts.last_run, Vector2(72, 690), 18, Palette.TEXT_HI, 0.0, Palette.body_medium()))


# --- pieces ------------------------------------------------------------------------------------

func _photo(q: Dictionary, at: Vector2, of: Vector2, tilt: float, box: Control) -> Polaroid:
	var f := Polaroid.new(String(q["name"]), "", tilt)
	f.set_operative(q["face"], q["id"])
	f.caption = String(q["name"])
	f.position = at
	f.size = of
	f.custom_minimum_size = of
	f.mouse_filter = MOUSE_FILTER_IGNORE
	box.add_child(f)
	return f


func _heart(at: Vector2, r: float, c: Color) -> void:
	var ring := PackedVector2Array()
	for i in 24:
		var t := TAU * i / 24.0
		ring.append(at + Vector2(16.0 * pow(sin(t), 3.0), -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))) * r / 16.0)
	first.draw_colored_polygon(ring, c)
