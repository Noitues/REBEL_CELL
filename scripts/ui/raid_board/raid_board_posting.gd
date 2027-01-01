class_name RaidBoardPosting
extends RaidBoardPart
## Somebody goes there (board crew_post): a person in hand is a sign without light; set down on a post it falls on it and their light shoots up.
## What they bring lands in the hand. After the last one the posts nobody took go out, the cards wake one after another and START comes on. Its
## numbers and its list are in content/config/raid_shots/hand.tres.

const READY := &"CREW_READY"
## The dashes of the ring round an empty post, its size (shares of the sign's), and how fast that of the raided site turns.
const DASHES := 8
const RING := 1.4
const TURNS := 0.6
## The cone of light they would stand in (shares of the sign's size).
const CONE := Vector2(0.8, 2.4)

var _held := ""  # who is in hand, as this part saw it last
var _at := Vector2.INF
var _over := -1  # the place they are held over
var _over_in: Dictionary = {}
var _pick := 1.0
var _picked_at := Vector2.INF
var _going: Dictionary = {}  # site -> {t: seconds since the sign set off (less than 0: not yet), from: px, takes: seconds it is on its way}
var _leans: Dictionary = {}  # site -> how far its light leans aside (radians)
var _sunk: Dictionary = {}  # site -> how far its light is down while its person is in hand
var _gifts: Array[Dictionary] = []  # {kind, from: px, t}
var _ghosts: Array[Dictionary] = []  # posts at the edge of the map that are not there any more: {i, at, who}
var _flashes: Dictionary = {}  # who did something -> seconds since their light answered
var _out := INF  # seconds since they go out
var _wakes := INF  # seconds since the hand wakes
var _ready := true
var _t := 0.0
var _heard: RaidBoardCard
var _top: Control
var _topped := false  # something was drawn there


func _n(key: StringName) -> float:
	return view.look.number(key)


func opening(_model: RaidBoardModel) -> void:
	_held = ""
	_at = Vector2.INF
	_ready = true
	_flashes.clear()
	_rest()
	if _top == null:
		_top = Control.new()
		_top.name = "PeopleOverPanels"
		_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		view.add_child(_top)
		_top.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		view.move_child(_top, view._hud.get_index() + 1)
		_top.draw.connect(_draw_top)


## All of it has happened.
func _rest() -> void:
	_going.clear()
	_sunk.clear()
	_gifts.clear()
	_ghosts.clear()
	_out = INF
	_wakes = INF
	if _ready:
		return
	_ready = true
	for card: RaidBoardCard in view.cards.values():
		card.asleep = false
	view.go.visible = true
	view.go.modulate.a = 1.0


## The light of `who` answers: once from its foot to its top, their photo with it.
func flash(who: String) -> void:
	_flashes[who] = 0.0


## Where the sign over the light of `who` is (px); INF: it is not on the screen.
func light_of(who: String) -> Vector2:
	for q in _posts():
		if q["who"] == who:
			var k := view.marks.k()
			var scale := view.look.beacon_px * k / 100.0
			return _sign_at(view.marks.foot_of(q["i"], q["at"]), scale, _leans.get(q["i"], 0.0))
	return Vector2.INF


## Where the sign of the light over `foot` is (px) when it leans by `lean` (radians).
func _sign_at(foot: Vector2, scale: float, lean: float) -> Vector2:
	return foot + Vector2(0, -(RaidBeaconLayer.PAD_PX.y - (RaidBoardBeacon.SIGN_TOP + RaidBoardBeacon.CONE_TOP) * 0.5) * scale).rotated(lean)


## How far the light over `foot` has to lean so that its sign is not on the `ways` they take: not at all, to the right, to the left.
func _wants_lean(foot: Vector2, ways: Array[PackedVector2Array]) -> float:
	var k := view.marks.k()
	var lean := deg_to_rad(_n(&"POST_LEAN"))
	for a: float in [0.0, lean, -lean]:
		if RaidBoardRoute.off_lines(_sign_at(foot, view.look.beacon_px * k / 100.0, a), ways) >= _n(&"POST_LEAN_CLEAR") * k:
			return a
	return 0.0


func _lean_all(delta: float) -> void:
	if view.stage.near() > 0.5:
		return  # the way is not seen down there
	var ways := view.marks.route.ahead()
	for q in _posts():
		if q["who"] != "":
			var wants := _wants_lean(view.marks.foot_of(q["i"], q["at"]), ways)
			view.marks.lamp_leans[q["i"]] = wants  # the crowds keep off it
			_leans[q["i"]] = wants if Settings.reduce_motion or not _leans.has(q["i"]) else move_toward(_leans[q["i"]], wants, deg_to_rad(_n(&"POST_LEAN")) * delta / _n(&"POST_LEAN_SECONDS"))


func takes(what: StringName) -> bool:
	return what == POSTS


## The posts wait at the edge of the map only while the crew goes there: where they are now is kept for when they go out.
func shows(before: Dictionary, frame: Dictionary, jump: bool) -> void:
	_rest()
	if jump or before.is_empty() or Settings.reduce_motion or before["phase"] != "crew" or frame["phase"] != "plan":
		return
	for q in _posts():
		if _city(q["i"]).distance_to(q["at"]) > 1.0:  # it waited at the edge
			q["who"] = RaidBoardModel.who_at(frame, q["i"])
			_ghosts.append(q)


func shown(before: Dictionary, frame: Dictionary, jump: bool) -> void:
	if jump or before.is_empty() or Settings.reduce_motion or frame["did"] != "post":
		return
	var had := {}
	for q: Array in before["posts"]:
		had[q[0]] = int(q[1])
	var n := 0
	for q: Array in frame["posts"]:
		var site := int(q[1])
		if had.get(q[0], -1) == site:
			continue
		var from := _at
		var takes := _n(&"POST_DROP")
		if had.has(q[0]) and _held != q[0]:  # they change places
			from = _pixel(had[q[0]])
			takes = _n(&"POST_CROSS")
		elif from == Vector2.INF or _held != q[0]:
			from = _row(q[0])
			takes = _n(&"POST_CROSS")
		_going[site] = {"t": -n * _n(&"POST_APART"), "from": from, "takes": takes}
		n += 1
		if n == 1:
			_bring(before, frame, site)
	if before["phase"] == "crew" and frame["phase"] == "plan":
		_wait()


## What the person at `site` brings flies to its card.
func _bring(before: Dictionary, frame: Dictionary, site: int) -> void:
	for kind: String in view.cards:
		if RaidBoardRound._stock(frame, kind) > RaidBoardRound._stock(before, kind):
			_gifts.append({"kind": kind, "from": _pixel(site), "t": 0.0})
			(view.cards[kind] as RaidBoardCard).gift(_n(&"GIFT"), _n(&"GIFT_SHOWS"))


## The last one is on the way: the hand and START come after that.
func _wait() -> void:
	_ready = false
	view.go.visible = false
	for card: RaidBoardCard in view.cards.values():
		card.asleep = true
	if _heard != view.cards["WALL"]:
		_heard = view.cards["WALL"]
		for card: RaidBoardCard in view.cards.values():
			card.pressed.connect(_rest)
	view.cues.begin(view.look.list(READY))


func cue(q: Dictionary) -> void:
	if _ready:
		return
	match q.get("what", ""):
		"posts_dark":
			_out = 0.0
		"wake":
			_wakes = 0.0
		"ready":
			_ready = true
			view.go.visible = true
			view.go.modulate.a = 1.0
			view.go.slap()


## A press shows all of it, and counts as what it was meant for.
func pressed() -> bool:
	if not _ready:
		_rest()
	return false


func finishes() -> void:
	_rest()


func advance(delta: float) -> void:
	if not Settings.reduce_effects:
		_t += delta
	_see_hand(delta)
	if not view.marks.rests():
		_lean_all(delta)
	for who: String in _flashes.keys():
		_flashes[who] = float(_flashes[who]) + delta
		if float(_flashes[who]) >= (_n(&"POWER_STILL") if Settings.reduce_motion else _n(&"POWER_FLASH") + _n(&"POWER_FADES")):
			_flashes.erase(who)
	for q: Dictionary in _going.values():
		q["t"] = float(q["t"]) + delta
	for q in _gifts:
		q["t"] = float(q["t"]) + delta
	_gifts = _gifts.filter(func(q: Dictionary) -> bool: return float(q["t"]) < _n(&"GIFT"))
	_out += delta
	if _out != INF and _out > _n(&"POST_OUT"):
		_ghosts.clear()
	if _wakes != INF:
		_wakes += delta
		var i := 0
		for card: RaidBoardCard in view.cards.values():
			if card.asleep and _wakes >= i * _n(&"WAKE_APART"):
				card.asleep = false
			i += 1
	var on_top := not _going.is_empty() or not _flashes.is_empty() or not _gifts.is_empty() or _held != ""
	if on_top or _topped:
		_top.queue_redraw()
	_topped = on_top


# --- in hand --------------------------------------------------------------------------------

func _see_hand(delta: float) -> void:
	var hands := view.marks.hands
	var who := hands.person if hands.held == RaidBoardHands.POST else ""
	if who != _held:
		_pick = 0.0 if not Settings.reduce_motion else 1.0
		_picked_at = _row(who)
		_held = who
	_at = Vector2.INF
	_tell_change(who)
	if who != "":
		_pick = minf(1.0, _pick + delta / _n(&"PICK"))
		_at = _picked_at.lerp(view.marks.carried if view.marks.carried != Vector2.INF else _picked_at, 1.0 - pow(1.0 - _pick, 2.0))
	var step := delta / _n(&"POST_SINK") if not Settings.reduce_motion else 1.0
	for q in _posts() if who != "" or not _sunk.is_empty() else ([] as Array[Dictionary]):
		var down := float(who != "" and q["who"] == who)
		if down > 0.0 or _sunk.has(q["i"]):
			_sunk[q["i"]] = move_toward(float(_sunk.get(q["i"], 0.0)), down, step)
			if _sunk[q["i"]] <= 0.0:
				_sunk.erase(q["i"])


## While `who` is held over a place the cards say what they would be then: what goes, and what comes. What a post changes the rules have worked out with the frame.
func _tell_change(who: String) -> void:
	var aim: Dictionary = view.marks.pointed
	var over := int(aim["id"]) if who != "" and aim.get("what", "") == "site" and aim.get("ok", false) else -1
	var frame := view.marks.frame()
	if over == _over and is_same(frame, _over_in):
		return
	_over = over
	_over_in = frame
	var then: Dictionary = ((frame.get("would", {}) as Dictionary).get(who, {}) as Dictionary).get(str(over), {})
	for kind: String in view.cards:
		var n := RaidBoardCard.NO_CHANGE
		if not then.is_empty():
			n = int(then["roadblocks"]) if kind == RaidBoardHands.WALL else int((then["traps"] as Dictionary).get(kind, 0))
		(view.cards[kind] as RaidBoardCard).would = n if n != RaidBoardHands.count(frame, kind) else RaidBoardCard.NO_CHANGE


## Where the photo of `sign` has their face.
func _row(sign: String) -> Vector2:
	var row: Button = view.crew.rows.get(sign) if view.crew != null else null
	return row.get_global_rect().position - view.global_position + RaidBoardCrew.PHOTO * Vector2(0.5, 0.4) if row != null else Vector2.INF


func _class_of(sign: String) -> String:
	for q: Dictionary in view.model.data["crew"]:
		if q["sign"] == sign:
			return q["cls"]
	return ""


# --- the posts ------------------------------------------------------------------------------

## Site `i` on the map, on the screen, wherever its post waits.
func _city(i: int) -> Vector2:
	var q: Dictionary = view.model.data["sites"][i]
	return view.stage.pixel(Vector2(q["x"], q["y"]))


## Where the post at site `i` is now.
func _pixel(i: int) -> Vector2:
	for q in _ghosts:
		if int(q["i"]) == i:
			return q["at"]
	return view.marks.site_pixel(i)


## What stands on the map: {i, at: px, who, open: nobody is there yet}, and those at its edge that go out: {ghost: how much of it is left}.
func _posts() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var marks := view.marks
	var frame := marks.frame()
	if frame.is_empty():
		return out
	var r := view.look.site_px * marks.k()
	var room := Rect2(Vector2.ZERO, view.size).grow(-r)
	var places := {}
	for p: Dictionary in view.model.data["places"]:
		places[int(p["site"])] = p["must"]
	var aimed := {}
	for i in (view.model.data["targets"] as Array).size():
		aimed[view.model.data["targets"][i]["name"]] = i
	var sites: Array = view.model.data["sites"]
	for i in sites.size():
		var which := int(aimed.get(sites[i]["name"], -1))
		if marks.missing.has(RaidBoardMarks.PIECES) and which < 0 or which >= 0 and marks.houses.has(which) and view.stage.near() > 0.5:
			continue
		var crewing: bool = frame["phase"] == "crew" and places.has(i) and not marks.missing.has(RaidBoardMarks.POSTS)
		var who := RaidBoardModel.who_at(frame, i)
		var at := marks.site_pixel(i) if crewing else marks.site_pixel(i) + marks._lift()
		if who == "" and not crewing or not room.has_point(at):
			continue
		if which >= 0 and (marks._over_now or marks._lost.has(which)):
			continue
		if which < 0 and not crewing and marks.keep_clear.any(func(r2: Rect2) -> bool: return r2.grow(r).has_point(at)):
			continue
		out.append({"i": i, "at": at, "who": who, "open": who == "", "must": places.get(i, false)})
	for q in _ghosts:
		out.append(q.merged({"ghost": 1.0 - clampf(_out / _n(&"POST_OUT"), 0.0, 1.0) if _out != INF else 1.0}, true))
	return out


func beats(layer: StringName) -> int:
	return RaidBoardLayer.BEATS if layer == &"pieces" else RaidBoardLayer.STILL


func draws(layer: StringName, on: Control) -> void:
	if layer != &"pieces" or view.stage.near() > 0.95:
		return
	for q in _posts():
		var k := view.marks.k()
		var beat := 1.0 + view.marks.beat_of(q["i"])
		var r := view.marks.site_r(q["i"]) * beat
		var left: float = q.get("ghost", 1.0)
		if q["who"] != "":
			_person(on, q, r, beat, left)
		else:
			_empty(on, q["at"], r, q["must"], left)
		if q.has("ghost"):
			_sign(on, q["i"], q["at"], r, left)


## The light of whoever is at post `q`: on its way, going up, or there.
func _person(on: Control, q: Dictionary, r: float, beat: float, alpha: float) -> void:
	var cls := _class_of(q["who"])
	var tex := RaidBeaconLayer.strip(view.look.beacon_of.get(StringName(cls), &""))
	if tex == null:
		return
	var at := view.marks.foot_of(q["i"], q["at"])
	var scale := view.look.beacon_px * view.marks.k() / 100.0 * beat
	var rise := 1.0 - float(_sunk.get(q["i"], 0.0))
	var tag := rise
	var flare := 0.0
	if _going.has(q["i"]):
		var go: Dictionary = _going[q["i"]]
		var t := float(go["t"]) - float(go["takes"])
		if t < 0.0:
			_empty(on, q["at"], r, false, alpha)
			return  # its sign is over everything
		rise = 1.0 - pow(1.0 - clampf(t / _n(&"POST_RISE"), 0.0, 1.0), 3.0)
		tag = clampf((t - _n(&"POST_RISE")) / _n(&"POST_TAG"), 0.0, 1.0)
		flare = 1.0 - clampf((t - _n(&"POST_RISE") * 0.5) / _n(&"POST_BRIGHT"), 0.0, 1.0)
		var closed := clampf(t / _n(&"POST_RING"), 0.0, 1.0)
		var fades := 1.0 - clampf((t - _n(&"POST_RISE") - _n(&"POST_TAG")) / _n(&"POST_OUT"), 0.0, 1.0)
		if fades > 0.0:
			_ring(on, q["at"], r, 0.0, closed, alpha * fades)
	if rise <= 0.0:  # they are in hand: the post is theirs, but empty
		_empty(on, q["at"], r, false, alpha)
		return
	var lean: float = _leans.get(q["i"], 0.0)
	on.draw_set_transform(at, lean)
	RaidBoardBeacon.light(on, tex, Vector2.ZERO, scale, RaidBeaconLayer.frame_at(view.marks._t), rise, flare, alpha)
	if _flashes.has(q["who"]):
		var up := 1.0 if Settings.reduce_motion else clampf(float(_flashes[q["who"]]) / _n(&"POWER_FLASH"), 0.0, 1.0)
		RaidBoardBeacon.answer(on, Vector2.ZERO, scale, up, _fades(q["who"]), Palette.class_accent(view.look.beacon_hue.get(StringName(cls), &"")))
	on.draw_set_transform(Vector2.ZERO)
	if tag > 0.0:
		var beside := maxf(0.0, _sign_at(at, scale, lean).x - at.x)
		view.marks._name(view.marks.tag_of(q["i"], at, beside), q["who"], Color(view.look.border, tag * alpha))


## How much of the answer of `who` is still seen.
func _fades(who: String) -> float:
	return 1.0 if Settings.reduce_motion else 1.0 - clampf((float(_flashes[who]) - _n(&"POWER_FLASH")) / _n(&"POWER_FADES"), 0.0, 1.0)


func _empty(on: Control, at: Vector2, r: float, turns: bool, alpha: float) -> void:
	_ring(on, at, r, _t * TURNS if turns else 0.0, 0.0, alpha)
	on.draw_colored_polygon(PackedVector2Array([at, at + Vector2(-CONE.x, -CONE.y) * r, at + Vector2(CONE.x, -CONE.y) * r]), Color(view.look.border, 0.16 * alpha))


## The ring round a post: dashes that meet as it is taken (`closed`, 0 to 1).
func _ring(on: Control, at: Vector2, r: float, turn: float, closed: float, alpha: float) -> void:
	for i in DASHES:
		on.draw_arc(at, r * RING, turn + TAU * i / DASHES, turn + TAU * (i + lerpf(0.55, 1.0, closed)) / DASHES, 6, Color(view.look.border, alpha), 3.0 * view.marks.k(), true)


## The sign of a site at the edge of the map that goes out.
func _sign(on: Control, i: int, at: Vector2, r: float, alpha: float) -> void:
	var q: Dictionary = view.model.data["sites"][i]
	var k := view.marks.k()
	on.draw_circle(at + Vector2(0, 4) * k, r, Color(Palette.VINYL_EXTRUDE, alpha), true, -1.0, true)
	on.draw_circle(at, r, Color(Palette.STICKER_DIE_CUT, alpha), true, -1.0, true)
	on.draw_circle(at, r * 0.86, Color(Palette.CELL_PINK if q["kind"] == "HQ" else view.look.border, alpha), true, -1.0, true)
	RaidBoardGlyphs.site(on, q["kind"], at, r * 0.56, Color(Palette.VINYL_INK, alpha))
	if alpha > 0.6:
		view.marks._name(at + Vector2(0, r * 2.05), q["name"], Color(Palette.TEXT_HI, alpha))


## Whoever is in hand or on the way to a post, and what they bring.
func _draw_top() -> void:
	if view.model == null:
		return
	var k := view.marks.k()
	var r := view.look.beacon_px * RaidBoardBeacon.PLATE * k
	for q in _posts():
		if not _going.has(q["i"]) or q["who"] == "":
			continue
		var go: Dictionary = _going[q["i"]]
		var share := clampf(float(go["t"]) / float(go["takes"]), 0.0, 1.0)
		if float(go["t"]) >= 0.0 and share < 1.0:
			var from: Vector2 = go["from"]
			RaidBoardBeacon.plate(_top, _class_of(q["who"]), from.lerp(view.marks.foot_of(q["i"], q["at"]), share * share), r * lerpf(1.3, 0.9, share), k)
	for who: String in _flashes:
		var row: Button = view.crew.rows.get(who) if view.crew != null else null
		if row != null and row.is_visible_in_tree():
			_top.draw_rect(Rect2(row.get_global_rect().position - view.global_position, row.size), Color(Palette.class_accent(view.look.beacon_hue.get(StringName(_class_of(who)), &"")), 0.55 * _fades(who)))
	for q in _gifts:
		var share := (float(q["t"]) - _n(&"GIFT") + _n(&"GIFT_FLY")) / _n(&"GIFT_FLY")
		if share <= 0.0:
			continue
		var card: RaidBoardCard = view.cards[q["kind"]]
		var to := card.get_global_rect().get_center() - view.global_position + Vector2(0, RaidBoardCard.SIZE.y * 0.5 - RaidBoardCard.PIP.y)
		var at: Vector2 = (q["from"] as Vector2).lerp(to, share * share)
		var tone := view.look.border if q["kind"] == "WALL" else view.look.trap_color(q["kind"])
		for i in 5:  # it leaves a short trail
			var back := maxf(0.0, share - i * 0.05)
			_top.draw_circle((q["from"] as Vector2).lerp(to, back * back), RaidBoardCard.PIP.x * (1.8 - i * 0.25), Color(tone, 1.0 - i * 0.2), true, -1.0, true)
		_top.draw_arc(at, RaidBoardCard.PIP.x * 2.2, 0, TAU, 16, Palette.STICKER_DIE_CUT, 1.5, true)
	if _held != "" and _at != Vector2.INF:
		RaidBoardBeacon.plate(_top, _class_of(_held), _at, r * 1.3, k)
