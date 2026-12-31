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
var _lasts_for := 0.0  # seconds it is shown how the raid ended
var _told_live := false  # it was played, not just shown
var _dealt := false
var _fresh := false  # stickers are to be dealt once the camera is over the map
var _chosen := -1
var _wax: PencilSet
var _over: Control
var _round: Array[Dictionary] = []  # who comes and stands round our fallen HQ: {id, to, from} (city metres)
var _close := Rect2()  # what the camera had in its picture when the HQ began to fall
var _runners: Array[Dictionary] = []  # who comes round the corner when all has burned: {id, from: so far off its place}
var _told_fallen: Dictionary = {}  # target -> it fell while the raid goes on, and that has been told
var _falling: Array[int] = []
var _falls := INF  # seconds since that is told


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
	_told_fallen.clear()
	_falling.clear()
	_falls = INF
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
	if comes_late(view._frame["result"]):
		_pick_runners(view._frame["units"])
	return {"at": (_lots[target] as RaidBoardLot).middle(), "wide": LOOK.door_wide_hq if hq else LOOK.door_wide, "to": LOOK.door_at}


func enter(phase: StringName, frame: Dictionary, jump: bool) -> void:
	if phase != KEEP:
		_fresh = false
	if not _round.is_empty() and not phase in [ENDING, REPORT]:  # a step back
		_round.clear()
		view.open_on(Vector2.INF)
		view.stage.unhush()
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
		var fell := _told_fallen.has(i)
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
	if phase == REPORT:  # the way back
		view.hurry(_way_pace())
	if phase == REPORT and _age != INF:  # the player goes on
		_age = INF
		_show()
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
	_lasts_for = _begin(frame["result"])
	view.hurry(_way_pace())
	var way := maxf((1.0 - view._in) * view._in_takes, (1.0 - view._pan) * view._pan_takes)
	if hq_gone(_result):  # no report comes: the campaign's end does
		return way + _seconds(_lasts_for)
	var told := LOOK.report_told / maxf(_pace(), LOOK.report_again if _seen_before() else 1.0)
	return way + maxf(LOOK.report_soonest, _seconds(_lasts_for) - told)


## How much faster all goes round the catch of whoever stayed; 1 when nobody did, or when our HQ falls for good.
func _pace() -> float:
	if _late <= 0.0 or hq_gone(_result):
		return 1.0
	return LOOK.person_pace.y if _seen_before() else LOOK.person_pace.x


## The same for the camera and the offers: never so fast that it is a cut.
func _way_pace() -> float:
	return minf(_pace(), LOOK.person_pace.x)


## So long the catch itself takes: they still burn it, then their light breaks up.
static func _catch() -> float:
	return LOOK.person_goes + LOOK.person_burns


## How long it takes until the ending's own clock stands at `age`.
func _seconds(age: float) -> float:
	return minf(age, _catch()) + maxf(0.0, age - _catch()) / _pace()


## Whether the player has had their report before: then it is told faster.
func _seen_before() -> bool:
	return int(view.model.data.get("raid", 1)) > 1


## Sets what is told with `result`; returns how long it takes until the report.
func _begin(result: Dictionary) -> float:
	_result = result
	_pick_runners(view._frame["units"])
	_how = how(result, houses[_target])
	_late = LOOK.person_takes if result["stayed"] else 0.0
	return _late + [LOOK.found_report, LOOK.hq_report, LOOK.hq_over, LOOK.late_report if _too_late() and not _runners.is_empty() else LOOK.burned_report, LOOK.held_report][_how]


## Whether all burned while they were still on their way: then nobody stands at the fire yet.
func _too_late() -> bool:
	return comes_late(_result)


## Whether all had burned before they were there, and nobody was in it.
static func comes_late(result: Dictionary) -> bool:
	return not result.is_empty() and result.get("late", false) and result["clean"] and not result.get("holds", false) and not result["stayed"]


## Those who come round the corner to watch: the first few who have come by a street of the raid.
func _pick_runners(units: Array) -> void:
	_runners.clear()
	for u: Dictionary in units:
		if u["out"] or int(u["corner"]) < 0 or int(u["came"]) < 0 or int(u["came"]) == int(u["corner"]) or _runners.size() >= LOOK.late_seen:
			continue
		_runners.append({"id": int(u["id"]), "from": (view.model.corners[int(u["came"])] - view.model.corners[int(u["corner"])]).limit_length(LOOK.late_from)})


## Those who are not at our HQ when it falls: nobody stops them any more, and the nearest come and stand round it.
func _pick_round(units: Array) -> void:
	_round.clear()
	var lot: RaidBoardLot = _lots[_target]
	var along := Vector2(-lot.out.y, lot.out.x)
	var here := int(view.model.data["targets"][_target]["corner"])
	var free: Array = units.filter(func(u: Dictionary) -> bool: return not u["out"] and int(u["corner"]) >= 0 and int(u["corner"]) != here)
	var far := func(u: Dictionary) -> float: return view.model.corners[int(u["corner"])].distance_squared_to(lot.front)
	free.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return far.call(a) < far.call(b) if far.call(a) != far.call(b) else int(a["id"]) < int(b["id"]))
	for i in mini(free.size(), LOOK.hq_round.size()):
		var at: Vector2 = LOOK.hq_round[i]
		var to := lot.front + along * at.x + lot.out * at.y
		_round.append({"id": int(free[i]["id"]), "to": to, "from": to + along * LOOK.hq_from * (1.0 if at.x > 0.0 else -1.0)})


func _come_round(units: Dictionary) -> void:
	var out: Vector2 = (_lots[_target] as RaidBoardLot).out
	for i in _round.size():
		var q := _round[i]
		if not units.has(q["id"]):
			continue
		var run := _part(LOOK.hq_comes + i * LOOK.hq_next, LOOK.hq_runs)
		var on := 1.0 - (1.0 - run) * (1.0 - run)
		units[q["id"]]["at"] = (q["from"] as Vector2).lerp(q["to"], on)
		units[q["id"]]["look"] = -out if run >= 0.9 else ((q["to"] as Vector2) - (q["from"] as Vector2)).normalized()


## The middle of the street the first of them runs up, with those who run beside it; INF: nobody comes, or their places are not known yet.
func _run_up() -> Vector2:
	var spots := view.marks.spots()
	var sum := Vector2.ZERO
	var n := 0
	for r in _runners:
		if not spots.has(r["id"]):
			continue
		var mid: Vector2 = spots[r["id"]] + (r["from"] as Vector2) * 0.5
		if n == 0 or mid.distance_to(sum / n) < LOOK.late_open * 2.0:
			sum += mid
			n += 1
	return sum / n if n > 0 else Vector2.INF


func stands(units: Dictionary, _delta: float) -> void:
	if _how == How.HQ_FELL and houses.has(_target) and view.phase in [ENDING, REPORT] and hq_gone(_result):
		_come_round(units)
		return
	if not houses.has(_target) or not view.phase in [DOOR, ENDING, REPORT, GAIN] or not _too_late() or view._frame["phase"] == "stay":
		return
	var comes := {}
	for i in _runners.size():
		var id := int(_runners[i]["id"])
		if units.has(id) and view.phase != DOOR and (_age == INF or _age >= LOOK.late_comes + i * LOOK.late_next):
			comes[id] = units[id]
			var run := _part(LOOK.late_comes + i * LOOK.late_next, LOOK.late_runs)
			var from: Vector2 = _runners[i]["from"]
			units[id]["at"] = (units[id]["at"] as Vector2) + from * (1.0 - run) * (1.0 - run)
			var fire := (_lots[_target] as RaidBoardLot).middle() - (units[id]["at"] as Vector2) if run >= 1.0 and _lots.has(_target) else Vector2.ZERO
			units[id]["look"] = fire.normalized() if fire != Vector2.ZERO else -from.normalized()  # there, they look at the fire
	units.clear()
	units.merge(comes)


func _end(frame: Dictionary, jump: bool) -> void:
	if not houses.has(_target):
		return
	_begin(frame["result"])
	_told = false
	_told_live = not jump and not Settings.reduce_motion
	_thrown = 0
	_person_gone = false
	(houses[_target] as RaidBoardHouse).end_dark(true)
	_over.show()
	_wax.begin()  # those of a raid before
	_wax.end()
	_age = INF if jump or Settings.reduce_motion else 0.0
	if _how == How.HQ_FELL and hq_gone(_result):
		_pick_round(frame["units"])
		_close = view.closest()
		var lot: RaidBoardLot = _lots[_target]
		view.open_on(lot.front + lot.out * LOOK.hq_free)  # nothing hides who stands round it
		if _age != INF:
			view.stage.hush_round((_lots[_target] as RaidBoardLot).middle(), LOOK.hq_hush_far, LOOK.hq_hush)
	_show()


## MotionSkip: true while it is shown how it ended.
func motion_running() -> bool:
	return view != null and (_age != INF and (view.phase == ENDING or view.phase == REPORT and not _told) or view.leaving())


## MotionSkip: all of it has happened, and their report lies there.
func complete_motion() -> void:
	if view.leaving():
		view.leave_now()
	elif motion_running():
		_age = INF
		_show()
		_mark()
		view.tell_now()
		view.report.complete_motion()


func _input(event: InputEvent) -> void:
	if motion_running():
		MotionSkip.handle(event, self)


func advance(delta: float) -> void:
	if view.phase in [DOOR, ENDING] and comes_late(view._frame["result"]):  # they find their places on the way down
		view.sink_before(_run_up(), LOOK.late_open)
	_tell_fallen(delta)
	if _age != INF and view.phase in [ENDING, REPORT]:
		_age += delta * (_pace() if _age >= _catch() else 1.0)
		if view.phase == REPORT and _age >= _lasts_for:
			_age = INF
		_show()
	if view.stage.near() > 0.5 and houses.has(_target):
		(houses[_target] as RaidBoardHouse).shine_on(view.stage.figures)
	_mark()


# --- a place falls, and the last raid goes on -----------------------------------------------

func shows(_before: Dictionary, now: Dictionary, jump: bool) -> void:
	_falling.clear()
	_falls = INF
	var fell: Array = now["fell"]
	var asked := int((now["ask"] as Dictionary).get("target", -1))  # the one at the door is asked first
	for i: int in houses:
		var down := i < fell.size() and int(fell[i]) > 0
		if not down:
			_told_fallen.erase(i)
		elif jump or Settings.reduce_motion:
			if i != asked:
				_told_fallen[i] = true
		elif not _told_fallen.has(i) and i != asked and now["phase"] == "run":
			_falling.append(i)
			_falls = 0.0
		elif now["phase"] != "run" and i != asked:
			_told_fallen[i] = true
		view.marks.houses[i]["wait"] = down and not _told_fallen.has(i)
		if i < view.stamps.size():
			view.stamps[i].share = 1.0 if _told_fallen.has(i) else 0.0


func finishes() -> void:
	if _falls != INF:
		_falls = LOOK.fell_over
		_tell_fallen(0.0)


## Their cross on the map, then their stamp on the order: one after the other, once the camera is over the map and they are there.
func _tell_fallen(delta: float) -> void:
	if _falls == INF or _falls < LOOK.fell_over and (view._in > 0.0 or view.marks._walked < 1.0):
		return
	_falls += delta
	for i in _falling:
		if _falls >= LOOK.fell_cross and not _told_fallen.has(i):
			_told_fallen[i] = true
			view.marks.houses[i]["wait"] = false
			view.marks.lay_again()
			(houses[i] as RaidBoardHouse).light(RaidBoardHouse.Light.COLD)
		if i < view.stamps.size():
			view.stamps[i].share = clampf((_falls - LOOK.fell_stamp) / LOOK.fell_lands, 0.0, 1.0)
	if _falls >= LOOK.fell_over:
		_falls = INF


# --- the board is left ----------------------------------------------------------------------

func leaves_board() -> void:
	spoils.clear()
	_age = INF


## At the house the mark is as large as the house.
func hands_over(record: RaidOverRecord) -> void:
	if view._goal <= 0.0 or not houses.has(_target) or record.marks.is_empty():
		return
	var q: Dictionary = record.marks.back()
	if q["kind"] == RaidOverRecord.Mark.NONE:
		return
	var on := _on_screen(houses[_target])
	q["half"] = _half(on, q["kind"] == RaidOverRecord.Mark.LOOP) * 720.0 / view.size.y
	q["under"] = view.stage.city_point(on.get_center())


## Half the size of the mark on a house that takes `on` of the screen.
func _half(on: Rect2, ours: bool) -> Vector2:
	return Vector2(maxf(on.size.x * 0.6, on.size.y * 0.5), on.size.y * LOOK.end_loop) if ours else Vector2.ONE * on.size.y * LOOK.end_cross


## Their crosses and our loop at the size they have on the map: they stay when all else goes.
func _mark_map() -> void:
	_wax.begin()
	for q in RaidOverRecord.of(view.model, {}).marks:
		var i := (view.model.data["targets"] as Array).find_custom(func(g: Dictionary) -> bool: return g["name"] == q["name"])
		var at := view.stage.pixel((_lots[i] as RaidBoardLot).middle() if _lots.has(i) else view.model.target_at(i))
		var ours: bool = q["kind"] == RaidOverRecord.Mark.LOOP
		var half := view.marks.mark_size(ours)
		if ours:
			_wax.circle("back", at, half, GreasePencilMark.Ink.PLAN, 4, 1.0, true)
		elif q["kind"] == RaidOverRecord.Mark.CROSS:
			_wax.cross("lost%d" % i, Rect2(at - half, half * 2.0), GreasePencilMark.Ink.THREAT, 0.0, i + 1, 1.0)
	_wax.end()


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
			var falls := _part(_late + LOOK.hq_falls, LOOK.hq_falling)  # all that was in it leaves; its walls stay, black
			var since := _age - _late - LOOK.hq_out
			house.set_sign(since < 0.0 and not (since >= -LOOK.hq_blink.x and since < LOOK.hq_blink.y - LOOK.hq_blink.x))
			if falls > 0.0:
				house.turn(RaidBoardHouse.Light.COLD, RaidBoardHouse.Light.OFF, house.floor_share(falls))
			else:
				house.turn(was, RaidBoardHouse.Light.COLD, _part(_late + LOOK.hq_turn, LOOK.hq_takes))
			if hq_gone(_result):
				_throw_house(house, falls)
				view.come_closer(_close, lerpf(1.0, LOOK.hq_closer, smoothstep(0.0, LOOK.hq_out, _age)))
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
	while _thrown < LOOK.hq_rings and share >= float(_thrown) / LOOK.hq_rings:
		var up := house.size.y * (float(_thrown) + 0.5) / LOOK.hq_rings
		var r := house.size.x * 0.5 * view.look.metre
		_burst(house.global_transform * Vector3(0, up, 0), r, Palette.STICKER_DIE_CUT, _thrown, r * LOOK.hq_digit, r * 3.0)
		_thrown += 1


func _burst(at: Vector3, r: float, tint: Color, n: int, high: float, far: float) -> void:
	var bits := view.stage.bits
	bits.burst(bits.of_shape(RaidBoardParts.ring(16, 1.0), at, r, view.stage.figures.facing, tint, DIGIT_SEED + n), high, far)


func size_k() -> float:
	return view.size.y / 1080.0


## Their cross or our loop on the house, once it is time; it stays through the report and the pick.
func _mark() -> void:
	if view._leaving >= 0.0 and view._goal <= 0.0:
		_over.visible = view._in <= 0.0
		if _over.visible:
			_mark_map()
		return
	if _over == null or not _over.visible or not houses.has(_target) or _result.is_empty():
		return
	var on := _on_screen(houses[_target])
	_wax.begin()
	match _how:
		How.FOUND:
			if _part(_late + LOOK.found_cross, 0.01) >= 1.0:
				var half := _half(on, false)
				_wax.cross("lost", Rect2(on.get_center() - half, half * 2.0), GreasePencilMark.Ink.THREAT, 0.0, 1)
		How.BURNED, How.HELD:
			if _part(_late + ((LOOK.late_loop if _too_late() and not _runners.is_empty() else LOOK.burned_loop) if _how == How.BURNED else LOOK.held_loop), 0.01) >= 1.0:
				_wax.circle("ours", on.get_center(), _half(on, true), GreasePencilMark.Ink.PLAN, 4, PencilSet.AUTO, true)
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
	if jump or hq_gone(_result):
		_age = INF
	_show()
	_mark()
	_told = jump or Settings.reduce_motion or hq_gone(_result)
	if hq_gone(_result):
		if _how == How.HQ_FELL and _told_live:  # the campaign's end goes on from this picture
			_told = false
			_go_on.call_deferred()
		return
	var r := view.report
	var names: Array = (view.model.data["targets"] as Array).map(func(g: Dictionary) -> String: return g["name"])
	r.again = _seen_before()
	r.pace = _pace()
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
			_dealt = _dealt and frame["more"]


## The plays come back as the stickers they were; those of a second pick (`jump`) just lie there.
func _deal(jump: bool) -> void:
	if not _fresh:
		return
	_fresh = false
	_dealt = false
	_chosen = -1
	for q: Dictionary in view.model.book.all("works"):
		spoils.names[String(q["id"])] = String(q["name"]).to_upper()
	spoils.clear_of = _covered
	spoils.pace = _way_pace()  # they are new to the player every time
	spoils.open(view._frame["keep"], _place_of, jump, int(view.model.data.get("raid", 1)) > 2)


## The picture without its edge, then what lies in it: the bar, NEXT, the signs of the sites and whoever stands over one.
func _covered() -> Array[Rect2]:
	var out: Array[Rect2] = [Rect2(Vector2.ZERO, view.size).grow(-BAR_FOOT * size_k()), Rect2(view.fuse.position, view.fuse.size).grow(BAR_FOOT), Rect2(view.go.position, view.go.size)]
	for i in (view.model.data["sites"] as Array).size():
		var r := view.marks.ring_r(i)
		var here := RaidBoardModel.who_at(view._frame, i) != ""
		out.append(Rect2(view.marks.site_pixel(i), Vector2.ZERO).grow(r).grow_individual(0.0, r * LOOK.keep_person.y if here else 0.0, r * LOOK.keep_person.x if here else 0.0, 0.0))
	return out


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
		spoils.keep(i, frame["more"])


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
