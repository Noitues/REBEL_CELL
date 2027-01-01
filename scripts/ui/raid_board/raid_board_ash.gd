class_name RaidBoardAsh
extends RaidBoardPart
## One card is burned, for good (board burn_card): it burns from its foot up, its ash and sparks fly in one arc to where it acts, and what it does
## begins where they land. Until then the board shows the frame before. The picture is paper ash; digits come only when KILL SWITCH ends somebody.
## Its numbers are in content/config/raid_shots/hand.tres.

const SPIKE := "SPIKE"
const GHOST := "GHOST"
const OVERCLOCK := "OVERCLOCK"
const REWIRE := "REWIRE"
const KILL := "KILL"
## Flakes of ash, every so many of which is a spark; how big a flake and how long a spark is (px).
const FLAKES := 150
const SPARK_EVERY := 3
const FLAKE := Vector2(4.0, 10.0)
const SPARK := 15.0
## So high over the straight line their arc goes (share of its length); how wide they are strewn on the way and where they land (px).
const ARC := 0.16
const STREWN := 44.0
const LANDS := 16.0
## How far a flake drifts up from the fire before it is drawn into the stream (px), and how fast it turns.
const DRIFT := Vector2(46.0, 120.0)
const TURNS := 9.0
## The sparks where it lands.
const HIT_SPARKS := 9
const HIT_FAR := 46.0
const HIT_SECONDS := 0.3
## The digits of whom KILL SWITCH ends: how many, how far they fly and rise (radii of the symbol), how long one is white-hot and shows one digit (seconds).
const DIGITS := 26
const DIGITS_FAR := 4.2
const DIGITS_RISE := 2.2
const DIGIT_HOT := 0.09
const DIGIT_FLIP := 0.12
## The bolt of KILL SWITCH: of so many pieces, that go so far aside (px).
const BOLT := 9
const BOLT_WILD := 46.0

var _id := ""  # the card that burns
var _pressed_id := ""  # what the player has set alight, before its frame comes
var _t := INF  # seconds since it was set alight
var _hit := INF  # seconds since its ash has landed, less than 0: until
var _card := Rect2()
var _targets: Array[Dictionary] = []  # {at: px, after: seconds after the first that this one is reached}
var _delays: Dictionary = {}  # unit id -> the same, for whoever changes with it
var _dies: Dictionary = {}  # whom KILL SWITCH ends
var _died_at := Vector2.INF  # where its symbol was (px)
var _looms: RaidBoardLooming  # that one, large over the map
var _held_by_spikes: Dictionary = {}  # unit id -> the corner where the spikes hold it
var _spikes: RaidBoardSpikes
var _go_waits := false
var _hushed := false
var _top: Control


func _n(key: StringName) -> float:
	return view.look.number(key)


func opening(_model: RaidBoardModel) -> void:
	_rest()
	_pressed_id = ""
	_held_by_spikes.clear()
	if _spikes == null:
		_spikes = RaidBoardSpikes.new(view.look)
		view.burn.burned.connect(func(id: String) -> void: _pressed_id = id)
	_spikes.clear()
	if _top == null:
		_top = Control.new()
		_top.name = "Ash"
		_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		view.add_child(_top)
		_top.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		view.move_child(_top, view._hud.get_index() + 1)
		_top.draw.connect(_draw_top)


## All of it has happened.
func _rest() -> void:
	for id: int in _delays:
		view.marks.sizes.erase(id)
	_t = INF
	_hit = INF
	_id = ""
	_targets.clear()
	_delays.clear()
	_dies = {}
	if _looms != null:
		_looms.queue_free()
		_looms = null
	if _go_waits:
		_go_waits = false
		view.go.visible = view._lets_next(view.phase)
		view.go.modulate.a = 1.0


## Which card brings frame `now` about after `before`: the frames do not say it.
static func card_of(before: Dictionary, now: Dictionary) -> String:
	if int(_extra(now, "fast", 0)) > int(_extra(before, "fast", 0)):
		return OVERCLOCK
	var moves: Variant = RaidBoardHands.extra(now, "reroute")
	if moves is Dictionary and int(moves["left"]) > 0:
		return REWIRE
	for u: Dictionary in now["units"]:
		var was := RaidBoardRams.unit_of(before, int(u["id"]))
		if u["out"] and not was.is_empty() and not was["out"]:
			return KILL
		if not was.is_empty() and int(u["back"]) > int(was["back"]):
			return GHOST
	return SPIKE


static func _extra(f: Dictionary, what: String, or_else: int) -> int:
	var it: Variant = RaidBoardHands.extra(f, what)
	return int(it) if it != null else or_else


func shows(before: Dictionary, frame: Dictionary, jump: bool) -> void:
	_rest()
	_see_spikes(before, frame, jump)
	if jump or before.is_empty() or frame["did"] != "burned" or Settings.reduce_motion or view.what().get("what", "") == RaidBoardEvent.CARD:
		_pressed_id = ""
		return
	_id = _pressed_id if _pressed_id != "" else card_of(before, frame)
	_pressed_id = ""
	_t = 0.0
	_hit = -contact()
	var card: RaidBurnCard = view.burn.cards.get(_id)
	_card = Rect2(view.size.x * 0.5 - RaidBurnCard.SIZE.x * 0.5, view.size.y - RaidBurnRow.OUT.z, RaidBurnCard.SIZE.x, RaidBurnCard.SIZE.y)
	if card != null:
		card.burn_seconds = _burns()
		card.ash = maxf(card.ash, 0.0)
		_card.position = card.get_global_rect().position - view.global_position
	_aim(before, frame)
	_go_waits = view.go.visible
	view.go.visible = false


## Seconds the card is on fire: that of KILL SWITCH stays in the picture until whom it ends lies on the ground.
func _burns() -> float:
	return contact() + _n(&"KILL_FALLS") if _id == KILL else _n(&"ASH_BURN")


## Seconds from the match to where the ash lands.
func contact() -> float:
	return _n(&"ASH_BURN") + _n(&"ASH_FLY")


## The frame waits until the ash is there; whom KILL SWITCH strikes falls first. Their line answers after that.
func waits(before: Dictionary, frame: Dictionary) -> Dictionary:
	if before.is_empty() or frame["did"] != "burned":
		return {}
	var out := {"all": contact() + (_n(&"KILL_DARK") if _id == KILL else 0.0)}
	if before["routes"] != frame["routes"]:
		out["line"] = _n(&"KILL_LINE") if _id == KILL else _n(&"ASH_WAVE")
	return out


## Where it acts, the first of them first: the one nearest to the site they come for.
func _aim(before: Dictionary, frame: Dictionary) -> void:
	var marks := view.marks
	match _id:
		OVERCLOCK:
			_targets.append({"at": _flame(), "after": 0.0})
			return
		REWIRE:
			var i := 0
			for n in _ready_traps(frame):
				_targets.append({"at": marks._at(n), "after": i * _n(&"CURL_APART"), "corner": n})
				i += 1
			return
	var goal := view.model.corners[int(view.model.data["targets"][0]["corner"])]
	var us: Array[Dictionary] = []
	for u: Dictionary in frame["units"]:
		var was := RaidBoardRams.unit_of(before, int(u["id"]))
		if was.is_empty() or was["out"]:
			continue
		var hit: bool = u["out"] if _id == KILL else (int(u["back"]) > int(was["back"]) if _id == GHOST else int(u["hold"]) > int(was["hold"]))
		if hit:
			us.append(was)
	var corners: Array[int] = []
	for u in us:
		var n := int(u["corner"]) if int(u["corner"]) >= 0 else int(view.model.data["entry"])
		if not corners.has(n):
			corners.append(n)
	corners.sort_custom(func(a: int, b: int) -> bool:
		var da := view.model.corners[a].distance_to(goal)
		var db := view.model.corners[b].distance_to(goal)
		return da < db if da != db else a < b)
	for i in corners.size():
		_targets.append({"at": marks._at(corners[i]), "after": _n(&"ASH_WAVE") * i / maxf(1.0, corners.size() - 1.0), "corner": corners[i]})
	for u in us:
		var n := int(u["corner"]) if int(u["corner"]) >= 0 else int(view.model.data["entry"])
		_delays[int(u["id"])] = _targets[corners.find(n)]["after"]
		if _id == KILL:
			_dies = u
			_died_at = marks.beads._seen.get(int(u["id"]), _targets[0]["at"])
			var k := view.size.y / 1080.0
			var safe := view.look.safe * k
			var room := Rect2(Vector2(safe.x, safe.y), view.size - Vector2(safe.x + safe.z, safe.y + safe.w))
			_looms = RaidBoardLooming.new(view.look, u, _died_at, RaidBoardLooming.place(_died_at, view.size.y * _n(&"KILL_LARGE"), room, _signs(int(u["id"])), RaidBoardLooming.TRIED * k))
			_looms.show_behind_parent = true  # the ash flies before it
			_top.add_child(_looms)
			_targets[0]["at"] = _looms.chest()
			_looms.play(0.0, _hit, _n(&"KILL_FALLS"), _n(&"KILL_DARK"), _n(&"KILL_BITS"), 0.0)


## Every sign on the map but that of unit `but` (px), and where the card that burns is: nothing may hide them.
func _signs(but: int) -> Array[Rect2]:
	var marks := view.marks
	var k := marks.k()
	var out: Array[Rect2] = [_card]
	for id: int in marks.beads._seen:
		var u := RaidBoardRams.unit_of(marks.frame(), id)
		if id != but and not u.is_empty() and not u["out"]:
			out.append(Rect2(marks.beads._seen[id], Vector2.ZERO).grow(view.look.unit_px * k))
	for i in (view.model.data["sites"] as Array).size():
		out.append(Rect2(marks.site_pixel(i), Vector2.ZERO).grow(marks.ring_r(i) * 1.5))
	for t: Dictionary in marks.frame()["traps"]:
		out.append(Rect2(marks._at(int(t["corner"])), Vector2.ZERO).grow(view.look.trap_px * k))
	for e: float in marks.frame()["roadblocks"]:
		out.append(Rect2(marks.bar_at(int(e))[0], Vector2.ZERO).grow(view.look.barrier_px * 0.5 * k))
	return out


## The flame at the end of their paper, on the screen.
func _flame() -> Vector2:
	var fuse := view.fuse
	return fuse.get_global_rect().position - view.global_position + fuse.place_of(1.0 - float(fuse._left) / fuse._all)


## The traps REROUTE may move in frame `f`.
func _ready_traps(f: Dictionary) -> Array[int]:
	var out: Array[int] = []
	var it: Variant = RaidBoardHands.extra(f, "reroute")
	if it is Dictionary and int(it["left"]) > 0:
		for q: Array in it["from"]:
			out.append(int(q[0]))
	return out


func shown(_before: Dictionary, frame: Dictionary, _jump: bool) -> void:
	view.fuse.set_doubled(_extra(frame, "fast", 0))
	if _id == "":
		return
	_hit = maxf(_hit, 0.0)
	match _id:
		OVERCLOCK:
			view.fuse.light(true)
			view.fuse.drop(2)
		KILL:
			if not _dies.is_empty():
				view._column.strike_out(int(_dies["id"]))


func pressed() -> bool:
	if _id != "":
		view.land()
		finishes()
	return false


func finishes() -> void:
	_rest()


func advance(delta: float) -> void:
	var ready := view.burn.cards.values().any(func(c: RaidBurnCard) -> bool: return c.ready_to_burn)
	if _id != "":
		_t += delta
		_hit += delta
		_flip()
		if _looms != null:
			_looms.play(RaidBoardBazaar.sprung((_t - _n(&"KILL_RISES")) / _n(&"KILL_RISE")), _hit, _n(&"KILL_FALLS"), _n(&"KILL_DARK"), _n(&"KILL_BITS"), delta)
			if _hit >= _n(&"KILL_FALLS") and _hit - delta < _n(&"KILL_FALLS"):
				view.marks.hits.knock(Vector2(0.0, 1.0), _n(&"KILL_KNOCK"))  # it hits the ground
		if _go_waits and _hit >= _ends() and view.phase == &"run":
			_go_waits = false
			view.go.visible = view._lets_next(view.phase)
			view.go.modulate.a = 1.0
			view.go.slap()
		if _hit >= _ends() + HIT_SECONDS:
			_rest()
		_top.queue_redraw()
	var burns := _id != "" and _hit < _ends()
	if ready or burns:
		_hushed = true
		view.stage.hush_round(Vector2(view.stage.camera.target.x, view.stage.camera.target.z) / view.look.metre, 1.0, _n(&"ASH_HUSH") if burns else _n(&"ASH_READY"))
		view.hushed = (1.0 if _id == OVERCLOCK else _n(&"HUSHED")) if burns else 1.0 - _n(&"ASH_READY")
	elif _hushed:
		_hushed = false
		view.stage.unhush()
	_lay_spikes()


## Seconds after it has landed until all of it is done.
func _ends() -> float:
	var last := 0.0
	for q in _targets:
		last = maxf(last, q["after"])
	return last + (_n(&"KILL_DARK") + _n(&"KILL_BITS") if _id == KILL else _n(&"FLIP") if _id == GHOST else _n(&"SPIKE_OPEN") * 2.0)


## Whoever FALSE ALARM reaches spins once and is hollow on its other side.
func _flip() -> void:
	if _id != GHOST:
		return
	for id: int in _delays:
		var share := clampf((_hit - float(_delays[id])) / _n(&"FLIP"), 0.0, 1.0)
		if share > 0.0 and share < 1.0:
			view.marks.sizes[id] = maxf(0.12, absf(cos(share * PI))) * (1.0 + 0.35 * sin(share * PI))
		else:
			view.marks.sizes.erase(id)


func symbol(u: Dictionary) -> Dictionary:
	var id := int(u["id"])
	if _id == "" or _hit < 0.0 or not _delays.has(id):
		return {}
	var since := _hit - float(_delays[id])
	if since < (_n(&"FLIP") * 0.5 if _id == GHOST else 0.0):
		return {"before": true}
	if _id == SPIKE and since < _n(&"SPIKE_JOLT"):
		return {"by": Vector2.UP * sin(since / _n(&"SPIKE_JOLT") * PI) * _n(&"SPIKE_HOP") * view.marks.k()}
	return {}


## What may be moved lets go of the street: a corner stands up, one trap after another.
func sticker(t: Dictionary) -> Dictionary:
	var ready := _ready_traps(view.marks.frame())
	var n := int(t["corner"])
	if not ready.has(n):
		return {}
	var since := _hit - ready.find(n) * _n(&"CURL_APART") if _id == REWIRE else INF
	var curl := _n(&"REWIRE_CURL") * smoothstep(0.0, 1.0, since / _n(&"CURL_UP"))
	return {"curl": curl} if curl > 0.0 else {}


# --- spikes ---------------------------------------------------------------------------------

## Whom the spikes hold in `frame`: they lie there until the hold is over.
func _see_spikes(before: Dictionary, frame: Dictionary, jump: bool) -> void:
	if jump or before.is_empty():
		_held_by_spikes.clear()
		var frames := view.model.frames
		for i in range(maxi(1, view._index - roundi(_n(&"SPIKE_STEPS"))), view._index + 1):
			_step_spikes(frames[i - 1], frames[i])
	else:
		_step_spikes(before, frame)


func _step_spikes(before: Dictionary, frame: Dictionary) -> void:
	if frame["did"] == "burned" and (_pressed_id if _pressed_id != "" else card_of(before, frame)) == SPIKE:
		for u: Dictionary in frame["units"]:
			var was := RaidBoardRams.unit_of(before, int(u["id"]))
			if not was.is_empty() and int(u["hold"]) > int(was["hold"]) and int(u["corner"]) >= 0:
				_held_by_spikes[int(u["id"])] = int(u["corner"])
	for id: int in _held_by_spikes.keys():
		var u := RaidBoardRams.unit_of(frame, id)
		if u.is_empty() or u["out"] or int(u["hold"]) <= 0 or int(u["corner"]) != int(_held_by_spikes[id]):
			_held_by_spikes.erase(id)


## How far the teeth under unit `id` are out.
func open_of(id: int) -> float:
	if _id != SPIKE:
		return 1.0
	return clampf((_hit - float(_delays.get(id, 0.0))) / _n(&"SPIKE_OPEN"), 0.0, 1.0)


func _lay_spikes() -> void:
	if _held_by_spikes.is_empty() and _spikes.lying() == 0:
		return
	var places := {}
	var open := {}
	if view.stage.near() > 0.05:
		for id: int in _held_by_spikes:
			var n: int = _held_by_spikes[id]
			var u := RaidBoardRams.unit_of(view.marks.frame(), id)
			var at: Vector2 = view.marks.spots().get(id, view.model.corners[n])
			var way := _way(u, n)
			at += way * view.look.body_high * view.stage.bulk * 0.35
			if not places.has(id):
				places[id] = {"at": at, "way": way}
				open[id] = open_of(id)
	_spikes.lay(view.stage.works, view.stage.props, places, open)


## The way the street runs that unit `u` at corner `n` is on.
func _way(u: Dictionary, n: int) -> Vector2:
	for to: int in [int(u.get("next", -1)), int(u.get("came", -1))]:
		if to >= 0 and to != n:
			var line := view.model.path([n, to])
			if line.size() > 1:
				return (line[1] - line[0]).normalized() * (1.0 if to == int(u.get("next", -1)) else -1.0)
	return Vector2.RIGHT


# --- drawing --------------------------------------------------------------------------------

func draws(layer: StringName, on: Control) -> void:
	if view.stage.near() >= 0.5:
		return
	var marks := view.marks
	var r := view.look.unit_px * marks.k()
	if layer == &"over":
		for id: int in _held_by_spikes:
			var open := open_of(id)
			if open > 0.0 and marks.beads._seen.has(id):
				var white := _id == SPIKE and _hit - float(_delays.get(id, 0.0)) < _n(&"SPIKE_WHITE")
				RaidBoardSpikes.teeth(on, marks.beads._seen[id], r, open, white, view.look.steel, marks.k())
	elif layer == &"symbols" and _id == KILL and _hit >= 0.0 and _hit < _n(&"KILL_DARK") and int(_dies.get("corner", -1)) >= 0:
		RaidBoardGlyphs.unit(on, _dies["kind"], _died_at, r, view.look.enemy.darkened(_n(&"KILL_SHADE")))


func _draw_top() -> void:
	if view.model == null or _id == "" or _targets.is_empty():
		return
	var k := view.size.y / 1080.0
	var burn := _n(&"ASH_BURN")
	var land := contact()
	for i in FLAKES:
		var luck := RaidBoardEffects.luck(i + 7)
		var born := burn * (i + luck) / FLAKES
		var q := _targets[i % _targets.size()]
		var ends := land + float(q["after"])
		var leaves := maxf(born + 0.08, burn - 0.06 + 0.12 * RaidBoardEffects.luck(i + 31))
		if _t < born or _t > ends:
			continue
		var side := RaidBoardEffects.luck(i + 53) * 2.0 - 1.0
		var foot := _card.position + Vector2(_card.size.x * RaidBoardEffects.luck(i + 11), _card.size.y * (1.0 - born / _burns()))
		var up := clampf((_t - born) / maxf(0.05, leaves - born), 0.0, 1.0)
		var from := foot + Vector2(side * 20.0 * k * sin(up * PI * 0.5), -lerpf(DRIFT.x, DRIFT.y, luck) * k * up)
		var at := from
		var share := 0.0
		if _t > leaves:
			share = clampf((_t - leaves) / (ends - leaves), 0.0, 1.0)
			share = share * share * (3.0 - 2.0 * share)
			at = _along(from, q["at"], side, share, k)
		_flake(at, _along(from, q["at"], side, minf(1.0, share + 0.03), k) - at, i, 1.0 - 0.35 * share, k)
	_draw_blow(k)
	_draw_digits(k)
	var large := _n(&"KILL_SPARKS") if _looms != null else 1.0
	for q in _targets:
		var gone := (_hit - float(q["after"])) / HIT_SECONDS
		if gone < 0.0 or gone > 1.0:
			continue
		for i in HIT_SPARKS:
			var way := Vector2.RIGHT.rotated(TAU * i / HIT_SPARKS + RaidBoardEffects.luck(i))
			var far := HIT_FAR * k * large * (1.0 - pow(1.0 - gone, 2.0)) * lerpf(0.6, 1.1, RaidBoardEffects.luck(i + 3))
			var a: Vector2 = q["at"] + way * far
			_top.draw_line(a, a - way * SPARK * k * large * (1.0 - gone), Palette.RESIST_GOLD if i % 2 else Palette.HEAT_FLAGGED, 3.0 * k, true)


## What ties the large one to its sign, and what strikes it: one bolt from the card that burns into its chest, white inside, that stands for KILL_BOLT seconds.
func _draw_blow(k: float) -> void:
	if _looms == null:
		return
	var feet := _looms.feet()
	var out := clampf((_t - _n(&"KILL_RISES")) / _n(&"KILL_RISE"), 0.0, 1.0) * (1.0 - smoothstep(0.0, 1.0, (_hit - _n(&"KILL_DARK")) / (_n(&"KILL_BITS") * 0.4)))
	if out > 0.0:
		for foot in feet:
			_top.draw_line(_died_at, _died_at.lerp(foot, out), Color(view.look.enemy, 0.55 * out), 3.0 * k, true)
	var share := (_hit + _n(&"KILL_BOLT") * 0.3) / _n(&"KILL_BOLT")
	if share < 0.0 or share >= 1.0:
		return
	var from := Vector2(_card.get_center().x, _card.position.y + _card.size.y * (1.0 - _t / _burns()))  # where it burns
	var to := _looms.chest()
	var side := (to - from).normalized().orthogonal()
	var line := PackedVector2Array()
	var reach := minf(1.0, share / 0.25)
	for i in BOLT + 1:
		var s := i / float(BOLT) * reach
		var off := (RaidBoardEffects.luck(i * 5 + 3) * 2.0 - 1.0) * sin(s * PI) if i > 0 and i < BOLT else 0.0
		line.append(from.lerp(to, s) + side * off * BOLT_WILD * k)
	var fades := 1.0 - smoothstep(0.7, 1.0, share)
	for q: Array in [[34.0, Palette.HEAT_FLAGGED, 0.35], [16.0, Palette.RESIST_GOLD, 0.9], [7.0, Palette.STICKER_DIE_CUT, 1.0]]:
		_top.draw_polyline(line, Color(q[1], float(q[2]) * fades), float(q[0]) * k * lerpf(1.0, 0.5, share), true)


## It breaks into 0s and 1s, over the trap or the wall that may be where it stood.
func _draw_digits(k: float) -> void:
	var t := _hit - _n(&"KILL_DARK")
	if _id != KILL or _dies.is_empty() or _looms != null or t < 0.0 or view.stage.near() >= 0.5:
		return
	var r := view.look.unit_px * k
	var font := Palette.mono()
	for i in DIGITS:
		var share := (t - 0.1 * RaidBoardEffects.luck(i + 9)) / _n(&"KILL_BITS")
		if share < 0.0 or share >= 1.0:
			continue
		var way := Vector2.RIGHT.rotated(TAU * i / DIGITS + RaidBoardEffects.luck(i)) * lerpf(0.35, 1.0, RaidBoardEffects.luck(i + 41))
		var at := _died_at + way * r * (0.5 + DIGITS_FAR * (1.0 - pow(1.0 - share, 2.5))) + Vector2.UP * r * DIGITS_RISE * share * share
		var px := roundi(UiTheme.font_px(UiTheme.BODY) * k * lerpf(0.9, 1.5, RaidBoardEffects.luck(i + 5)) * (1.0 - smoothstep(0.55, 1.0, share)))
		if px < 5:
			continue
		var digit := str((int(t / DIGIT_FLIP) + i) % 2)
		var tone := Palette.STICKER_DIE_CUT if t < DIGIT_HOT or i % 4 == 0 else view.look.enemy
		var p := at + Vector2(-0.3, 0.35) * px
		_top.draw_string_outline(font, p, digit, HORIZONTAL_ALIGNMENT_LEFT, -1, px, roundi(4 * k), Palette.VINYL_EXTRUDE)
		_top.draw_string(font, p, digit, HORIZONTAL_ALIGNMENT_LEFT, -1, px, tone)


## The way of the stream from `from` to `to` at `share`: one arc, strewn `side` (-1 to 1) of it on the way.
func _along(from: Vector2, to: Vector2, side: float, share: float, k: float) -> Vector2:
	var way := to - from
	var over := way.orthogonal() * ARC * (1.0 if way.x < 0.0 else -1.0)
	var off := way.normalized().orthogonal() * side * k
	return from + way * share + over * sin(share * PI) + off * (STREWN * sin(share * PI) + LANDS * share)


## A flake of paper with its edge still glowing, or a spark.
func _flake(at: Vector2, way: Vector2, i: int, big: float, k: float) -> void:
	if i % SPARK_EVERY == 0:
		var back := way.normalized() * SPARK * k * big if way.length() > 0.5 else Vector2.UP * 5.0 * k
		_top.draw_line(at, at - back, Palette.HEAT_FLAGGED, 4.0 * k, true)
		_top.draw_line(at, at - back * 0.5, Palette.RESIST_GOLD, 2.5 * k, true)
		return
	var r := lerpf(FLAKE.x, FLAKE.y, RaidBoardEffects.luck(i + 17)) * k * big
	var turn := _t * TURNS * (RaidBoardEffects.luck(i + 23) - 0.5) * 2.0 + i
	var ring := PackedVector2Array()
	for c: Vector2 in [Vector2(-1.0, -0.5), Vector2(0.2, -0.8), Vector2(1.0, 0.1), Vector2(0.3, 0.7), Vector2(-0.7, 0.6)]:
		ring.append(at + (c * Vector2(1.0, lerpf(0.5, 1.0, absf(sin(turn))))).rotated(turn) * r)
	_top.draw_colored_polygon(ring, Palette.PAPER_ALT if i % 2 else Palette.PAPER_INK_SOFT)
	_top.draw_polyline(PackedVector2Array([ring[0], ring[1], ring[2]]), Palette.HEAT_FLAGGED if i % 4 else Palette.RESIST_GOLD, 1.8 * k, true)
