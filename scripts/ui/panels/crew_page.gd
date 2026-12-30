class_name CrewPage
extends PanelSheet
## CREW: who we are. The left page is one person: photo, class, health, the wheel of the talents. The right page is what they have in hand,
## their implants, and the others; a press or an arrow key takes the next one. In a raid all of them stand side by side at their posts. The
## second leaf is those who did not come back.

const US := 0
const LOST := 1
const PHOTO_AT := Vector2(110, 98)
const PHOTO := Vector2(196, 232)
const BESIDE := 336.0
const BESIDE_W := 252.0
const TALENTS_AT := Vector2(346, 516)
const TALENTS_R := 164.0
const WHEEL_SCALE := 2.1
const CARDS_AT := Vector2(694, 134)
const CARDS_W := 494.0
const DECK_H := 246.0
const HAND_H := 122.0
const COME_AT := 288.0
const COME_H := 92.0
const IMPLANTS_AT := Vector2(694, 418)
const IMPLANT_STEP := 252.0
const IMPLANT_NOTE := Vector2(200, 98)
const CHIP_R := 27.0
const CHIP_STEP := 62.0
const OTHERS_AT := Vector2(694, 568)
const OTHERS_W := 504.0
const OTHER := Vector2(68, 92)
const POSTS_AT: Array[float] = [226.0, 480.0, 806.0, 1060.0]
const POST_PHOTO := Vector2(188, 226)
const LOST_STEP := Vector2(180, 292)
const LOST_PHOTO := Vector2(136, 168)

## The one shown large.
var chosen: StringName = &""
var _talent_wheel: TalentWheel = null
## Person id -> {"node", "rect", "scale"}: where their photo lies.
var _spots: Dictionary = {}


func _names() -> Array[String]:
	return ["US", "LOST"]


func take_key(event: InputEvent) -> bool:
	var step := 1 if event.is_action_pressed(&"ui_right") else -1 if event.is_action_pressed(&"ui_left") else 0
	if step != 0 and leaf == US and mode != &"raid" and facts.people.size() > 1:
		choose(facts.people[posmod(_at() + step, facts.people.size())]["id"])
		return true
	return super(event)


## Shows `id` large.
func choose(id: StringName) -> void:
	if id == chosen:
		return
	_end_flight()
	var from := {}
	for who: StringName in _spots:
		from[who] = _spots[who]["rect"]
	var last := chosen
	chosen = id
	build()
	if not Motion.animating() or not Motion.switched_on(PanelLayer.SWITCH):
		return
	var two := [id, last].filter(func(who: StringName) -> bool: return from.has(who) and _spots.has(who))
	_swap(0.0, two, from)
	_fly(_swap.bind(two, from), NotebookKit.look.swap_share)


## The photos of `two` people are `t` of their way from where they lay to where they lie.
func _swap(t: float, two: Array, from: Dictionary) -> void:
	var far := 1.0 - t
	for who: StringName in two:
		var spot: Dictionary = _spots[who]
		var c: Control = spot["node"]
		var lies: Rect2 = spot["rect"]
		var was: Rect2 = from[who]
		c.scale = Vector2.ONE * float(spot["scale"]) * lerpf(1.0, was.size.x / lies.size.x, far)
		var half: Vector2 = lies.size * 0.5 / float(spot["scale"])
		c.position = lies.get_center().lerp(was.get_center(), far) - c.pivot_offset - (half - c.pivot_offset) * c.scale
		c.z_index = 1 if t < 1.0 else 0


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
	_spots = {}
	if leaf == LOST:
		_the_lost()
	elif facts.people.is_empty():
		title("Nobody is here yet", PHOTO_AT + Vector2(0, 30), first)
	elif mode == &"raid":
		_at_their_posts()
	else:
		var q := facts.people[_at()]
		chosen = q["id"]
		_person(q)
		if facts.choice.get("at", &"") == q["id"] and offers(&"talent", _open_at()):
			return
		_have(q)
		_implants(q["implants"])
		_others()


# --- one of them -------------------------------------------------------------------------------

func _person(q: Dictionary) -> void:
	_photo(q, PHOTO_AT, PHOTO, 2.5, first)
	_tape(PHOTO_AT + Vector2(PHOTO.x * 0.5, 2), -4.0, first)
	title(String(q["job"]).to_upper(), Vector2(BESIDE, 128), first, 38 if String(q["job"]).length() < 9 else 28)
	var look := NotebookKit.look
	_paint_first.append(func() -> void:
		NotebookKit.pen(first, String(q["level"]), Vector2(BESIDE + 2, 172), 22)
		NotebookKit.pen(first, "health %d / %d" % [q["hp"], q["hp_most"]], Vector2(BESIDE + 2, 206), 22, look.pen_red)
		if q["out"] != "":
			NotebookKit.pen(first, String(q["out"]), Vector2(BESIDE + 2, 238), 18)
		elif q["post"].is_empty():
			NotebookKit.pen(first, "FREE, AT HQ", Vector2(BESIDE + 2, 238), 18)
		else:
			PanelKit.sign(first, q["post"]["sign"], Vector2(BESIDE + 14, 232), 13)
			NotebookKit.pen_fit(first, String(q["post"]["name"]), Vector2(BESIDE + 34, 238), BESIDE_W - 34.0, 18)
		var words := PackedStringArray()
		for r: Array in q["record"]:
			words.append("%d %s" % [r[0], String(r[1])])
		NotebookKit.read(first, ", ".join(words), Vector2(BESIDE + 2, 264), BESIDE_W, 1)
		var brings := String(q["says"])
		if brings != "":
			NotebookKit.read(first, "At a place, in a raid: %s" % brings, Vector2(BESIDE + 2, 288), BESIDE_W, 3))
	if not (q["wheel"] as Dictionary).is_empty():
		_wheel(q["wheel"], TALENTS_AT)
	elif not (q["talents"] as Array).is_empty() or q.get("open", false):
		_talents(q)



func _talents(q: Dictionary) -> void:
	_talent_wheel = TalentWheel.new(q["talents"], q.get("open", false), TALENTS_R)
	_talent_wheel.position = TALENTS_AT - _talent_wheel.size * 0.5
	first.add_child(_talent_wheel)
	for t: Array in _talent_wheel.filled():
		var side := Vector2.ONE * TALENTS_R * (0.4 if t[1] < 2 else 0.3)
		target(Rect2(_talent_wheel.position + _talent_wheel.middle(t[1], t[2]) - side * 0.5, side), t[0], first)


## Where a taken talent goes.
func _open_at() -> Vector2:
	var all := _talent_wheel.opens() if _talent_wheel != null else []
	return _talent_wheel.position + _talent_wheel.middle(all[0][0], all[0][1]) if not all.is_empty() else TALENTS_AT


## The hand and what is still to come, or the deck.
func _have(q: Dictionary) -> void:
	if mode == &"fight" and not (q["hand"] as Array).is_empty():
		title("In hand", TITLE_AT)
		cards(q["hand"], CARDS_AT, Vector2(CARDS_W, HAND_H), false)
		_paint.append(func() -> void: NotebookKit.pen(rest, "To come, shuffled", Vector2(CARDS_AT.x, COME_AT - 10), 18))
		cards(q["to_come"], Vector2(CARDS_AT.x, COME_AT), Vector2(CARDS_W, COME_H), true)
	else:
		title("Deck", TITLE_AT)
		cards(q["deck"], CARDS_AT, Vector2(CARDS_W, DECK_H), true)


## Two implants have a note each; more of them are chips with their names on asking.
func _implants(all: Array) -> void:
	if all.is_empty():
		return
	title("Implants", IMPLANTS_AT, null, 24)
	if all.size() > 2:
		for i in all.size():
			var c := IMPLANTS_AT + Vector2(CHIP_R + i * minf(CHIP_STEP, CARDS_W / all.size()), 58)
			_paint.append(func() -> void: NotebookKit.chip(rest, all[i], c, CHIP_R))
			target(Rect2(c - Vector2.ONE * CHIP_R, Vector2.ONE * CHIP_R * 2.0), all[i])
		return
	for i in all.size():
		var at := IMPLANTS_AT + Vector2(i * IMPLANT_STEP, 20)
		var paper := Rect2(at + Vector2(42, 0), IMPLANT_NOTE)
		_paint.append(func() -> void:
			NotebookKit.note(rest, paper, i, [-1.2, 1.4][i], String(all[i]["name"]), PanelKit.first_line(String(all[i]["says"])), Vector2(20, 22))
			NotebookKit.tape(rest, Vector2(paper.position.x + 166, paper.position.y), -8.0)
			NotebookKit.chip(rest, all[i], at + Vector2(CHIP_R, 34), CHIP_R))
		target(Rect2(at, Vector2(paper.end.x - at.x, paper.size.y)), all[i])


## Today's wheel of slices.
func _wheel(w: Dictionary, mid: Vector2) -> void:
	var slices: Array[StringName] = []
	slices.assign(w["slices"])
	var chips: Array[StringName] = []
	chips.assign(w["firmware"])
	var lookup := RunManager.lookup()
	var mini_wheel := SpinnerMini.new(slices, chips, lookup)
	mini_wheel.scale = Vector2.ONE * WHEEL_SCALE
	first.add_child(mini_wheel)
	var at := mid - mini_wheel.get_combined_minimum_size().max(mini_wheel.size) * WHEEL_SCALE * 0.5
	mini_wheel.position = at
	for k in slices.size():
		var s := lookup.get_content(slices[k]) as SliceData
		if s == null:
			continue
		var words := TextDb.t(s, "description")
		var chip := lookup.get_content(chips[k]) as FirmwareData if k < chips.size() and chips[k] != &"" else null
		if chip != null:
			words += "\n%s: %s" % [TextDb.t(chip, "display_name"), TextDb.t(chip, "description")]
		var pad := mini_wheel.pad(k)
		target(Rect2(at + pad.position * WHEEL_SCALE, pad.size * WHEEL_SCALE), {"sign": {}, "name": TextDb.t(s, "display_name"), "says": words}, first)


func _others() -> void:
	var others := facts.people.filter(func(q: Dictionary) -> bool: return q["id"] != chosen)
	if others.is_empty():
		return
	title("The others", OTHERS_AT, null, 24)
	var step := minf(168.0, OTHERS_W / others.size())
	for i in others.size():
		var q: Dictionary = others[i]
		var at := Vector2(OTHERS_AT.x + i * step, OTHERS_AT.y + 22)
		_photo(q, at, OTHER, [-2.5, 2.0, -1.5][i % 3], rest)
		_tape(at + Vector2(OTHER.x * 0.5, 1), [-6.0, 5.0][i % 2], rest, 0.7)
		_paint.append(_beside.bind(q, at + Vector2(OTHER.x + 8, 0), step - OTHER.x - 14.0))
		target(Rect2(at, Vector2(step - 6.0, OTHER.y)), {}, null, Callable(), choose.bind(q["id"]))


## What stands beside a small photo: who, and what they can do for the fight or where they are.
func _beside(q: Dictionary, at: Vector2, room: float) -> void:
	if q.get("open", false):
		ChoiceMark.draw(rest, at + Vector2(-8, 6))
	if room < 40.0:
		return
	NotebookKit.pen_fit(rest, String(q["job"]).to_upper(), at + Vector2(4, 22), room, 17)
	NotebookKit.read(rest, String(q["level"]).to_lower(), at + Vector2(4, 40), room, 1)
	var helps: Dictionary = q.get("helps", {})
	if q["out"] != "":
		NotebookKit.pen_fit(rest, String(q["out"]), at + Vector2(4, 62), room, 15)
	elif not helps.is_empty():
		var used: bool = helps.get("used", false)
		NotebookKit.read(rest, "has helped" if used else "helps once:", at + Vector2(4, 60), room, 1)
		if not used:
			NotebookKit.pen_fit(rest, String(helps["name"]), at + Vector2(4, 80), room, 17, NotebookKit.look.pen_red)
	elif q["post"].is_empty():
		NotebookKit.pen_fit(rest, "FREE, AT HQ", at + Vector2(4, 62), room, 15)
	else:
		PanelKit.sign(rest, q["post"]["sign"], at + Vector2(16, 62), 12)


# --- in a raid ---------------------------------------------------------------------------------

func _at_their_posts() -> void:
	title("At their posts", Vector2(104, 114), first)
	var n := facts.people.size()
	for i in n:
		var q := facts.people[i]
		var x: float = POSTS_AT[i] if n <= POSTS_AT.size() else lerpf(160.0, 1110.0, i / (n - 1.0))
		var wide := 208.0 if n <= POSTS_AT.size() else 940.0 / n
		var left := x < NotebookKit.look.spine()
		var on := first if left else rest
		var of := POST_PHOTO * minf(1.0, wide / 200.0)
		_photo(q, Vector2(x - of.x * 0.5, 186), of, [2.0, -1.5, 1.4, -2.0][i % 4], on)
		_tape(Vector2(x, 188), [-5.0, 4.0][i % 2], on)
		(_paint_first if left else _paint).append(_post.bind(q, i, on, x, wide, of))
		target(Rect2(x - wide * 0.5, 476, wide, 170), {"sign": q["sign"], "name": q["name"], "says": _brings(q)}, on)


func _brings(q: Dictionary) -> String:
	var all := (q["brings"] as Array).map(func(b: Dictionary) -> String: return String(b["name"]))
	var words := ", ".join(PackedStringArray(all))
	return "%s%s" % [words + ". " if words != "" else "", String(q["says"])]


func _post(q: Dictionary, i: int, on: Control, x: float, wide: float, of: Vector2) -> void:
	var post: Dictionary = q["post"]
	var look := NotebookKit.look
	var hit: bool = post.get("hit", false)
	if post.is_empty():
		NotebookKit.pen_fit(on, "FREE, AT HQ", Vector2(x - wide * 0.46, 166), wide * 0.9, 20)
	else:
		PanelKit.sign(on, post["sign"], Vector2(x - wide * 0.41, 159), 14)
		NotebookKit.pen_fit(on, String(post["name"]), Vector2(x - wide * 0.32, 166), wide * 0.78, 20, look.pen_red if hit else look.pen)
	if hit:
		NotebookKit.pen(on, "RAID HERE", Vector2(x + wide * 0.46, 132), 18, look.pen_red, 1.0)
		on.draw_set_transform(Vector2(x, 160), 0.0, Vector2(1.0, 0.2))
		on.draw_arc(Vector2.ZERO, wide * 0.51, 0.2, TAU + 0.05, 48, look.pen_red, 4.0, true)
		on.draw_set_transform(Vector2.ZERO)
	NotebookKit.pen_fit(on, "%s, %s" % [String(q["job"]).to_upper(), String(q["level"]).to_lower()], Vector2(x - wide * 0.46, 186 + of.y + 40), wide * 0.92, 20)
	NotebookKit.note(on, Rect2(x - wide * 0.5, 478, wide, 160), i, [-1.2, 1.0, -0.8, 1.4][i % 4], "Brings", _brings(q))


# --- those who did not come back ---------------------------------------------------------------

func _the_lost() -> void:
	title("Lost", Vector2(104, 114), first)
	if facts.lost.is_empty():
		_paint_first.append(func() -> void: NotebookKit.pen(first, "Nobody. Keep it that way.", Vector2(106, 170), 22))
	for i in mini(12, facts.lost.size()):
		var q := facts.lost[i]
		var left := i % 6 < 3
		var on := first if left else rest
		@warning_ignore("integer_division")
		var at := Vector2((104.0 if left else 690.0) + i % 3 * LOST_STEP.x, 134.0 + i / 6 * LOST_STEP.y)
		_photo(q, at, LOST_PHOTO, [-2.0, 1.4, -1.2, 1.8][i % 4], on).kia = true
		(_paint_first if left else _paint).append(func() -> void:
			NotebookKit.pen_fit(on, "%s, %s" % [String(q["job"]).to_upper(), String(q["level"]).to_lower()], at + Vector2(2, 194), LOST_STEP.x - 12.0, 17)
			var words := PackedStringArray()
			for r: Array in q["record"]:
				words.append("%d %s" % [r[0], String(r[1])])
			NotebookKit.read(on, ", ".join(words), at + Vector2(2, 216), LOST_STEP.x - 14.0, 2))
	if facts.last_run != "":
		_paint.append(func() -> void: NotebookKit.pen_fit(rest, facts.last_run, Vector2(694, 688), 490.0, 18))


## A strip of tape over a photo.
func _tape(at: Vector2, tilt: float, box: Control, s: float = 1.0) -> void:
	var t := Control.new()
	t.mouse_filter = MOUSE_FILTER_IGNORE
	t.position = at
	t.scale = Vector2.ONE * s
	t.draw.connect(func() -> void: NotebookKit.tape(t, Vector2.ZERO, tilt))
	box.add_child(t)


# --- pieces ------------------------------------------------------------------------------------

## The name on the white under photo `f`, as on the map: large, by hand, in the middle. `s`: how small the photo is shown.
func _name_under(on: Control, f: Polaroid, who: String, s: float) -> void:
	var edge := Polaroid.CAPTION_INSET
	var foot: float = edge + f.caption_layout()["image"]
	var room := f.size.x - edge
	var px := roundi(maxf(NotebookKit.WORDS_PX / s, f.size.x * NotebookKit.look.name_share))
	var hand := Palette.hand()
	while hand.get_string_size(who, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room and px * s > NotebookKit.WORDS_PX:
		px -= 1
	var base := (foot + f.size.y + hand.get_ascent(px) - hand.get_descent(px)) * 0.5
	on.draw_string(hand, Vector2(edge * 0.5, base), who, HORIZONTAL_ALIGNMENT_CENTER, room, px, Palette.INK)


func _photo(q: Dictionary, at: Vector2, of: Vector2, tilt: float, box: Control) -> Polaroid:
	var f := Polaroid.new(String(q["name"]), "", tilt)
	f.set_operative(q["face"], q["id"])
	f.caption = ""  # the name is ours to write
	f.position = at
	var least := f.custom_minimum_size
	var s := minf(1.0, of.x / least.x)
	f.custom_minimum_size = of / s
	f.size = of / s
	var over := Control.new()  # what a photo draws itself would cover it
	over.mouse_filter = MOUSE_FILTER_IGNORE
	over.draw.connect(_name_under.bind(over, f, String(q["name"]), s))
	f.add_child(over)
	if s < 1.0:  # it is never smaller than its own least size: so it is scaled, about a corner of its own
		f.position = Vector2.ZERO
		var small := Control.new()
		small.mouse_filter = MOUSE_FILTER_IGNORE
		small.position = at
		small.scale = Vector2.ONE * s
		small.add_child(f)
		box.add_child(small)
		_spots[q["id"]] = {"node": small, "rect": Rect2(at, of), "scale": s}
		return f
	f.mouse_filter = MOUSE_FILTER_IGNORE
	box.add_child(f)
	_spots[q["id"]] = {"node": f, "rect": Rect2(at, of), "scale": 1.0}
	return f
