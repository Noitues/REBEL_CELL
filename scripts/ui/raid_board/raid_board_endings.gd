class_name RaidBoardEndings
extends RaidBoardPart
## How a raid ends, at the house of the site it went for: its windows say what became of it, then their report, what it brought and what of
## it stays (boards: docs/storyboards/raid/group_4_endings.md). Each ending is told on one clock, so a press shows its end and any
## moment of it can be shown. It draws what the frames say and decides nothing.

enum How { FOUND, HQ_HURT, HQ_FELL, BURNED, HELD }

const LOOK: RaidEndLookData = preload("res://content/config/raid_end_look.tres")
## Where the bar's sheets come from: its end (px above its foot).
const BAR_FOOT := 14.0
## The report's middle, in shares of the screen, before it makes room for the house.
const PAPER_AT := Vector2(0.25, 0.52)
const DIGIT_SEED := 900
const RINGS := 5  # bursts of digits, from the ground up, when the HQ falls

var houses: Dictionary = {}  # target -> RaidBoardHouse
var spoils: RaidBoardSpoils
var _lots: Dictionary = {}  # target -> RaidBoardLot
var _target := 0  # the one the frame is about
var _lasts := -1  # the one the raid ends at
var _result: Dictionary = {}
var _how := How.FOUND
var _age := INF  # since the camera has landed; INF: all of it is there
var _late := 0.0  # what the person's end takes before the rest begins
var _thrown := 0  # bursts of digits so far from the HQ
var _person_gone := false
var _told := false
var _dealt := false
var _fresh := false  # stickers are to be dealt once the camera is over the map
var _chosen := -1
var _wax: PencilSet
var _over: Control


func _enter_tree() -> void:
	MotionSkip.register(self)


## One lot for each site they go for, clear of the streets and of each other's; without one the board ends that raid as it did.
func opening(model: RaidBoardModel) -> void:
	for house: RaidBoardHouse in houses.values():
		house.queue_free()
	houses.clear()
	_lots.clear()
	_age = INF
	_told = false
	_result = {}
	_join_layers()
	_over.hide()
	spoils.clear()
	var free: Array[PackedVector2Array] = []
	var targets: Array = model.data["targets"]
	_lasts = targets.size() - 1
	_target = _lasts
	for i in targets.size():
		var lot := RaidBoardLot.find(model, int(targets[i]["corner"]), view.look, RaidBoardHouse.ground_of(targets[i]["kind"]), LOOK.set_back)
		if lot != null:
			_lots[i] = lot
			free.append(lot.free)
	model.lots = free


## What lies on the picture: our loop or their cross on the house, and the plays that may stay; under the report.
func _join_layers() -> void:
	if spoils != null:
		return
	_over = Control.new()
	_over.name = "EndMarks"
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wax = PencilSet.under(_over)
	spoils = RaidBoardSpoils.new(view.look)
	for c: Control in [spoils, _over]:
		view.add_child(c)
		view.move_child(c, view.marks.get_index() + 1)
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	spoils.dealt.connect(func() -> void:
		_dealt = true
		view.show_next())
	spoils.pointed_at.connect(_point)
	spoils.chosen.connect(func(i: int) -> void:
		_chosen = i
		view.played.emit({"do": "keep", "play": i}))
	spoils.over.connect(_go_on)
	view.pick.over.connect(_go_on)
	view.report.told_all.connect(func() -> void:
		_told = true
		view.show_next())


func built(stage: RaidBoardStage) -> void:
	var yaw := deg_to_rad(view.look.yaw_deg + view.look.low_turn)
	for i: int in _lots:
		var lot: RaidBoardLot = _lots[i]
		var site: Dictionary = view.model.data["targets"][i]
		var house := RaidBoardHouse.new()
		house.build(site["kind"], site["name"], signf(Vector2(lot.out.y, -lot.out.x).dot(Vector2(-cos(yaw), sin(yaw)))))
		house.transform = lot.place(view.look.metre)
		stage.add_to_city(house)
		houses[i] = house
		var skins := house._skins()
		skins.append(house.ground_light)
		for n in skins.size():
			stage.add_material(StringName("house%d_%d" % [i, n]), skins[n])
		view.marks.houses[i] = {"middle": lot.middle(), "roof": house.global_transform * Vector3(0, house.size.y, -house.size.z * 0.5)}


func takes(what: StringName) -> bool:
	match what:
		GAIN, KEEP:
			return true
		PYRE, CHOICE, REPORT:
			return _lasts >= 0 and _lots.has(_lasts)
	return false


func door(target: int) -> Dictionary:
	_target = target
	if not _lots.has(target):
		return {}
	var hq: bool = (houses[target] as RaidBoardHouse).kind == RaidBoardHouse.HQ
	return {"at": (_lots[target] as RaidBoardLot).middle(), "wide": LOOK.door_wide_hq if hq else LOOK.door_wide, "to": LOOK.door_at}


func enter(phase: StringName, frame: Dictionary, jump: bool) -> void:
	if phase != KEEP:
		_fresh = false
	if _over != null and not phase in [ENDING, REPORT, GAIN]:
		_over.hide()
	match phase:
		CREW, PLAN, RUN, EVENT, DOOR:
			_stand(frame, phase == DOOR)
		CHOICE:
			_ask()
		ENDING:
			_end(frame, jump)
		REPORT:
			_report(jump)


## The houses as they are while the raid goes on: warm, or, where they have been already, cold. With `door`: before anybody sees it from close.
func _stand(frame: Dictionary, door: bool) -> void:
	for i: int in houses:
		var house: RaidBoardHouse = houses[i]
		var fell: bool = i < (frame["fell"] as Array).size() and int(frame["fell"][i]) > 0
		house.hear(&"gone", 0.0)
		house.set_sign(true)
		house.end_dark(door)  # no BLACKOUT hides how it ends
		house.blow(false)
		house.light(RaidBoardHouse.Light.COLD if fell else RaidBoardHouse.Light.AMBER)
	var result: Dictionary = frame["result"]
	if door and houses.has(_target) and not result.is_empty() and how(result, houses[_target]) == How.BURNED and not result["stayed"]:
		(houses[_target] as RaidBoardHouse).turn(RaidBoardHouse.Light.OFF, RaidBoardHouse.Light.FIRE, LOOK.burned_lit)


func arrived(phase: StringName) -> void:
	if phase in [DOOR, CHOICE, ENDING] and _lots.has(_target):
		view.stage.quiet((_lots[_target] as RaidBoardLot).middle(), LOOK.door_quiet, INF)
	elif phase == KEEP:
		_deal(false)


func leave(phase: StringName) -> void:
	if phase in [GAIN, REPORT] and _lots.has(_target):
		view.stage.quiet((_lots[_target] as RaidBoardLot).middle(), LOOK.door_quiet, 0.0)


## GET OUT and STAY, on the side of the house where nobody stands.
func _ask() -> void:
	if not takes(CHOICE):
		return
	var on := _on_screen(houses[_target])
	var right := view.right_is_free(on.get_center())
	view.choice.open(Vector2(on.end.x + LOOK.choice_gap if right else on.position.x - LOOK.choice_gap, on.get_center().y), right)
	view.weigh(false)


# --- the ending -----------------------------------------------------------------------------

## What became of the site with `result`.
static func how(result: Dictionary, house: RaidBoardHouse) -> How:
	if house.kind == RaidBoardHouse.HQ and not result["clean"]:
		return How.HQ_HURT if result.get("holds", false) else How.HQ_FELL
	if result["clean"]:
		return How.HELD if result.get("holds", false) else How.BURNED
	return How.FOUND


## Whether nothing is left of the HQ: then there is no report, the campaign's end tells it.
static func hq_gone(result: Dictionary) -> bool:
	var hq: Dictionary = result.get("hq", {})
	return not hq.is_empty() and int(hq["after"]) <= 0


func ending_seconds(frame: Dictionary) -> float:
	if not houses.has(_target):
		return -1.0
	var way := maxf((1.0 - view._in) * view._in_takes, (1.0 - view._pan) * view._pan_takes)
	return way + _begin(frame["result"])


## Sets what is told with `result`; returns how long it takes until the report.
func _begin(result: Dictionary) -> float:
	_result = result
	_how = how(result, houses[_target])
	_late = LOOK.person_takes if result["stayed"] else 0.0
	return _late + [LOOK.found_report, LOOK.hq_report, LOOK.hq_over, LOOK.burned_report, LOOK.held_report][_how]


func _end(frame: Dictionary, jump: bool) -> void:
	if not houses.has(_target):
		return
	_begin(frame["result"])
	_told = false
	_thrown = 0
	_person_gone = false
	(houses[_target] as RaidBoardHouse).end_dark(true)
	_over.show()
	_wax.begin()  # those of a raid before
	_wax.end()
	_age = INF if jump or Settings.reduce_motion else 0.0
	_show()


## MotionSkip: true while it is shown how it ended.
func motion_running() -> bool:
	return view != null and view.phase == ENDING and _age != INF


## MotionSkip: all of it has happened, and their report lies there.
func complete_motion() -> void:
	if motion_running():
		_age = INF
		_show()
		view.tell_now()


func _input(event: InputEvent) -> void:
	if motion_running():
		MotionSkip.handle(event, self)


func advance(delta: float) -> void:
	if view.phase == ENDING and _age != INF:
		_age += delta
		_show()
	if view.stage.near() > 0.5 and houses.has(_target):
		(houses[_target] as RaidBoardHouse).shine_on(view.stage.figures)
	_mark()


## How much (0 to 1) of what starts `from` seconds in and `takes` so long is done.
func _part(from: float, takes_: float) -> float:
	return 1.0 if _age == INF else clampf((_age - from) / takes_, 0.0, 1.0)


## The house as it is at this moment of its ending.
func _show() -> void:
	var house: RaidBoardHouse = houses[_target]
	var caught: bool = _result["stayed"] or _result["gone"]
	view.marks.houses[_target]["still"] = _result["who"] if caught and _age < LOOK.person_goes else ""
	if caught and _age != INF and _age >= LOOK.person_goes:
		_throw_person()
	var was := RaidBoardHouse.Light.AMBER
	if _late > 0.0:
		if _age < _late:
			var up := _part(0.0, LOOK.person_burns)
			var out := _part(LOOK.person_goes + LOOK.person_burns, _late - LOOK.person_goes - LOOK.person_burns)
			if _how == How.BURNED or out <= 0.0:
				house.turn(RaidBoardHouse.Light.AMBER, RaidBoardHouse.Light.FIRE, up * 0.5)
			else:
				house.turn(RaidBoardHouse.Light.OFF, RaidBoardHouse.Light.FIRE, 0.5 * (1.0 - out))
			return
		was = RaidBoardHouse.Light.OFF
	match _how:
		How.FOUND:
			house.turn(was, RaidBoardHouse.Light.COLD, _part(_late + LOOK.found_turn, LOOK.found_takes))
		How.HQ_HURT:
			house.turn(was, RaidBoardHouse.Light.COLD, house.floor_share(float(_result["share"]) / 100.0) * _part(_late + LOOK.hq_turn, LOOK.hq_takes))
		How.HQ_FELL:
			var dark := _part(_late + LOOK.hq_out, 0.1) >= 1.0
			var falls := _part(_late + LOOK.hq_falls, LOOK.hq_falling)
			house.set_sign(not dark)
			if dark:
				house.light(RaidBoardHouse.Light.OFF)
			else:
				house.turn(was, RaidBoardHouse.Light.COLD, _part(_late + LOOK.hq_turn, LOOK.hq_takes))
			if hq_gone(_result):
				house.hear(&"gone", falls)
				_throw_house(house, falls)
		How.BURNED:
			var burns := _part(_late + LOOK.burned_blow, LOOK.burned_takes)
			house.blow(burns > 0.0)
			house.turn(RaidBoardHouse.Light.OFF, RaidBoardHouse.Light.FIRE, lerpf(LOOK.burned_lit if _late == 0.0 else 0.5, 1.0, burns))
		How.HELD:
			house.light(RaidBoardHouse.Light.AMBER)


## Whoever held it is out: their light over the roof breaks into digits, once.
func _throw_person() -> void:
	if _person_gone or Settings.reduce_effects:
		return
	_person_gone = true
	var cls := &""
	for q: Dictionary in view.model.data["crew"]:
		if q["sign"] == _result["who"]:
			cls = view.look.beacon_hue.get(StringName(q["cls"]), &"")
	var high := view.look.beacon_px * size_k() / view.stage.px(1.0) * view.look.metre
	var at: Vector3 = view.marks.houses[_target]["roof"] + view.stage.figures.facing.y.normalized() * high * LOOK.person_up
	_burst(at, high * LOOK.person_wide, Palette.class_accent(cls), 0, high * LOOK.person_digit, high * 1.6)


## The HQ comes apart from the ground up.
func _throw_house(house: RaidBoardHouse, share: float) -> void:
	if share <= 0.0 or _age == INF or Settings.reduce_effects:
		return
	while _thrown < RINGS and share >= float(_thrown) / RINGS:
		var up := house.size.y * (float(_thrown) + 0.5) / RINGS
		var r := house.size.x * 0.5 * view.look.metre
		_burst(house.global_transform * Vector3(0, up, 0), r, LOOK.hq_sign if _thrown % 2 == 1 else Palette.STICKER_DIE_CUT, _thrown, r, r * 2.5)
		_thrown += 1


func _burst(at: Vector3, r: float, tint: Color, n: int, high: float, far: float) -> void:
	var bits := view.stage.bits
	bits.burst(bits.of_shape(RaidBoardParts.ring(16, 1.0), at, r, view.stage.figures.facing, tint, DIGIT_SEED + n), high, far)


func size_k() -> float:
	return view.size.y / 1080.0


## Their cross or our loop on the house, once it is time; it stays through the report and the pick.
func _mark() -> void:
	if _over == null or not _over.visible or not houses.has(_target) or _result.is_empty():
		return
	var on := _on_screen(houses[_target])
	var high := on.size.y
	_wax.begin()
	match _how:
		How.FOUND:
			if _part(_late + LOOK.found_cross, 0.01) >= 1.0:
				var half := Vector2.ONE * high * LOOK.end_cross
				_wax.cross("lost", Rect2(on.get_center() - half, half * 2.0), GreasePencilMark.Ink.THREAT, 0.0, 1)
		How.BURNED, How.HELD:
			if _part(_late + (LOOK.burned_loop if _how == How.BURNED else LOOK.held_loop), 0.01) >= 1.0:
				_wax.circle("ours", on.get_center(), Vector2(maxf(on.size.x * 0.6, high * 0.5), high * LOOK.end_loop), GreasePencilMark.Ink.PLAN, 4, PencilSet.AUTO, true)
	_wax.end()


## The rectangle `house` takes on the screen (px).
func _on_screen(house: RaidBoardHouse) -> Rect2:
	var out := Rect2()
	for p: Vector3 in house.corners():
		var at := view.stage.camera.project(p)
		out = Rect2(at, Vector2.ZERO) if out == Rect2() else out.expand(at)
	return out


# --- their report ---------------------------------------------------------------------------

func _report(jump: bool) -> void:
	if not takes(REPORT):
		return
	_age = INF
	_show()
	_mark()
	_told = jump or Settings.reduce_motion or hq_gone(_result)
	if hq_gone(_result):
		return
	var r := view.report
	var names: Array = (view.model.data["targets"] as Array).map(func(g: Dictionary) -> String: return g["name"])
	r.again = int(view.model.data.get("raid", 1)) > 1
	r.house = _on_screen(houses[_target])
	r.lit = r.house.get_center()
	r.sheets_from = view.fuse.position + Vector2(view.fuse.size.x * 0.5, BAR_FOOT)
	for q: Dictionary in view.model.data["crew"]:
		r.faces[q["sign"]] = view.look.beacon_hue.get(StringName(q["cls"]), &"")
	r.open(view.look.corporation, names[_target], _result, view.size * PAPER_AT, jump, names.filter(func(n: String) -> bool: return n != RaidBoardHouse.HQ) if names.size() > 1 else [])
	var lost: String = _result.get("lost_upgrade", "")
	if lost != "":
		var rank := RaidBoardBook.rank_in(view.model.data.get("carried", []), lost)
		r.lose(RaidUpgradeSticker.new(view.look, view.model.book, lost, maxi(1, rank)), view._carried.get_global_rect().get_center() - view.global_position)


func lets_next(phase: StringName) -> bool:
	match phase:
		REPORT:
			return _told or not takes(REPORT)
		GAIN:
			return view._frame.get("phase", "") == "gain"
		KEEP:
			return view._frame.get("phase", "") == "keep" and _dealt
	return true


# --- what it brought, and what of it stays --------------------------------------------------

func aftermath(frame: Dictionary, jump: bool) -> void:
	match String(frame["phase"]):
		"gain", "gained":
			view.pick.leaves = true
			view.pick.open(view.model.book, frame, jump)
		"keep":
			_fresh = true
			if jump or view._in <= 0.0:
				_deal(jump or _dealt)
		"kept":
			_fresh = false
			if spoils.visible and not jump:
				_keep(frame)
			else:
				spoils.clear()
			_dealt = _dealt and _another()


## The plays come back as the stickers they were; those of a second pick (`jump`) just lie there.
func _deal(jump: bool) -> void:
	if not _fresh:
		return
	_fresh = false
	_dealt = false
	_chosen = -1
	spoils.open(view._frame["keep"], _place_of, jump, int(view.model.data.get("raid", 1)) > 2)


func _place_of(kind: String, id: int) -> Vector2:
	return view.stage.pixel(view.model.corners[id] if kind == "GRID" else view.model.middle(id)[0])


func _keep(frame: Dictionary) -> void:
	var built_: Dictionary = frame.get("built", {})
	var i := _chosen
	for n in spoils.plays.size():  # a raid that plays by itself has not been pressed
		if i < 0 and not built_.is_empty() and spoils.plays[n]["kind"] == built_["kind"] and spoils.plays[n]["corner"] == built_["corner"] and spoils.plays[n]["street"] == built_["street"]:
			i = n
	if built_.is_empty() or i < 0:
		spoils.keep_none()
	else:
		spoils.keep(i, _another())


## Whether one more may be kept after this one.
func _another() -> bool:
	return view._index + 1 < view.model.frames.size() and view.model.frames[view._index + 1]["phase"] == "keep"


func _point(i: int) -> void:
	view.marks.point_at(RaidBoardHands.NOTHING if i < 0 else {"what": "play", "id": i, "ok": true, "why": "", "us": []})
	if i < 0:
		view.tip.drop()
		return
	var q := view.model.book.of("works", String(spoils.plays[i]["kind"]))
	var half := Vector2.ONE * LOOK.keep_px
	view.tip.tell(Rect2(spoils.seat(i) - half, half * 2.0), tr(String(q.get("name", ""))), tr(String(q.get("says", ""))), true)


func _go_on() -> void:
	view.go_pressed.emit()
