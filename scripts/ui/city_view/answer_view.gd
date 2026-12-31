class_name AnswerView
extends CityView
## The city view on the World that also answers a run: E1's flight (out of the street of the run up to the lean on its site; no cut) and E2 (what changed).
## It is given a `CityTurn`; what is told and when comes from `CityNews` and `CityNewsLookData`. One clock shows it (`show_at`), so any second can be looked at. A press ends it and acts, as everywhere in the city view.

## Our HQ was pressed while a choice waits there.
signal home_pressed
## All of a run is told: the city is the player's again.
signal answered

const K := CityNewsItem.Kind
## Where the waiting sign stands: at a photo's upper left corner, at our HQ.
const AT_PHOTO := Vector2(14, -58)
const AT_HOME := Vector2(24, -22)
const NOWHERE := CityViewModel.NOWHERE

var tell: CityNewsLookData = load(CityNewsLookData.CONFIG_PATH)
var case: CityTurn
## What is told, and how far it is.
var told: CityNewsRun
var signs: AnswerNews
## Seconds since the camera left the street.
var clock := 0.0
var playing := false
## A choice waits at our HQ.
var choosing := false
var _way: CameraPath
var _back: CameraPath
var _near: WorldPose
var _dies_at := 0.0
## The run's end, whose last picture the flight takes over; its lights in the street stay until the street goes.
var _end: RunEndStage = null
var _asleep := false
## Where its photo hangs: the middle (px), its size as a share of a card in the hand, its tilt.
var _wall := Vector4.ZERO
var _shown := ""
var _crossed := 0


func _init() -> void:
	super(World.of_session())


## See CityView.
func open(city: String, map: Texture2D, from: float, to: float, p_model: CityViewModel) -> void:
	super(city, map, from, to, p_model)
	signs = AnswerNews.new(stage)
	signs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	signs.z_index = 2  # over the photo it stands at
	add_child(signs)
	signs.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## The run `turn` is over: gets ready to tell it, on the city as it stood before. `take_over` and `play` start it.
func answer(turn: CityTurn) -> void:
	case = turn
	choice.market = false
	undo_all()
	_shown = "?"  # nothing yet: the first picture makes its facts
	_dies_at = 0.0
	_wall = Vector4.ZERO
	clock = 0.0
	playing = false
	_crossed = case.before.next_line()
	news = true  # fronts and tower are led from here
	told = CityNewsRun.new(case.news(tell))
	var now := world().shown()
	var rest := stage.rest(case.after)
	var here := stage.rest(case.before)
	if case.site != NOWHERE and not case.lost:
		here = stage.leaned(here, case.site)
	_near = world().on_slant(here)
	_way = CameraPath.new(_near)
	_back = CameraPath.new(_near).to(world().on_slant(rest), tell.draw_back, &"land")
	world().show_from(now if _asleep else _near)  # the run's camera stays in its street


func world() -> World:
	return stage as World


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
	_way = CameraPath.new(world().shown()).to(_near, tell.rise)
	while _dies_at < tell.rise and (_way.at(_dies_at) as WorldPose).wide < tell.dying_from * look.metre:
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
	return way_seconds() + CityNews.seconds(told.news)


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
	var home := choosing and event is InputEventMouse and marks.px(CityViewModel.HOME).distance_to((event as InputEventMouse).position) < look.coin_home * 1.4
	if signs != null and signs.hot != home:
		signs.hot = home
		signs.queue_redraw()
	if case == null and home and b != null:
		if b.is_pressed() and b.button_index == MOUSE_BUTTON_LEFT:
			signs.hot = false  # the page comes between it and the pointer
			home_pressed.emit()
		accept_event()
	elif case == null:
		super(event)
	elif b != null and b.is_pressed():
		var site := marks.free_at(b.position, look.point_reach) if marks.modulate.a > 0.5 else NOWHERE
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


## What waited at our HQ is chosen: the sign goes.
func chosen() -> void:
	choosing = false
	signs.hot = false
	signs.state["waits"] = signs.state["waits"].filter(func(w: Array) -> bool: return w[0] != CityViewModel.HOME)
	signs.queue_redraw()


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
	for p in hand.photos:
		p.modulate.a = 1.0
	choice.site = NOWHERE
	choice.person = NOBODY
	var c := case
	choosing = choosing or c.brings_choice()
	case = null
	show_model(c.after)
	end_motion()
	answered.emit()


## The one camera at `p`; what hangs on places goes with it.
func _stand(p: WorldPose) -> void:
	world().show_from(p)
	if p.wide > _near.wide * world().numbers.screen_out.y:  # deeper down nothing of the view is seen, and places lie behind the camera
		hand.arrange()
	marks.queue_redraw()


## The picture `t` seconds after the city was there.
func show_at(t: float) -> void:
	var up := clampf(t / _way.seconds(), 0.0, 1.0) if _way.seconds() > 0.0 else 1.0
	told.time = clampf(t - way_seconds(), 0.0, CityNews.seconds(told.news))
	var begun := t >= way_seconds()
	var pose := _way.at(t) as WorldPose
	var state := {"waits": []}
	var key := ""
	var won := case.site != NOWHERE and not case.lost
	var front := 0.0
	var lamps := {}
	var dark := 0.0
	var photo := up
	var pop := 0.0
	var locked := false
	var ring := 0.0
	moves.put("heat", case.before.heat)
	moves.put("heat+", 1.0)
	line.add = case.after.heat - case.before.heat
	line.due = false
	line.next = _crossed
	line.over = case.after.heat >= _crossed
	for id in case.before.places():
		lamps[id] = look.lamp_rest if case.site == NOWHERE else look.lamp_other
	var wanted := NOWHERE
	var burns := 1.0
	var waking := 0.0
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
					for id: int in lamps:
						lamps[id] = lerpf(look.lamp_other, look.lamp_rest, clampf((into - n.seconds) / tell.draw_back, 0.0, 1.0))
			K.PERSON:
				key += "p"
				pop = 0.35 * maxf(0.0, 1.0 - into / tell.photo)
				locked = into >= tell.photo
				if n.level and into >= tell.photo + tell.padlock:
					state["waits"].append([case.site, AT_PHOTO, 1.0 + 0.7 * maxf(0.0, 1.0 - (into - tell.photo - tell.padlock) / 0.12)])
			K.POWER:
				key += "b"
				if u < 1.0:  # it flares, then runs out down its length
					burns = tell.flare if u < 0.25 else 1.0 - (u - 0.25) / 0.75
					key += "%d" % n.number
			K.CHOICE:
				state["waits"].append([CityViewModel.HOME, AT_HOME, 1.0 + 0.7 * (1.0 - u)])
			K.RECRUIT:
				key += "r"
			K.HEAT:
				moves.put("heat", lerpf(n.number, n.to, u))
				line.add = n.to - roundi(moves.at("heat"))
				if u >= 1.0 and case.after.raid.is_empty():
					line.next = case.after.next_line()
			K.LAMPS, K.TIER, K.HQ_OPEN:
				if n.kind == K.HQ_OPEN:
					key += "h"
				waking = minf(1.0, u / 0.7)
				for i in n.sites.size():
					var v := clampf((into - i * tell.lamp_apart) / (n.seconds * 0.7), 0.0, 1.0)
					if v > 0.15:
						key += "l%d" % i
						lamps[int(String(n.sites[i]))] = v * look.lamp_rest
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
	moves.put("gate", 1.0 if model.open else 0.0)
	for id: int in lamps:
		moves.put("lamp%d" % id, lamps[id])
	moves.put("dark", dark)
	choice.site = case.site if won and not "p" in key else NOWHERE
	choice.person = case.runner if choice.site != NOWHERE else NOBODY
	marks.picked = NOWHERE
	for id in model.places():  # one that is only in the background: while it is close no names are read
		if won and up > 0.0 and pose != _back.last() and not "l" in key and not "x" in key:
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
	lamp_share = seen
	_lights(dark <= 0.0, won, lamps)
	marks.modulate.a = seen
	hand.self_modulate.a = seen
	signs.show_state(state)
	_runner(photo, pop, locked, seen)


## The length of their Core that goes out now, `share` of it (above 1: it flares).
func _burn(share: float) -> void:
	var gone := case.power_taken()
	var levels: Array[float] = []
	for i in case.before.powers.size():
		levels.append(share if i == gone else 1.0 if case.before.powers[i] else 0.0)
	world().core.set_levels(levels)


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
	for f: StringName in [&"far", &"powers", &"boss", &"sites", &"goods", &"lines", &"money", &"health", &"fires", &"open", &"gone"]:
		m.set(f, b.get(f))
	m.near = case.after.near if "l" in key else b.near
	m.ours = b.ours.duplicate()
	m.free = b.free.duplicate()
	m.crew = b.crew.duplicate(true)
	if case.lost:
		m.crew[case.runner]["lost"] = true
	if "h" in key:
		m.open = true
	if "g" in key:
		m.ours.append(case.site)
		m.free.erase(case.site)
	if "p" in key:
		m.crew[case.runner] = case.after.crew[case.runner]
	if "b" in key:
		m.powers = case.after.powers
	if "r" in key:
		m.crew.append(case.after.crew.back())
	for i in told.news.back().sites.size() if not told.news.is_empty() else 0:
		if "l%d" % i in key:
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
		list.append(Vector4(p.x, p.y, look.lamp_reach, lamps[id] * lamp_share if on else 0.0))
	stage.set_spots(list)


## The photo of who comes back: on the wall, then small at the place, where it is locked. Who is lost goes to the hand.
func _runner(up: float, pop: float, locked: bool, seen: float) -> void:
	if case.site == NOWHERE or _wall == Vector4.ZERO:
		return
	for i in hand.photos.size():
		hand.photos[i].modulate.a = seen if i != case.runner else 1.0
	var p := hand.photos[case.runner]
	var at := marks.px(case.site)
	if not Rect2(-size, size * 3.0).has_point(at):  # not in front of the camera yet
		at = Vector2(_wall.x, _wall.y)
	var from := _wall
	if case.lost:  # it crosses our lit city and must not hide it
		from.z = lerpf(_wall.z, tell.photo_lost_size, smoothstep(0.0, tell.photo_shrinks, up))
	elif up < 1.0:  # the place lies outside the picture for a moment: the photo waits at its edge
		var half := look.card_size * 0.5
		at = at.clamp(half - look.posted_at, size - half - look.posted_at)
	var goal := Vector4(at.x + look.posted_at.x, at.y + look.posted_at.y, look.posted_scale, 3.0 if case.site % 2 == 0 else -3.0)
	if case.lost:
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
			marks.posts[post] = hand.photos[i].area().get_center()
