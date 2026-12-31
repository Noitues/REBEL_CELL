class_name RaidBoardPlacing
extends RaidBoardPart
## A piece in hand (board plan_place): it lifts off its card with a corner up, the streets that may take it shine, near a place it is drawn there,
## and once it is down their line answers. What was placed this round keeps a corner up until START: it can still go back to its card. Its numbers
## are in content/config/raid_shots/hand.tres.

## What is lit while nothing or a person is in hand.
const NONE: Array[int] = []

var _held := ""  # what is in hand, as this part saw it last
var _from := -1
var _changed := false  # a frame came since then: what is gone from the hand went on the map
var _asked := []  # what the lit streets were asked for
var _corners: Array[int] = []
var _streets: Array[int] = []
var _least := 1.0
var _lit := 0.0  # how far they shine
var _at := Vector2.INF  # where the piece in hand is (px)
var _pick := 1.0  # how far it has come from where it lay
var _picked_at := Vector2.INF
var _pull := 0.0  # how far its place draws it
var _spot := Vector2.INF
var _since := INF  # seconds since the frame came
var _fresh: Dictionary = {}  # corners ("c12") and streets ("s13") that came with it
var _flights: Array[Dictionary] = []  # what goes back: {what, from, to: Callable, t, off: seconds it peels first, takes, big}
var _no: Dictionary = {}  # the place that was refused
var _no_since := 0.0
var _top: Control  # over the cards: what comes from them and goes back
var _pencil: PencilSet
var _under: Control  # over the units, under the pencil's ring and slash


func _n(key: StringName) -> float:
	return view.look.number(key)


func opening(_model: RaidBoardModel) -> void:
	_held = ""
	_from = -1
	_asked = []
	_lit = 0.0
	_at = Vector2.INF
	_flights.clear()
	_fresh.clear()
	_since = INF
	_no = {}
	view.hushed = 1.0
	if _top == null:
		_top = Control.new()
		_top.name = "HandOverCards"
		_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		view.add_child(_top)
		_top.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		view.move_child(_top, view._hud.get_index() + 1)
		_top.draw.connect(_draw_top)
		_under = Control.new()
		_under.name = "Held"
		_under.mouse_filter = Control.MOUSE_FILTER_IGNORE
		view.marks.add_child(_under)
		_under.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		view.marks.move_child(_under, view.marks._call.get_index())
		_under.draw.connect(func() -> void:
			if view.model != null and _under_the_pencil():
				_draw_held(_under))
		_pencil = PencilSet.under(view.marks)


func takes(what: StringName) -> bool:
	return what in [SLOTS, HAND]


func shows(_before: Dictionary, _frame: Dictionary, _jump: bool) -> void:
	_changed = true


func shown(before: Dictionary, frame: Dictionary, jump: bool) -> void:
	_fresh.clear()
	_flights.clear()
	_since = INF
	if jump or before.is_empty() or Settings.reduce_motion:
		return
	_since = 0.0
	for key: String in placed(frame):
		if not placed(before).has(key):
			_fresh[key] = true
	if not _fresh.is_empty() and view.marks.hands.held == _held and not _held in ["", RaidBoardHands.POST]:  # the next one of it comes along
		_pick = 0.0
		_pull = 0.0
		_picked_at = _home(_held, -1)
	if frame["did"] == "rerouted":  # it was carried there, not thrown away
		view.marks._peels.clear()
	if frame["did"] == "taken_back":
		_take_back(before, frame)
	_top.queue_redraw()
	_under.queue_redraw()


## Their line waits for the slap, or until the piece is off the street.
func waits(before: Dictionary, frame: Dictionary) -> Dictionary:
	if before.is_empty() or before["routes"] == frame["routes"]:
		return {}
	match frame["did"]:
		"roadblock":
			return {"line": _n(&"LINE_AFTER")}
		"moved":
			return {"line": _n(&"WALL_DRIVE") + _n(&"LINE_AFTER")}
		"taken_back":
			return {"line": _n(&"LINE_BACK")}
		"gate":
			return {"line": _n(&"GATE_LINE")}
		"feature":  # a bridge that went up
			if (frame["closed_streets"] as Array).size() > (before["closed_streets"] as Array).size():
				return {"line": _n(&"BRIDGE_LINE")}
	return {}


## What may still be taken off in frame `f`: its corners as "c12", its streets as "s13".
static func placed(f: Dictionary) -> Dictionary:
	var out := {}
	if f.get("phase", "") != "plan":
		return out
	var q: Dictionary = f.get("placed", {})
	for n: float in q.get("traps", []):
		out["c%d" % int(n)] = true
	for e: float in q.get("roadblocks", []):
		out["s%d" % int(e)] = true
	return out


## How far the corner of placed piece `key` stands up now.
func curl_of(key: String) -> float:
	if not placed(view.marks.frame()).has(key):
		return 0.0
	if not _fresh.has(key):
		return _n(&"CURL")
	return _n(&"CURL") * smoothstep(0.0, 1.0, (_since - view.look.slap_seconds) / _n(&"CURL_UP"))


func sticker(t: Dictionary) -> Dictionary:
	var curl := curl_of("c%d" % int(t["corner"]))
	return {"curl": curl} if curl > 0.0 else {}


func refused(target: Dictionary) -> void:
	_no = target
	_no_since = 0.0


func finishes() -> void:
	_flights.clear()
	_since = INF


func advance(delta: float) -> void:
	_since += delta
	_no_since += delta
	_see_hand()
	_light(delta)
	_follow(delta)
	for q in _flights:
		q["t"] += delta
	_flights = _flights.filter(func(q: Dictionary) -> bool: return float(q["t"]) < float(q["off"]) + float(q["takes"]))
	_strike_again()
	_top.queue_redraw()
	_under.queue_redraw()


# --- in hand --------------------------------------------------------------------------------

## Something was taken in hand, changed for another piece, or put away.
func _see_hand() -> void:
	var hands := view.marks.hands
	if hands.held == _held and hands.from == _from:
		_changed = false
		return
	var still := Settings.reduce_motion
	if _held != "" and _held != RaidBoardHands.POST and hands.held != _held and not _changed and _at != Vector2.INF and not still:
		_flights.append({"what": _kind(_held, _from), "from": _at, "to": _home.bind(_held, _from), "t": 0.0, "off": 0.0, "takes": _n(&"AWAY"), "big": _n(&"HAND_BIG")})
	_held = hands.held
	_from = hands.from
	_changed = false
	_pull = 0.0
	_pick = 1.0 if still else 0.0
	_picked_at = _home(_held, _from)
	_at = _picked_at if _held != "" else Vector2.INF


## Where piece `what` lies when it is not in hand: its card, or the place it was lifted from.
func _home(what: String, from: int) -> Vector2:
	if from >= 0 and what == RaidBoardHands.REROUTE:
		return view.stage.pixel(view.model.corners[from])
	if from >= 0 and what in [RaidBoardHands.DRIVE, RaidBoardHands.YARD]:
		return view.stage.pixel(view.model.middle(from)[0])
	var card: RaidBoardCard = view.cards.get(what, view.extra_cards.get(what))
	return (card.get_global_rect().get_center() - view.global_position) if card != null else Vector2.INF


## The sticker that shows piece `what` in hand.
func _kind(what: String, from: int) -> String:
	if what == RaidBoardHands.DRIVE:
		return RaidBoardHands.WALL
	return view.marks.kind_at(from) if what == RaidBoardHands.REROUTE and from >= 0 else what


func _follow(delta: float) -> void:
	if _held == "" or _held == RaidBoardHands.POST:
		return
	var marks := view.marks
	_pick = minf(1.0, _pick + delta / _n(&"PICK"))
	var near: bool = marks.pointed["ok"] and marks.carried != Vector2.INF and not marks.pointed.has("move")
	if near:
		_spot = marks.spot_of(marks.pointed)
	_pull = float(near) if Settings.reduce_motion else move_toward(_pull, float(near), delta / _n(&"MAGNET_SECONDS"))
	if _held == RaidBoardHands.YARD and _from >= 0:  # it hangs over its street; the pointer chooses the roadblock that goes
		_at = _home(_held, _from)
	elif marks.carried == Vector2.INF:  # it lies on its card, which may only just have come
		_picked_at = _home(_held, _from)
		_at = _picked_at
	else:
		var to := marks.carried
		if marks.pointed.has("move"):  # what lies there stays in sight
			to += Vector2.ONE * _n(&"HAND_ASIDE") * marks.k()
		if _pull > 0.0:
			to = to.lerp(_spot, _n(&"MAGNET") * smoothstep(0.0, 1.0, _pull))
		_at = _picked_at.lerp(to, 1.0 - pow(1.0 - _pick, 2.0))


## The streets that may take what is in hand shine, all others and the panels step back.
func _light(delta: float) -> void:
	var on := _held != ""
	if on:
		var asked := [_held, _from, view.marks.frame()["step"], view._index]
		if asked != _asked:
			_asked = asked
			_choose()
	view.hushed = _n(&"HUSHED") if on else 1.0
	if not on and _lit <= 0.0:
		return
	_lit = float(on) if Settings.reduce_motion else move_toward(_lit, float(on), delta / _n(&"LIT"))
	view.stage.light_ways(_corners, _streets, smoothstep(0.0, 1.0, _lit), _least, _n(&"LIT_REACH"))


func _choose() -> void:
	var hands := view.marks.hands
	var frame := view.marks.frame()
	_corners = NONE
	_streets = NONE
	_least = _n(&"LIT_LEAST")
	match _held:
		RaidBoardHands.POST:
			_least = _n(&"LIT_POST")
		RaidBoardHands.WALL, RaidBoardHands.DRIVE, RaidBoardHands.YARD:
			_streets = hands.streets(frame)
		_:
			_corners = hands.corners(frame)


# --- on the map -----------------------------------------------------------------------------

## A piece goes back: it peels off, flies to its card, and is there again.
func _take_back(before: Dictionary, frame: Dictionary) -> void:
	var had := placed(before)
	var has := placed(frame)
	for key: String in had:
		if has.has(key):
			continue
		var id := int(key.substr(1))
		var wall := key.begins_with("s")
		var what := RaidBoardHands.WALL
		if not wall:
			for t: Dictionary in before["traps"]:
				if int(t["corner"]) == id:
					what = t["kind"]
			view.marks._peels = view.marks._peels.filter(func(q: Dictionary) -> bool: return int(q["corner"]) != id)  # it is not thrown away
		var from := view.stage.pixel(view.model.middle(id)[0] if wall else view.model.corners[id])
		_flights.append({"what": what, "from": from, "to": _home.bind(what, -1), "t": 0.0, "off": _n(&"OFF"), "takes": _n(&"FLY"), "big": 1.0, "street": id if wall else -1})
		var card: RaidBoardCard = view.cards.get(what)
		if card != null:
			card.come_late(_n(&"OFF") + _n(&"FLY"))


## A click where it may not go: the slash strikes a second time, and both stay while the pointer is there.
func _strike_again() -> void:
	if _no.is_empty():
		return
	if view.marks.pointed != _no or view.marks.hands.held == "":
		_no = {}
		_pencil.begin()
		_pencil.end()
		return
	var r := view.look.trap_px * RaidBoardMarks.BAD_R * view.marks.k()
	var at := view.marks.spot_of(_no) + Vector2(_n(&"HIT_PX"), _n(&"HIT_PX")) * view.marks.k()
	_pencil.begin()
	_pencil.stroke("hit", [PackedVector2Array([at + Vector2(-r, r), at, at + Vector2(r, -r)])] as Array[PackedVector2Array], GreasePencilMark.Ink.THREAT, 1.0 if Settings.reduce_motion else clampf(_no_since / _n(&"HIT_SECONDS"), 0.0, 1.0), 0.0, false, 8, true)
	_pencil.end()


func draws(layer: StringName, on: Control) -> void:
	if layer != &"over" or view.marks.frame().is_empty():
		return
	var k := view.marks.k()
	var share := 1.0 - view.stage.near()
	for key: String in placed(view.marks.frame()) if share > 0.05 else {}:
		if key.begins_with("s"):
			var q := _street(int(key.substr(1)))
			RaidBoardHandMarks.fold(on, q[0], q[1], view.look.barrier_px * k * share, curl_of(key), k * share)
	if _held == RaidBoardHands.DRIVE:
		var q := _street(_from)
		RaidBoardWallMarks.print_of(on, q[0], q[1], view.look.barrier_px * k * share, 0.0, view.look.border, k)


## Over a place the pencil's ring and slash are drawn over the piece; elsewhere it is over the cards.
func _under_the_pencil() -> bool:
	return view.marks.pointed["what"] != "" and _pick >= 1.0


func _draw_top() -> void:
	if view.model == null:
		return
	if not _under_the_pencil():
		_draw_held(_top)
	for q in _flights:
		var peel := 1.0 if float(q["off"]) <= 0.0 else clampf(float(q["t"]) / float(q["off"]), 0.0, 1.0)
		var share := clampf((float(q["t"]) - float(q["off"])) / float(q["takes"]), 0.0, 1.0)
		var way := share * share * (3.0 - 2.0 * share)
		var from: Vector2 = q["from"]
		var to: Vector2 = (q["to"] as Callable).call()
		if to == Vector2.INF:
			continue
		var at := from.lerp(to, way) + Vector2.UP * from.distance_to(to) * _n(&"FLY_HIGH") * sin(way * PI) * float(float(q["off"]) > 0.0)
		at += Vector2.UP * view.look.trap_px * 0.5 * view.marks.k() * peel * (1.0 - share)
		_piece(_top, q["what"], at, lerpf(float(q["big"]), _n(&"HAND_NEAR"), peel * share), peel, lerpf(_n(&"CURL"), _n(&"HAND_CURL"), peel), _street(int(q["street"]))[1] if int(q.get("street", -1)) >= 0 and share <= 0.0 else Vector2.UP)


func _draw_held(on: CanvasItem) -> void:
	if _held == "" or _held == RaidBoardHands.POST or _at == Vector2.INF:
		return
	var pull := smoothstep(0.0, 1.0, _pull)
	var dir := Vector2.UP
	if view.marks.pointed["what"] == "street" and _pull > 0.0:  # it turns into its street
		var way := _street(int(view.marks.pointed["id"]))[1]
		dir = Vector2.from_angle(lerp_angle(dir.angle(), way.angle() if way.dot(dir) >= 0.0 else (-way).angle(), pull))
	_piece(on, _kind(_held, _from), _at, lerpf(_n(&"HAND_BIG"), _n(&"HAND_NEAR"), pull), 1.0 - 0.5 * pull, _n(&"HAND_CURL"), dir)


func _piece(on: CanvasItem, what: String, at: Vector2, big: float, lift: float, curl: float, dir: Vector2) -> void:
	var k := view.marks.k()
	if what == RaidBoardHands.WALL:
		var long := view.look.barrier_px * k * big
		RaidBoardHandMarks.bar(on, at, dir, long, stripes(), view.look.border, lift, k)
		RaidBoardHandMarks.fold(on, at, dir.rotated(RaidBoardHandMarks.TILT * lift), long, curl, k)
		return
	var tone := view.look.trap_color(what) if view.cards.has(what) else view.look.piece_color(what)
	RaidBoardGlyphs.trap_sticker(on, what, at, view.look.trap_px * k * big, tone, lift, curl)


## As many stripes as RaidBoardRams gives a whole roadblock.
func stripes() -> int:
	for p in view._parts:
		if p is RaidBoardRams:
			return (p as RaidBoardRams).stripes()
	return 1


## Where the middle of street `e` is on the screen, and the way it runs there.
func _street(e: int) -> Array[Vector2]:
	var m := view.model.middle(e)
	var at := view.stage.pixel(m[0])
	return [at, (view.stage.pixel(m[0] + m[1] * 10.0) - at).normalized()]
