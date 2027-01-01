class_name AnswerView
extends CityView
## The city view on the World that also answers a run: E1's flight (out of the street of the run up to the lean on its site; no cut) and E2 (what changed).
## It is given a `CityTurn`; what is told and when comes from `CityNews` and `CityNewsLookData`. One clock shows it (`show_at`), so any second can be looked at. A press ends it and acts, as everywhere in the city view.

## A place was pressed where a choice waits: our HQ, or that of somebody's photo.
signal waiting_pressed(site: int)
## The sign of a level was pressed on the photo of `person` (in `model.crew`) in the hand; the photo itself is still taken up to be sent.
signal level_pressed(person: int)
## All of a run is told: the city is the player's again.
signal answered

const K := CityNewsItem.Kind
## Where the waiting sign stands: at a photo's upper left corner, at our HQ.
const AT_PHOTO := Vector2(14, -58)
const AT_HOME := Vector2(24, -22)
const NOWHERE := CityViewModel.NOWHERE

var tell: CityNewsLookData = load(CityNewsLookData.CONFIG_PATH)
var case: CityTurn
## The campaign has told a run before: the same news, sooner.
var again := false
## What is told, and how far it is.
var told: CityNewsRun
var signs: AnswerNews
## Seconds since the camera left the street.
var clock := 0.0
var playing := false
var _way: CameraPath
var _back: CameraPath
var _near: WorldPose
var _dies_at := 0.0
## What opens with this run, if something does, and its word.
var _opening: Opening = null
var _word: RaidSticker = null
var _leaves: Tween = null
## What waited to be chosen before this run and waits still: [site, px beside it].
var _still: Array = []
## How far the crew's photos are seen: they step back while the camera is over their HQ.
var _here := 1.0
## The run's end, whose last picture the flight takes over; its lights in the street stay until the street goes.
var _end: RunEndStage = null
var _asleep := false
## Where its photo hangs: the middle (px), its size as a share of a card in the hand, its tilt.
var _wall := Vector4.ZERO
var _shown := ""
var _crossed := 0


func _init() -> void:
	super(World.of_session())
	MotionSkip.register_passive(self)


## See CityView.
func open(city: String, map: Texture2D, from: float, to: float, p_model: CityViewModel) -> void:
	super(city, map, from, to, p_model)
	signs = AnswerNews.new(stage, hand)
	signs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	signs.z_index = 2  # over the photo it stands at
	add_child(signs)
	signs.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_what_waits()


## See CityView: with new facts it is new what waits to be chosen.
func show_model(p_model: CityViewModel, by: String = "") -> void:
	super(p_model, by)
	if signs != null and case == null:
		_what_waits()


## The signs of what waits by the facts alone, as in a game that was loaded: at our HQ, and at who stands at a place. (In the hand the photo says it.)
func _what_waits() -> void:
	var waits := []
	if model.choices > 0:
		waits.append([CityViewModel.HOME, AT_HOME])
	for p in model.crew:
		if p.get("level", false) and int(p.get("site", NOWHERE)) != NOWHERE:
			waits.append([int(p["site"]), AT_PHOTO])
	signs.state["waits"] = waits
	signs.queue_redraw()


## The run `turn` is over: gets ready to tell it, on the city as it stood before. `take_over` and `play` start it.
func answer(turn: CityTurn) -> void:
	case = turn
	choice.market = false
	undo_all()
	_shown = "?"  # nothing yet: the first picture makes its facts
	_opening = null
	_still = (signs.state.get("waits", []) as Array).filter(func(w: Array) -> bool: return int(w[0]) == CityViewModel.HOME or _holder(int(w[0])) != NOBODY)
	_dies_at = 0.0
	_wall = Vector4.ZERO
	clock = 0.0
	playing = false
	_crossed = case.before.raid_line()
	news = true  # fronts and tower are led from here
	told = CityNewsRun.new(case.news(tell))
	var now := world().shown()
	var rest := stage.rest(case.after)
	var here := stage.rest(case.before)
	if case.won():
		here = stage.leaned(here, case.site)
	for n in told.news:
		if n.kind in [K.TIER, K.HQ_OPEN]:
			_open_up(n)
	_near = world().on_slant(here)
	_way = CameraPath.new(_near)
	_back = CameraPath.new(_near).to(_opening.way.first() if _opening != null else world().on_slant(rest), tell.draw_back, &"land")
	world().show_from(now if _asleep else _near)  # the run's camera stays in its street


## Something opens with news `n`: first the camera goes back to REST as it was, with only the place just won besides.
func _open_up(n: CityNewsItem) -> void:
	var mid := CityViewModel.new()
	mid.sites = case.before.sites
	mid.ours = case.after.ours
	for id: int in case.before.free:
		if id != case.site:
			mid.free[id] = case.before.free[id]
	var home := stage.at(CityViewModel.HOME)
	var from := world().on_slant(stage.rest(mid))
	var to := world().on_slant(stage.rest(case.after))
	var o := OpeningLookData.shipped()
	var core := Vector3(GenomeCore.SITE.x, 0, GenomeCore.SITE.y)
	var metre := world().look.metre
	var close := HqPose.seen(core + (o.lean_eye - core) * GenomeCore.grown(), core + Vector3.UP * o.lean_at * GenomeCore.grown(), o.lean_lens).world_pose(metre)
	var foot := HqPose.seen(o.gate_eye, core + Vector3.UP * o.gate_at, o.gate_lens).world_pose(metre)
	_opening = Opening.new(n, from, to, close, foot, func(id: int) -> float: return home.distance_to(stage.at(id)))
	_word = RaidSticker.new(_opening.word, UiTheme.DISPLAY, RaidSticker.YELLOW, -3.0).stamp_only()
	add_child(_word)
	_word.reset_size()
	_word.hide()


## The word of what opened, `t` seconds after its news began.
func _show_word(t: float) -> void:
	var s := _opening.slap(t)
	_word.visible = s.y > 0.0
	_word.modulate.a = s.y
	_word.scale = Vector2.ONE * s.x
	position = Vector2(0, maxf(s.z, _opening.knock(t)))
	var at := Vector2.ZERO
	if _opening.hq:
		at = marks.px(CityViewModel.THEIRS) + _opening.look.hq_word_at
	else:
		var alone := _opening.places.is_empty()  # no new place can be reached yet: it hangs above all those that can, clear of their names
		var over := case.after.places() if alone else _opening.places
		for id in over:
			at += marks.px(id) / over.size()
		if alone:
			for id in over:
				at.y = minf(at.y, marks.px(id).y)
		at += _opening.look.word_at
	_word.position = at.clamp(_word.size * 0.5 + Vector2(20, 90), size - _word.size * 0.5 - Vector2(20, 20)) - _word.size * 0.5


func world() -> World:
	return stage as World


## How long the flight up takes.
func _rise() -> float:
	return tell.rise_again if again else tell.rise


## When the first news begins (seconds): with the camera at rest. After a later run the ground just won lights up while the camera still comes to rest.
func _news_at() -> float:
	var first := told.news[0] if not told.news.is_empty() else null
	return way_seconds() - (tell.early_again + tell.breath if again and first != null and first.kind == K.GROUND else 0.0)


## How fast the news run.
func _pace() -> float:
	for n in told.news:
		if n.kind == K.HQ_OPEN or (n.kind == K.TIER and not n.sites.is_empty()):
			return 1.0
	return tell.pace_again if again else 1.0


## The run is still in its street: of all this only the World is seen, and its camera belongs to the run.
func sleep() -> void:
	_asleep = true
	lamp_share = 0.0
	hide()


## The verb of `end` was pressed: camera, photo and Heat line go on from where they stand. Null: the run was left, only the camera comes up.
func take_over(end: RunEndStage) -> void:
	_end = end
	if end != null:
		_wall = end.hand_over()
	elif case.site != NOWHERE:  # nobody hung the photo up: beside the light that runs through the street, not on it
		_wall = Vector4(tell.wall_at.x, tell.wall_at.y, tell.wall_size, look.tilt_deg)
	_asleep = false
	show()
	_way = CameraPath.new(world().shown()).to(_near, _rise())
	while _dies_at < _rise() and (_way.at(_dies_at) as WorldPose).wide < tell.dying_from * look.metre:
		_dies_at += 0.01


## Nothing is chosen any more: who went is on their way back.
func undo_all() -> void:
	moves.instant = true  # nobody sees it: nothing may still be coming off when the city is back
	_close_pull()
	_peel_name()
	choice.site = NOWHERE
	choice.person = NOBODY
	marks.picked = NOWHERE
	if verb != null:
		_drop(verb)
		verb = null
	moves.put("verb", 0.0)
	moves.put("name", 0.0)
	moves.put("aside", 0.0)
	for i in 4:
		moves.put("gift%d" % i, 0.0)


## How long the flight takes to the first news, and all of it.
func way_seconds() -> float:
	return _way.seconds() + tell.breath


## The camera has come to rest over the city and tells: what stands at its places can be used.
func stands() -> bool:
	return playing and clock >= way_seconds()


func seconds() -> float:
	var counts := tell.money_seconds + tell.money_stays if case.after.money != case.before.money else 0.0
	return maxf(_news_at() + CityNews.seconds(told.news) / _pace(), way_seconds() + counts)


func play() -> void:
	clock = 0.0
	playing = true
	if _instant():
		_give_over()


func _process(dt: float) -> void:
	if _asleep:
		return
	if case == null:
		super(dt)
		if signs != null:
			signs.queue_redraw()  # they stand at places, and the camera may be on its way
		return
	moves.step(dt)
	if playing:
		clock = minf(clock + dt, seconds())
	show_at(clock)
	if playing and clock >= seconds():
		_give_over()


## A press counts for what stood under it as it was made, not for what the camera's jump to its end puts there.
func _gui_input(event: InputEvent) -> void:
	var b := event as InputEventMouseButton
	var calls := _waits_under((event as InputEventMouse).position) if case == null and event is InputEventMouse else NOWHERE
	var person := signs.face_at((event as InputEventMouse).position) if case == null and event is InputEventMouse and hand.held == NOBODY else NOBODY
	if signs != null and (signs.hot != calls or signs.hot_face != person):
		signs.hot = calls
		signs.hot_face = person
		signs.queue_redraw()
	if person != NOBODY and b == null:
		_calm()
		accept_event()
	elif person != NOBODY and b.is_pressed():
		if b.button_index == MOUSE_BUTTON_LEFT:
			signs.hot_face = NOBODY
			level_pressed.emit(person)
		accept_event()
	elif calls != NOWHERE and b == null:  # one word is enough there: the place's own stay away
		_calm()
		accept_event()
	elif calls != NOWHERE and b != null:
		if b.is_pressed() and b.button_index == MOUSE_BUTTON_LEFT:
			signs.hot = NOWHERE  # the page comes between it and the pointer
			waiting_pressed.emit(calls)
		accept_event()
	elif case == null:
		super(event)
	elif b != null and b.is_pressed():
		var site := marks.free_at(b.position, look.point_reach) if marks.modulate.a > 0.5 else NOWHERE
		if _here < 0.5 and site != CityViewModel.THEIRS:  # the camera is at their HQ, nothing else is seen
			site = NOWHERE
		_give_over()
		if case == null and b.button_index == MOUSE_BUTTON_LEFT and site != NOWHERE:
			pick_site(site)
		elif case == null and (hand.slot_at(b.position) >= 0 or hand.tab_at(b.position) >= 0):
			super(event)
		accept_event()


func _unhandled_key_input(event: InputEvent) -> void:
	if case != null and event.is_pressed() and not (event as InputEventKey).keycode in [KEY_ESCAPE, KEY_H, KEY_C]:
		_give_over()
	if case == null:
		super(event)


## Straight to the end of the news.
func end_news() -> void:
	_give_over()


## Nothing of the view's own is pointed at.
func _calm() -> void:
	hand.hot_posted = -1
	hand.hot = -1
	marks.hot = NOWHERE
	_tip = ""
	_light()


## The place under `px` where a choice waits, NOWHERE: none.
func _waits_under(px: Vector2) -> int:
	for w: Array in signs.state.get("waits", []):
		var id := int(w[0])
		var i := _holder(id)
		if marks.spot(id).distance_to(px) < look.coin_home * 1.4 if id == CityViewModel.HOME else i != NOBODY and hand.photos[i].area().has_point(px):
			return id
	return NOWHERE


## Who of the crew stands at place `site`.
func _holder(site: int) -> int:
	return model.crew.find_custom(func(p: Dictionary) -> bool: return int(p.get("site", NOWHERE)) == site)


func who_holds(site: int) -> String:
	return model.crew[_holder(site)]["sign"]


func _by_sign(who: String) -> int:
	return model.crew.find_custom(func(p: Dictionary) -> bool: return p["sign"] == who)


## Where `who`'s photo is on the screen: its middle, its size as a share of a card in the hand, its tilt.
func photo_place(who: String) -> Vector4:
	var p := hand.photos[_by_sign(who)]
	var mid := p.position + p.size * 0.5
	return Vector4(mid.x, mid.y, p.scale.y, p.rotation_degrees)


## The photo again, for the way to a page.
func photo_copy(who: String) -> CityHandPhoto:
	var p := hand.photos[_by_sign(who)]
	var c := CityHandPhoto.new(p.person, look)
	c.posted = p.posted
	return c


## `who`'s photo is on its way or on a page: the map does not show it a second time. "": everybody is here.
func away(who: String) -> void:
	var gone := _by_sign(who) if who != "" else NOBODY
	for i in hand.photos.size():
		hand.photos[i].modulate.a = 0.0 if i == gone else 1.0
	signs.away_face = gone
	signs.away = int(model.crew[gone].get("site", NOWHERE)) if gone != NOBODY else NOWHERE
	signs.queue_redraw()


## Something is to be chosen at the photo at `site`.
func wait_at(site: int) -> void:
	signs.state["waits"].append([site, AT_PHOTO])


## What waited at `site` is chosen: the sign goes.
func chosen(site: int) -> void:
	signs.hot = NOWHERE
	signs.state["waits"] = signs.state["waits"].filter(func(w: Array) -> bool: return w[0] != site)
	signs.queue_redraw()


## `who` has level `n` now: the number stands where the sign stood, for a moment.
func levelled(who: String, n: int) -> void:
	var site := int(model.crew[_by_sign(who)].get("site", NOWHERE))
	chosen(site)
	signs.state["levels"] = signs.state.get("levels", []) + [[site, AT_PHOTO, n, _by_sign(who)]]
	signs.number = 1.0
	var fade := signs.create_tween()  # it stands still with the city while a page is open
	fade.tween_interval(tell.number_stays)
	fade.tween_property(signs, ^"number", 0.0, tell.number_goes)
	fade.tween_callback(func() -> void: signs.state["levels"] = [])


## The house beats once: something came home.
func beat() -> void:
	_mended()


## All is told: from here on it is the city view and nothing else, with the signs of what waits.
func _give_over() -> void:
	if case == null:
		return  # it is told already
	clock = seconds()
	show_at(clock)
	if _end != null:
		_end.leave(1.0)
		_end.queue_free()
		_end = null
	world().drop_street()
	stage.set_seed(NOWHERE)
	news = false
	hand.earned = 0
	for p in hand.photos:
		p.modulate.a = 1.0
	choice.site = NOWHERE
	choice.person = NOBODY
	position = Vector2.ZERO
	if _word != null:  # it is read a moment longer, then it goes; what it says is on the map
		var o := _opening.look
		_leaves = _word.create_tween()
		_leaves.tween_interval(0.0 if _opening.hq else o.word_stays)
		_leaves.tween_property(_word, ^"modulate:a", 0.0, o.word_goes)
		_leaves.tween_callback(_word.queue_free)
		_word = null
	var c := case
	case = null
	show_model(c.after)
	end_motion()
	answered.emit()


## MotionSkip: the word of what opened is still there after the news.
func motion_running() -> bool:
	return _leaves != null and _leaves.is_running()


## MotionSkip: a press takes it away.
func complete_motion() -> void:
	if motion_running():
		_leaves.custom_step(60.0)  # longer than it can take


## The one camera at `p`; what hangs on places goes with it.
func _stand(p: WorldPose) -> void:
	world().show_from(p)
	if p.wide > _near.wide * world().numbers.screen_out.y:  # deeper down nothing of the view is seen, and places lie behind the camera
		hand.arrange()
	marks.queue_redraw()


## The picture `t` seconds after the city was there.
func show_at(t: float) -> void:
	var up := clampf(t / _way.seconds(), 0.0, 1.0) if _way.seconds() > 0.0 else 1.0
	told.time = clampf((t - _news_at()) * _pace(), 0.0, CityNews.seconds(told.news))
	var begun := t >= _news_at()
	var pose := _way.at(t) as WorldPose
	var state := {"waits": _still.duplicate()}
	var key := ""
	var won := case.won()
	var deeper := won and case.site in case.before.ours  # a deeper site of a place that was ours: it never goes dark
	var front := 1.0 if deeper else 0.0
	var lamps := {}
	var dark := 0.0
	var photo := up
	var pop := 0.0
	var locked := false
	var ring := 0.0
	moves.put("heat", case.before.heat)
	moves.put("heat+", 1.0)
	moves.put("money", lerpf(case.before.money, case.after.money, clampf((t - way_seconds()) / tell.money_seconds, 0.0, 1.0)))
	hand.earned = case.after.money - case.before.money if begun else 0
	hand.queue_redraw()
	line.add = case.after.heat - case.before.heat
	line.due = false
	line.next = _crossed
	line.over = _crossed != CityViewModel.NO_LINE and case.after.heat >= _crossed
	for id in case.before.places():
		lamps[id] = look.lamp_rest if case.site == NOWHERE else look.lamp_other
	if deeper and begun:  # no front runs, so the camera draws back at once
		pose = _back.at(t - way_seconds()) as WorldPose
		key += "u"
		lamps.erase(case.site)
	var wanted := NOWHERE
	var burns := 1.0
	var waking := 0.0
	var opens := -1.0
	for n in told.news:
		var into := told.into(n)
		if not begun or into < 0.0:
			break
		var u := told.share(n)
		match n.kind:
			K.GROUND:
				if into > tell.black:
					key += "g"
					front = (into - tell.black) / (n.seconds - tell.black)
				lamps.erase(case.site)
				if into > n.seconds:
					pose = _back.at(into - n.seconds) as WorldPose
					key += "u"
					for id: int in lamps:
						lamps[id] = lerpf(look.lamp_other, look.lamp_rest, clampf((into - n.seconds) / tell.draw_back, 0.0, 1.0))
			K.PERSON:
				key += "p"
				pop = 0.35 * maxf(0.0, 1.0 - into / tell.photo)
				locked = into >= tell.photo
				if n.level and into >= tell.photo + tell.padlock:
					key += "v"  # whoever else could take it shows it too
					state["waits"] = state["waits"].filter(func(w: Array) -> bool: return int(w[0]) != case.site)
					state["waits"].append([case.site, AT_PHOTO, 1.0 + 0.7 * maxf(0.0, 1.0 - (into - tell.photo - tell.padlock) / 0.12)])
			K.POWER:
				key += "b"
				if u < 1.0:  # it flares, then runs out down its length
					burns = tell.flare if u < 0.25 else 1.0 - (u - 0.25) / 0.75
					key += "%d" % n.number
			K.CHOICE:
				state["waits"] = state["waits"].filter(func(w: Array) -> bool: return int(w[0]) != CityViewModel.HOME)
				state["waits"].append([CityViewModel.HOME, AT_HOME, 1.0 + 0.7 * (1.0 - u)])
			K.RECRUIT:
				key += "r"
			K.HEAT:
				moves.put("heat", lerpf(n.number, n.to, u))
				line.add = n.to - roundi(moves.at("heat"))
				if u >= 1.0 and case.after.raid.is_empty():
					line.next = case.after.raid_line()
			K.LAMPS:
				waking = minf(1.0, u / 0.7)
				for i in n.sites.size():
					var v := clampf((into - i * tell.lamp_apart) / (n.seconds * 0.7), 0.0, 1.0)
					if v > 0.15:
						key += "l%d." % i
						lamps[int(String(n.sites[i]))] = v * look.lamp_rest
			K.TIER, K.HQ_OPEN:
				opens = into
				pose = _opening.way.at(into) as WorldPose
				waking = _opening.wakes(into)
				key += "n" if waking > 0.0 else ""
				key += "o" if _opening.lamp(into, CityViewModel.THEIRS) > 0.0 and _opening.hq else ""
				var back := _opening.map(into)
				for id: int in lamps:
					lamps[id] *= back
				for id: int in case.after.places():
					moves.put("come%d" % id, (back if back > 0.05 else 0.0) if id != CityViewModel.THEIRS else 1.0)
				for i in n.sites.size():
					var id := int(String(n.sites[i]))
					var v := _opening.lamp(into, id)
					if v > 0.15:
						key += "l%d." % i
						lamps[id] = v * look.lamp_rest * (back if id != CityViewModel.THEIRS else 1.0)
			K.RAID:
				key += "x"
				lamps = {}
				line.due = true
				dark = tell.raid_beat * minf(1.0, u * 6.0) if u < 0.7 else lerpf(tell.raid_beat, look.raid_dark, (u - 0.7) / 0.3)
				wanted = int(case.after.raid["to"])
				ring = u
	_model(key)
	var slant := pose if pose.lens <= 0.0 else _near
	_from = Vector3(slant.target.x, slant.target.z, slant.wide) / look.metre
	_to = _from
	moves.put("raid", ring)
	for id: int in model.sites:
		moves.put("own%d" % id, 1.0 if id in model.ours else 0.0)
		moves.put("wake%d" % id, 1.0 if _awake(model, id) else 0.0)
	moves.put("gate", _opening.gate(opens) if opens >= 0.0 and _opening.hq else 1.0 if model.open and _opening == null else 0.0)
	for id: int in lamps:
		moves.put("lamp%d" % id, lamps[id])
	moves.put("dark", dark)
	choice.site = case.site if won and not "p" in key else NOWHERE
	choice.person = case.runner if choice.site != NOWHERE else NOBODY
	marks.picked = NOWHERE
	var rests: Variant = _opening.way.last() if _opening != null else _back.last()  # the last move of the camera: names that came before it would go again
	for id in model.places():  # one that is only in the background: while it is close no names are read
		if won and up > 0.0 and pose != rests and not "l" in key and not "x" in key:
			marks.picked = id if id != case.site else marks.picked
	stage.keep(wanted)
	var dies := case.lost and _dying(t - _dies_at) >= 0
	var lit := (won and front < 1.0) or (dies and _dying(t - _dies_at) % 2 == 0)
	stage.set_seed(case.site if lit else NOWHERE, lerpf(tell.light_reach.x, tell.light_reach.y, up))
	if dies:
		lamps.erase(case.site)
	var seen := 1.0 - World.falls(pose.wide / _near.wide, world().numbers.screen_out) if up < 1.0 else 1.0
	for i in model.in_hand().size():
		moves.put("p%d" % i, seen if i < case.before.in_hand().size() else 1.0)
	_apply()
	_stand(pose)
	_fronts(won, front, waking)
	if burns != 1.0:
		_burn(burns)
	if opens >= 0.0:
		_show_word(opens)
		if _opening.hq:
			_lengths(opens, state)
	lamp_share = seen
	_lights(dark <= 0.0, won, lamps)
	_here = _opening.map(opens) if opens >= 0.0 else 1.0
	state["here"] = _here * seen
	marks.modulate.a = seen
	hand.fade(seen * _here)
	signs.show_state(state)
	_runner(photo, pop, locked, seen)


## The length of their Core that goes out now, `share` of it (above 1: it flares).
func _burn(share: float) -> void:
	var gone := case.power_taken()
	var levels: Array[float] = []
	for i in case.before.powers.size():
		levels.append(share if i == gone else 1.0 if case.before.powers[i] else 0.0)
	world().core.set_levels(levels)


## Their HQ's five lengths flare from the foot up, `t` seconds after its news began; beside each stands the power it is.
func _lengths(t: float, state: Dictionary) -> void:
	var levels: Array[float] = []
	var list := []
	for i in case.after.powers.size():
		levels.append(_opening.length(t, i) if case.after.powers[i] else 0.0)
		if _opening.named(t, i):
			var up := world().core.length_of(i)
			list.append([i, (up.x + up.y) * 0.5, Vector2(_opening.look.names_off, 0), case.after.powers[i], case.after.power_names[i]])
	world().core.set_levels(levels)
	state["lengths"] = list


## Ground that lies open to a fight in `m`, ours or not.
func _awake(m: CityViewModel, id: int) -> bool:
	return id in m.ours or id in m.near or m.free.has(id)


## Whose ground is lit how far: the place just won from its own block. Ground that only now can be fought
## over (`waking`: how far that is) wakes from our border.
func _fronts(won: bool, front: float, waking: float) -> void:
	for id: int in model.sites:
		if won and id == case.site and front < 1.0:
			stage.set_front(id, stage.at(id), front)
		elif waking < 1.0 and _awake(case.after, id) and not _awake(case.before, id):
			stage.set_front(id, stage.edge_towards(id, stage.at(CityViewModel.HOME)), waking, true)
		else:
			stage.set_front(id, stage.at(id), 1.0 if id in model.ours else 0.0)
	stage.set_tower(model.powers, moves.at("gate"))


## The city's facts with all that has been told so far; `key` names it, so that it is made once.
func _model(key: String) -> void:
	if key == _shown:
		return
	_shown = key
	var m := CityViewModel.new()
	var b := case.before
	for f: StringName in [&"far", &"beyond", &"powers", &"power_names", &"boss", &"sites", &"goods", &"lines", &"money", &"health", &"fires", &"gone", &"scars"]:
		m.set(f, b.get(f))
	m.near = case.after.near if "l" in key or "n" in key else b.near
	m.open = b.open or "o" in key
	m.ours = b.ours.duplicate()
	m.free = b.free.duplicate()
	m.crew = b.crew.duplicate(true)
	if case.lost:
		m.crew[case.runner]["lost"] = true
	if "g" in key:
		m.ours.append(case.site)
		m.free.erase(case.site)
	if "u" in key:  # what lies deeper there, if it can be taken now
		m.free.erase(case.site)
		if case.after.free.has(case.site):
			m.free[case.site] = case.after.free[case.site]
	if "p" in key:
		m.crew[case.runner] = case.after.crew[case.runner].duplicate()
	if "v" in key:
		for i in m.crew.size():
			m.crew[i]["level"] = case.after.crew[i].get("level", false)
	if "b" in key:
		m.powers = case.after.powers
	if "r" in key:
		m.crew.append(case.after.crew.back())
	for i in told.news.back().sites.size() if not told.news.is_empty() else 0:
		if "l%d." % i in key:
			var id := int(String(told.news.back().sites[i]))
			m.free[id] = case.after.free[id]
	if "x" in key:
		m.raid = case.after.raid
	model = m
	stage.set_places(m)
	marks.model = m
	hand.deal(m)


## How often the light of the block we lost has changed `t` seconds after it began to go (even: it burns); -1: it is over.
func _dying(t: float) -> int:
	var n := 0
	for at in tell.dying:
		n += 1 if t >= at else 0
	return n if n < tell.dying.size() else -1


## The lamps (`on`): none while a raid is at hand, none at the place just won, whose own block is the light.
func _lights(on: bool, won: bool, lamps: Dictionary) -> void:
	var list := []
	for id: int in lamps:
		if id == case.site and won:
			continue
		var p := stage.at(id)
		list.append(Vector4(p.x, p.y, look.lamp_reach * (look.finale_reach if id == CityViewModel.THEIRS else 1.0), lamps[id] * lamp_share if on else 0.0))
	stage.set_spots(list)


## The photo of who comes back: on the wall, then small at the place, where it is locked. Who won nothing goes to the hand.
func _runner(up: float, pop: float, locked: bool, seen: float) -> void:
	if case.site == NOWHERE or _wall == Vector4.ZERO:
		return
	for i in hand.photos.size():
		hand.photos[i].modulate.a = (seen if i != case.runner else 1.0) * _here
	var p := hand.photos[case.runner]
	var at := marks.px(case.site)
	var off := hand.beside_name(case.site, look.posted_at)
	if not Rect2(-size, size * 3.0).has_point(at):  # not in front of the camera yet
		at = Vector2(_wall.x, _wall.y)
	var from := _wall
	if not case.won():  # it crosses our lit city and must not hide it
		from.z = lerpf(_wall.z, tell.photo_lost_size, smoothstep(0.0, tell.photo_shrinks, up))
	elif up < 1.0:  # the place lies outside the picture for a moment: the photo waits at its edge
		var half := look.card_size * 0.5
		at = at.clamp(half - off, size - half - off)
	var goal := Vector4(at.x + off.x, at.y + off.y, look.posted_scale, 3.0 if case.site % 2 == 0 else -3.0)
	if not case.won():
		goal = hand._hand_at(case.before.in_hand().find(case.runner))
	var now := from.lerp(goal, CameraPath.eased(&"travel", minf(1.0, up / 0.8)))
	p.visible = true
	p.stand(Vector2(now.x, now.y), now.z * (1.0 + pop), now.w)
	p.lit = false
	p.posted = locked
	p.z_index = 1
	p.queue_redraw()
	for i in hand.photos.size():
		var post := int(model.crew[i].get("site", NOWHERE)) if i < model.crew.size() else NOWHERE
		if marks.posts.has(post):
			marks.posts[post] = marks.px(post).lerp(hand.photos[i].area().get_center(), _here)
