class_name MouseEyes
extends RefCounted
## What somebody with a mouse sees that can be pressed: every sign, sticker and card at its place on the screen, and the places of the boards that draw
## themselves (city, street, ring, raid, /root), found by asking each board what lies under a point, as its own click does. Reads only, changes nothing.

## A control fainter than this is not seen.
const SEEN := 0.35
const GRID := 26.0
## A sign smaller than this (px) is no sign.
const LEAST := 6.0

## {key, words, at, points, on, enabled, board, move}: what can be pressed.
var found: Array[Dictionary] = []
## Labels and signs that are seen: {key, on}. For what is cut off.
var words: Array[Control] = []
## How the raid board stands, in a number: another one when the raid has gone on.
var raid := 0
var _names := PlaytestBridge.new()
var _box := Rect2()
var _shift := Vector2.ZERO
## The raid's board as it stood when it was last asked, and its answers: asking takes long.
var _raid_stands: Array = []
var _raid_there: Dictionary = {}


func done() -> void:
	_names.free()


## Looks at everything under `root`; `shift` moves the net a little, so small places are not missed for ever.
func look(root: Node, box: Rect2, shift: Vector2) -> void:
	found.clear()
	words.clear()
	_box = box
	_shift = shift
	_walk(root, 1.0, box)


func _walk(n: Node, alpha: float, clip: Rect2) -> void:
	if n is SubViewport:
		return  # a picture of something, not the thing
	if n is CanvasLayer and not (n as CanvasLayer).visible:
		return
	if n is CanvasItem:
		var c := n as CanvasItem
		if not c.visible:
			return
		alpha *= c.modulate.a
		if alpha < SEEN:
			return
	if n is Control:
		var c := n as Control
		var area := c.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, c.size)
		_take(c, area, clip, alpha * c.self_modulate.a)
		if c.clip_contents:
			clip = clip.intersection(area)
	for k in n.get_children():
		_walk(k, alpha, clip)


func _take(c: Control, area: Rect2, clip: Rect2, alpha: float) -> void:
	if c is RaidBoardSpoils:
		_plays(c)
		return
	if (c is Label or c is BaseButton) and clip.intersects(area) and alpha >= SEEN:
		words.append(c)
	if c.mouse_filter == Control.MOUSE_FILTER_IGNORE:
		return
	if c.get_parent() is StreetRouteView and c == c.get_parent().get("_hit"):
		_rooms(c, c.get_parent())
		return
	if c is RaidBoardView:
		_raid(c)
		return
	var board := _under(c)
	if board.is_valid():
		_search(c, area.intersection(clip), board)
		return
	if c is Range or c is LineEdit or c is TextEdit or c is ScrollContainer:
		return
	if not (c is BaseButton or _answers(c)) or minf(area.size.x, area.size.y) < LEAST:
		return
	var b := c as BaseButton
	var part := area.intersection(clip)
	if clip != _box and not part.has_area():
		return  # scrolled away
	var most: float = part.get_area() / area.get_area()
	var spread: Array[Vector2] = []
	for at: Vector2 in [Vector2(0.5, 0.5), Vector2(0.3, 0.4), Vector2(0.7, 0.6), Vector2(0.3, 0.7), Vector2(0.7, 0.3)]:
		spread.append(part.position + part.size * at)
	if b == null:  # a ground beside something that lies on it
		for at: Vector2 in [Vector2(0.04, 0.5), Vector2(0.96, 0.5), Vector2(0.5, 0.96), Vector2(0.04, 0.94), Vector2(0.96, 0.94)]:
			spread.append(part.position + part.size * at)
	found.append({"key": _key(c), "words": _word(c), "at": spread[0], "points": spread, "on": c, "enabled": b == null or not b.disabled,
			"board": false, "button": b != null, "area": area, "shown": most, "scrolls": clip != _box})


## Its script takes the mouse itself, or somebody listens to it.
func _answers(c: Control) -> bool:
	return c.has_method("_gui_input") or not c.gui_input.get_connections().is_empty()


## The same thing has the same key as long as it is there.
func _key(c: Control) -> String:
	var up: Array[String] = []
	var n: Node = c
	while n != null and up.size() < 3:
		if not String(n.name).begins_with("@"):
			up.push_front(String(n.name))
		n = n.get_parent()
	return "%s [%s]" % [_word(c), "/".join(up)]


## What stands on it; a thing without words or a name is called after its class.
func _word(c: Control) -> String:
	var says := _names._text_of(c)
	return says if not says.begins_with("@") else c.get_script().get_global_name() if c.get_script() != null else c.get_class()


## What the board `c` has under a point of its own (null: nothing), or an invalid call: it is no board.
func _under(c: Control) -> Callable:
	if c is AnswerView and (c as AnswerView).case == null:
		return _in_answer.bind(c)
	if c is CityView:
		return _in_city.bind(c)
	if c.get_parent() is FwFightView and c == (c.get_parent() as FwFightView).frame:
		return _in_fight.bind(c.get_parent())
	if c is PanelTabs:
		return func(p: Vector2) -> Variant:
			var id := (c as PanelTabs).tab_at(p + c.global_position)
			return "tab %s" % id if id != &"" else null
	if c is HqWheel:
		return func(p: Vector2) -> Variant:
			var i := (c as HqWheel).place_at(p)
			return "wedge %d" % i if i >= 0 else null
	return Callable()


func _in_city(p: Vector2, v: CityView) -> Variant:
	if v.model == null:
		return null
	if v.hand.visible:
		if v.hand.tab_at(p) >= 0:
			return "tab %d" % v.hand.tab_at(p)
		if v.hand.slot_at(p) >= 0:
			return "%s %d" % ["goods" if v.choice.market else "photo", v.hand.slot_at(p)]
		if v.hand.photo_at(p) >= 0:
			return "posted %d" % v.hand.photo_at(p)
	var site := v.marks.free_at(p, v.look.point_reach)
	return "place %d" % site if site != CityViewModel.NOWHERE and site != v.choice.site else null


func _in_answer(p: Vector2, v: AnswerView) -> Variant:
	var site := v._waits_under(p)
	if site != CityViewModel.NOWHERE:
		return "calls %d" % site
	return _in_city(p, v)


## The corners, streets, posts and machines of the raid that answer a press now, each asked where it lies: a net would take seconds here too.
func _raid(v: RaidBoardView) -> void:
	if v.model == null or v.held or v.marks.frame().is_empty():
		return
	raid = v.marks.frame().hash()
	var last := v.model.corners.size() - 1
	var stands := [raid, v.marks.hands.held, v.marks.hands.from, v.marks.hands.person, v.marks._at(0), v.marks._at(last), _box]
	if stands != _raid_stands:
		_raid_stands = stands
		var t := Time.get_ticks_usec()
		_raid_there = _raid_places(v)
		if OS.has_environment("MOUSE_TIMES"):
			print("     the raid's net took %d ms" % ((Time.get_ticks_usec() - t) / 1000))
	for what: String in _raid_there:
		_place(what, v, _raid_there[what], "raid %s" % v.marks.frame()["phase"])


func _raid_places(v: RaidBoardView) -> Dictionary:
	var tries: Array[Vector2] = []
	var data := v.model.data
	for i in v.model.corners.size():
		tries.append(v.marks._at(i))
	for i in (data["streets"] as Array).size():
		tries.append(v.marks.bar_at(i)[0])
	for q: Dictionary in data["places"]:
		tries.append(v.marks.site_pixel(int(q["site"])))
	for i in (data["features"] as Array).size():
		tries.append(v.marks.feature_at(i))
	if v.marks.frame()["phase"] == "keep" and v.marks.own_plays:
		for i in (v.marks.frame()["keep"] as Array).size():
			tries.append(v.marks.play_pixel(i))
	var there: Dictionary = {}
	for p in tries:
		if not p.is_finite() or not _box.has_point(p):
			continue
		var at := v.marks.hands.aim(p)
		if at["what"] != "" and not v.marks.hands.move(at).is_empty():
			var what := "%s %d" % [at["what"], int(at["id"])]
			if not there.has(what):
				there[what] = [] as Array[Vector2]
			(there[what] as Array[Vector2]).append(p)
	return there


## The plays that can be kept after a raid; they hear the mouse before every control does.
func _plays(c: RaidBoardSpoils) -> void:
	if not c.visible or c.motion_running():
		return
	for i in c.plays.size():
		var p := c.seat(i)
		if c.at(p) == i:
			_place("play %d" % i, c, [p] as Array[Vector2], "kept")
			found[-1]["first"] = true


## Something on the board `c` that lies at `there`.
func _place(what: String, c: Control, there: Array[Vector2], board: String) -> void:
	found.append({"key": "%s [%s]" % [what, board], "words": what, "at": there[0], "points": there, "on": c, "enabled": true, "board": true, "button": false,
			"area": Rect2(there[0], Vector2.ZERO), "shown": 1.0, "scrolls": false})


func _in_fight(p: Vector2, v: FwFightView) -> Variant:
	var s := v.get_parent() as FwFightScreen
	if s == null or s.controller == null or (s.controller.picked < 0 and s.picked_assist == ""):
		return null
	var pos := v.overlay.pos_at(p)
	if pos < 0:
		return null
	var slot := s.controller.slot_at_pos(pos)
	return "wedge %d" % slot if s.picked_assist != "" or slot in s.controller.legal_slots(s.controller.picked) else null


## The rooms that can be chosen now, at their stickers and in their fronts: the street is slow to say what lies under a point, a net would take seconds.
func _rooms(c: Control, v: StreetRouteView) -> void:
	for id: String in v.run_state()["options"]:
		var tries: Array[Vector2] = [v.overlay.sticker_pos(id)]
		var front := v.overlay.rig.room_outline_px(id)
		var mid := Vector2.ZERO
		for p in front:
			mid += p / front.size()
		for p in front:
			tries.append(p.lerp(mid, 0.4 + 0.4 * _shift.x))
		var there: Array[Vector2] = []
		for p in tries:
			if p.is_finite() and _box.has_point(p) and v.overlay.node_at(p) == id:
				there.append(p)
		if not there.is_empty():
			_place("room %s" % id, c, there, "street")


## Every place of board `c`, each at the middle of what the net caught of it.
func _search(c: Control, area: Rect2, under: Callable) -> void:
	var back := c.get_global_transform_with_canvas().affine_inverse()
	var places: Dictionary = {}
	var y := area.position.y + _shift.y * GRID
	while y < area.end.y:
		var x := area.position.x + _shift.x * GRID
		while x < area.end.x:
			var what: Variant = under.call(back * Vector2(x, y))
			if what != null:
				if not places.has(what):
					places[what] = [] as Array[Vector2]
				(places[what] as Array[Vector2]).append(Vector2(x, y))
			x += GRID
		y += GRID
	for what: String in places:
		var at: Array[Vector2] = places[what]
		var mid := Vector2.ZERO
		for p in at:
			mid += p / at.size()
		at.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(mid) < b.distance_squared_to(mid))
		found.append({"key": "%s [%s]" % [what, c.name if not String(c.name).begins_with("@") else c.get_script().get_global_name()], "words": what, "at": at[0], "points": at.slice(0, 5), "on": c,
				"enabled": true, "board": true, "button": false, "area": Rect2(at[0], Vector2.ZERO), "shown": 1.0, "scrolls": false})


## The words of `c` do not fit into it: what is missing is cut off. Only where the control cuts.
static func is_cut(c: Control) -> bool:
	if c is VerbSticker:
		return false  # it draws its word itself, at its own size
	var text: String = c.get("text") if c.get("text") is String else ""
	if text == "" or not c.get("text_overrun_behavior") is int:
		return false
	if c is Label and (c as Label).autowrap_mode != TextServer.AUTOWRAP_OFF:
		return (c as Label).max_lines_visible > 0 and (c as Label).get_line_count() > (c as Label).max_lines_visible
	if not bool(c.get("clip_text")) and int(c.get("text_overrun_behavior")) == TextServer.OVERRUN_NO_TRIMMING:
		return false
	var wide := 0.0
	for line in String(text).split("\n"):
		wide = maxf(wide, c.get_theme_font(&"font").get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, c.get_theme_font_size(&"font_size")).x)
	return wide > c.size.x + 1.0
