class_name AnswerView
extends CityView
## Lab: the real city view while it answers a run: the upper half of E1's flight (from over the site up to the lean on it; no cut, nothing
## goes dark) and E2 (what changed). What is told and when comes from `CityNews` and `CityNewsLookData`; here one clock shows it (`show_at`), so any second can
## be looked at. A press ends it and acts, as everywhere in the city view.

## Our HQ was pressed while a choice waits there.
signal home_pressed

const K := CityNewsItem.Kind
## Where the waiting sign stands: at a photo's upper left corner, at our HQ.
const AT_PHOTO := Vector2(14, -58)
const AT_HOME := Vector2(24, -22)
## The runner's photo beside the lit block where the flight comes in (px from it).
const BESIDE := Vector2(180, -40)

var tell: CityNewsLookData = load(CityNewsLookData.CONFIG_PATH)
var case: AnswerCases
## What is told, and how far it is.
var told: CityNewsRun
var light: AnswerLight
var signs: AnswerNews
## Seconds since the flight came in over the site.
var clock := 0.0
var playing := false
## A choice waits at our HQ.
var choosing := false
var _way: CameraPath
var _back: CameraPath
var _shown := ""
var _ring: PencilSet
var _crossed := 0


## Opens the city as it stood before `p_case`'s run ended.
func open_case(p_case: AnswerCases) -> void:
	case = p_case
	var c := case.campaign
	var map := AnswerLight.built(CityLabCampaign.MAP, CityMeshes.of_session().borrow_far().city, c.from, c.to, tell.road_beside)
	open(CityLabCampaign.CITY, map, c.from, c.to, case.before)
	light = AnswerLight.new(stage, map, c.from, c.to, tell)
	signs = AnswerNews.new(stage)
	signs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	signs.z_index = 2  # over the photo it stands at
	add_child(signs)
	signs.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ring = PencilSet.under(signs)
	_crossed = case.before.next_line()
	news = true  # fronts and tower are led from here
	told = CityNewsRun.new(CityNews.between(case.was, case.now, tell))
	var rest := stage.rest(case.after)
	var here := stage.rest(case.before)
	if case.site != 0 and not case.lost:
		here = stage.leaned(here, case.site)
	stage.stand(rest)
	var last := CityPose.of(stage.camera)
	stage.stand(here)
	var near := CityPose.of(stage.camera)
	_way = CameraPath.new(near)
	if case.site != 0:
		var on := marks.px(case.site)
		stage.stand(stage._on(on, tell.first_wide, on))
		_way = CameraPath.new(CityPose.of(stage.camera)).to(near, tell.rise, &"land")
	_back = CameraPath.new(near).to(last, tell.draw_back, &"land")


## How long this half of the flight takes to the first news, and all of it.
func way_seconds() -> float:
	return tell.rise + tell.breath if case.site != 0 else tell.breath


func seconds() -> float:
	return way_seconds() + CityNews.seconds(told.news)


func play() -> void:
	clock = 0.0
	playing = true


func _process(dt: float) -> void:
	if case == null:
		super(dt)
		signs.queue_redraw()  # they stand at places, and the camera may be on its way
		return
	moves.step(dt)
	if playing:
		clock = minf(clock + dt, seconds())
	show_at(clock)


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
		var site := marks.free_at(b.position, look.point_reach) if marks.modulate.a > 0.5 else 0
		_give_over()
		if case == null and b.button_index == MOUSE_BUTTON_LEFT and site != 0:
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
	clock = seconds()
	show_at(clock)
	if case.now.raid_due:  # nothing can be taken now: the picture waits for the raid (F7)
		return
	light.set_front(0, 0.0)
	light.keep(0)
	news = false
	for p in hand.photos:
		p.modulate.a = 1.0
	choice.site = 0
	choice.person = NOBODY
	marks.hit = 0
	_ring.begin()
	_ring.end()
	var c := case
	choosing = c.now.choices > c.was.choices
	case = null
	show_model(c.after)
	end_motion()


func _stand(p: CityPose) -> void:
	_from = Vector3(p.target.x, p.target.z, p.wide) / look.metre
	_to = _from
	stage.stand(_to)


## The picture `t` seconds after the city was there.
func show_at(t: float) -> void:
	var up := clampf(t / tell.rise, 0.0, 1.0)
	told.time = clampf(t - way_seconds(), 0.0, CityNews.seconds(told.news))
	var begun := t >= way_seconds()
	var pose := _way.at(t) as CityPose
	var state := {"waits": []}
	var key := ""
	var won := case.site != 0 and not case.lost
	var front := 0.0
	var lamps := {}
	var dark := 0.0
	var photo := up
	var pop := 0.0
	var locked := false
	moves.put("heat", case.before.heat)
	moves.put("heat+", 1.0)
	line.add = case.after.heat - case.before.heat
	line.next = _crossed
	line.over = case.after.heat >= _crossed
	for id in case.before.places():
		lamps[id] = look.lamp_rest if case.site == 0 else look.lamp_other
	var wanted := 0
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
					pose = _back.at(into - n.seconds) as CityPose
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
				state["bar"] = CityViewTower.BARS - 1 - n.number
				if u < 1.0:
					state["power_goes"] = 1.0 - u
			K.CHOICE:
				state["waits"].append([CityViewModel.HOME, AT_HOME, 1.0 + 0.7 * (1.0 - u)])
			K.RECRUIT:
				key += "r"
			K.HEAT:
				moves.put("heat", lerpf(n.number, n.to, u))
				line.add = n.to - roundi(moves.at("heat"))
				if u >= 1.0 and not case.now.raid_due:
					line.next = case.after.next_line()
			K.LAMPS:
				waking = minf(1.0, u / 0.7)
				for i in n.sites.size():
					var v := clampf((into - i * tell.lamp_apart) / (n.seconds * 0.7), 0.0, 1.0)
					if v > 0.15:
						key += "l%d" % i
						lamps[int(String(n.sites[i]))] = v * look.lamp_rest
			K.RAID:
				key += "x"
				lamps = {}
				line.next = 0
				state["crossed"] = _crossed
				state["crossed_size"] = 1.0 + 0.6 * maxf(0.0, 1.0 - into / 0.2)
				dark = tell.raid_beat * minf(1.0, u * 6.0) if u < 0.7 else lerpf(tell.raid_beat, tell.raid_dark, (u - 0.7) / 0.3)
				wanted = case.campaign.target
	_model(key)
	_stand(pose)
	for id: int in model.sites:
		moves.put("own%d" % id, 1.0 if id in model.ours else 0.0)
		moves.put("wake%d" % id, 1.0 if _awake(model, id) else 0.0)
	moves.put("gate", 1.0 if model.open else 0.0)
	for id: int in lamps:
		moves.put("lamp%d" % id, lamps[id])
	moves.put("dark", dark)
	choice.site = case.site if won and not "p" in key else 0
	choice.person = case.runner if choice.site != 0 else NOBODY
	marks.picked = 0
	for id in model.places():  # one that is only in the background: while it is close no names are read
		if won and up > 0.0 and pose != _back.last() and not "l" in key and not "x" in key:
			marks.picked = id if id != case.site else marks.picked
	light.keep(wanted)
	light.set_seed(lerpf(tell.light_reach.x, tell.light_reach.y, up))
	var dies := case.lost and _dying(t) >= 0
	light.set_front(case.site if (won and front < 1.0) or (dies and _dying(t) % 2 == 0) else 0, front)
	if dies:
		lamps.erase(case.site)
	var seen := smoothstep(0.55, 0.9, up) if case.site != 0 else 1.0
	for i in model.in_hand().size():
		moves.put("p%d" % i, seen if i < case.before.in_hand().size() else 1.0)
	_apply()
	marks.hit = wanted
	_fronts(won, front, waking)
	_lights(dark <= 0.0, won, lamps)
	marks.modulate.a = seen
	hand.self_modulate.a = seen
	signs.show_state(state)
	_draw_ring()
	_runner(photo, pop, locked, seen)


## Ground that lies open to a fight in `m`, ours or not.
func _awake(m: CityViewModel, id: int) -> bool:
	return id in m.ours or id in m.near or m.free.has(id)


## Whose ground is lit how far: the place just won by the lab's own front, the rest by the city view's. Ground that only now can be fought
## over (`waking`: how far that is) wakes from our border.
func _fronts(won: bool, front: float, waking: float) -> void:
	for id: int in model.sites:
		if won and id == case.site and front < 1.0:
			stage.set_front(id, stage.at(id), 0.0)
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
	for f: StringName in [&"powers", &"sites", &"goods", &"lines", &"money", &"health", &"fires", &"open", &"gone"]:
		m.set(f, b.get(f))
	m.near = case.after.near if "l" in key else b.near
	m.ours = b.ours.duplicate()
	m.free = b.free.duplicate()
	m.crew = b.crew.duplicate(true)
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
		m.free = {}
	model = m
	stage.set_places(m)
	marks.model = m
	hand.deal(m)


## How often the light of the block we lost has changed `t` seconds into the flight (even: it burns); -1: it is over.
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
		list.append(Vector4(p.x, p.y, look.lamp_reach, lamps[id] if on else 0.0))
	stage.set_spots(list)


## The photo of who comes back: beside the lit block, then small at the place, where it is locked. Who is lost goes to the hand.
func _runner(up: float, pop: float, locked: bool, seen: float) -> void:
	if case.site == 0:
		return
	for i in hand.photos.size():
		hand.photos[i].modulate.a = seen if i != case.runner else 1.0
	var p := hand.photos[case.runner]
	var at := marks.px(case.site)
	var from := Vector4(at.x + BESIDE.x, at.y + BESIDE.y, tell.photo_lost_size if case.lost else tell.photo_size, -4.0)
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


func _draw_ring() -> void:
	_ring.begin()
	if marks.hit != 0:
		_ring.circle("hit", marks.px(marks.hit), Vector2(34, 27), GreasePencilMark.Ink.THREAT, 9, 1.0, true)
	_ring.end()
