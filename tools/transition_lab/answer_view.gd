class_name AnswerView
extends CityView
## Lab: the real city view while it answers a run: E1's second half (one light in the night, the city rises round it) and E2 (what
## changed). What is told and when comes from `CityNews` and `CityNewsLookData`; here one clock shows it (`show_at`), so any second can
## be looked at. A press ends it and acts, as everywhere in the city view.

const K := CityNewsItem.Kind
## Where the waiting sign stands: at a photo's upper left corner, at our HQ.
const AT_PHOTO := Vector2(14, -58)
const AT_HOME := Vector2(24, -22)
## The runner's photo beside the one light, while all is dark (px from it).
const BESIDE := Vector2(180, -40)

var tell: CityNewsLookData = load(CityNewsLookData.CONFIG_PATH)
var case: AnswerCases
var news: CityNewsRun
var light: AnswerLight
var signs: AnswerNews
## Seconds since the city was there, all dark but for one light; below 0: not yet.
var clock := 0.0
var playing := false
var _way: CameraPath
var _back: CameraPath
var _shown := ""
var _ring: PencilSet
var _crossed := 0


## Opens the city as it stood before `p_case`'s run ended, in the night.
func open_case(p_case: AnswerCases) -> void:
	case = p_case
	var c := case.campaign
	var map := AnswerLight.built(CityLabCampaign.MAP, CityLabCampaign.city, c.from, c.to, tell.road_beside)
	open(CityLabCampaign.city, map, c.from, c.to, case.before)
	light = AnswerLight.new(stage, map, c.from, c.to, tell)
	signs = AnswerNews.new(stage)
	signs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	signs.z_index = 2  # over the photo it stands at
	add_child(signs)
	signs.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ring = PencilSet.under(signs)
	_crossed = case.before.next_line()
	news = CityNewsRun.new(CityNews.between(case.was, case.now, tell))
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


## Where the run's place is on the screen when the city opens.
func light_px() -> Vector2:
	_stand(_way.at(0.0) as CityPose)
	return marks.px(case.site)


## How long it takes from the night to the first news, and in all.
func way_seconds() -> float:
	return tell.night + tell.rise + tell.breath


func seconds() -> float:
	return way_seconds() + CityNews.seconds(news.news)


func play() -> void:
	clock = 0.0
	playing = true


func _process(dt: float) -> void:
	if case == null:
		return
	moves.step(dt)
	if playing:
		clock = minf(clock + dt, seconds())
	show_at(clock)


func _gui_input(event: InputEvent) -> void:
	if case != null and event is InputEventMouseButton and event.is_pressed():
		_give_over()
	super(event)


## All is told: from here on it is the city view and nothing else.
func _give_over() -> void:
	light.set_front(0, 0.0)
	signs.show_state({})
	marks.modulate.a = 1.0
	hand.self_modulate.a = 1.0
	var c := case
	case = null
	choice = CityViewChoice.new()
	show_model(c.after)
	end_motion()


func _stand(p: CityPose) -> void:
	_from = Vector3(p.target.x, p.target.z, p.wide) / look.metre
	_to = _from
	stage.stand(_to)


## The picture `t` seconds after the city was there.
func show_at(t: float) -> void:
	var up := clampf((t - tell.night) / tell.rise, 0.0, 1.0)
	news.time = clampf(t - way_seconds(), 0.0, CityNews.seconds(news.news))
	var begun := t >= way_seconds()
	var pose := _way.at(t - tell.night) as CityPose
	var state := {"waits": [], "powers_lost": 0}
	var key := ""
	var won := case.site != 0 and not case.lost
	var front := 0.0
	var lamps := {}
	var dark := 1.0 - floorf(clampf((t - tell.night) / tell.night, 0.0, 1.0) * 3.0) / 3.0 if case.site != 0 else 0.0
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
	for n in news.news:
		var into := news.into(n)
		if not begun or into < 0.0:
			break
		var u := news.share(n)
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
				state["powers_lost"] = n.number + 1
				state["power_goes"] = u < 0.75
				state["power_flash"] = maxf(0.0, 1.0 - u * 2.0)
			K.CHOICE:
				state["waits"].append([CityViewModel.HOME, AT_HOME, 1.0 + 0.7 * (1.0 - u)])
			K.RECRUIT:
				key += "r"
			K.HEAT:
				moves.put("heat", lerpf(n.number, n.to, u))
				line.add = n.to - roundi(moves.at("heat"))
				line.over = line.over and u < 1.0
				if u >= 1.0:
					line.next = case.after.next_line()
			K.LAMPS:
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
	light.set_front(case.site if won and front < 1.0 else 0, front)
	var seen := smoothstep(0.55, 0.9, up) if case.site != 0 else 1.0
	for i in model.in_hand().size():
		moves.put("p%d" % i, seen if i < case.before.in_hand().size() else 1.0)
	_apply()
	marks.hit = wanted
	stage._smoke.visible = up > 0.0 or case.site == 0  # no light of theirs reaches it
	_lights(dark <= 0.0, won, lamps)
	marks.modulate.a = seen
	hand.self_modulate.a = seen
	line.visible = up > 0.0 or case.site == 0
	signs.show_state(state)
	_draw_ring()
	_runner(photo, pop, locked, seen)


## The city's facts with all that has been told so far; `key` names it, so that it is made once.
func _model(key: String) -> void:
	if key == _shown:
		return
	_shown = key
	var m := CityViewModel.new()
	var b := case.before
	for f: StringName in [&"sites", &"goods", &"lines", &"money", &"health", &"fires", &"open", &"gone"]:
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
	if "r" in key:
		m.crew.append(case.after.crew.back())
	for i in news.news.back().sites.size() if not news.news.is_empty() else 0:
		if "l%d" % i in key:
			var id := int(String(news.news.back().sites[i]))
			m.free[id] = case.after.free[id]
	if "x" in key:
		m.free = {}
	model = m
	stage.set_places(m)
	marks.model = m
	hand.deal(m)


## The lamps (`on`): none in the night, none at the place just won, whose own block is the light.
func _lights(on: bool, won: bool, lamps: Dictionary) -> void:
	var list := []
	for id: int in lamps:
		if id == case.site and won:
			continue
		var p := stage.at(id)
		list.append(Vector4(p.x, p.y, look.lamp_reach, lamps[id] if on else 0.0))
	stage.set_spots(list)


## The photo of who comes back: beside the one light, then small at the place, where it is locked. Who is lost goes to the hand.
func _runner(up: float, pop: float, locked: bool, seen: float) -> void:
	if case.site == 0:
		return
	for i in hand.photos.size():
		hand.photos[i].modulate.a = seen if i != case.runner else 1.0
	var p := hand.photos[case.runner]
	var at := marks.px(case.site)
	var from := Vector4(at.x + BESIDE.x, at.y + BESIDE.y, tell.photo_size, -4.0)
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
