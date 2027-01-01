class_name CityView
extends Control
## The city between two raids, and the choice of a netrun on it: a place, who goes, JACK IN. Everything stays one picture: pointing at
## a place leans the city towards it, a photo is put down beside it, the market is another content of the hand. It draws a
## CityViewModel and tells upward what the player wants; the rules answer with the next model (`show_model`).
##
## Input: click a place, click or drag a photo, Enter or JACK IN to go; right click, Backspace or empty ground to take back; 1 to 5 the
## hand, Tab the market, left and right the next place. A press never waits: what is on its way is sent on from where it is. A press
## that means nothing here ends what moves. Escape, H and C belong to the panels; whoever opens one calls `hold` first and again after it.

## The run starts: from place `site` with person `person` of the model; `photo` and `coin` are where they stand on the screen.
signal jack_in(site: int, person: int, photo: Rect2, coin: Vector2)
signal bought(kind: String)
## A place is chosen (CityViewModel.NOWHERE: none any more).
signal site_picked(site: int)
signal pulled_out(person: int)
## A photo that is already chosen was clicked again: the crew panel's file.
signal person_opened(person: int)
## The market is asked for, which is not in the hand (`CityHand.only_people`).
signal market_pressed

const GO := "JACK IN"
const PULL_OUT := "PULL OUT  +%d HEAT"
const CALL_BACK := "CALL BACK"
const LOCKED := "HERE UNTIL AFTER THE NEXT RAID"
const NOBODY := CityViewChoice.NOBODY

## While true somebody else plays the news: the view leaves the fronts and the tower on `stage` alone.
var news := false
## How strong the lamps on the places shine: they are signs too, and go when the eye comes down.
var lamp_share := 1.0:
	set(value):
		if lamp_share != value:
			lamp_share = value
			_lamps()
## The same for the chosen place alone while somebody goes there; below 0: as all.
var goal_share := -1.0:
	set(value):
		if goal_share != value:
			goal_share = value
			_lamps()
var look: CityViewLookData = load(CityViewLookData.CONFIG_PATH)
var model: CityViewModel
var choice := CityViewChoice.new()
var moves := CityMoves.new()
var stage: CityViewGround
var marks: CityViewSigns
var hand: CityHand
var line: CityHeatLine
var verb: RaidSticker
## Whose photo on the map has PULL OUT open.
var pulling := NOBODY
var _pull: RaidSticker
var _name: RaidSticker
var _named := CityViewModel.NOWHERE
var _over := Control.new()
var _pencil: PencilSet
var _rest := Vector3.ZERO
var _pose := Vector3.ZERO
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _down := NOBODY
var _wakes: Dictionary = {}  # district -> where its waking starts (metres)
var _down_at := Vector2.ZERO
var _route_of := CityViewModel.NOWHERE
var _dashes: Array[PackedVector2Array] = []
## The same of every place the raid wants, `_dashes` last.
var _ways: Array[Array] = []
var _leads: Array[PackedVector2Array] = []
var _lead_to := Vector2.INF
var _lead_way := PackedVector2Array()
var _ringed := CityViewModel.NOWHERE  # the place whose ring the raid at hand has been given: it stays
var _alarmed := CityViewModel.NOWHERE  # the place whose raid has been announced
var _cut_at := Vector3.ZERO  # where the camera stood when the dashes were laid
var _tip := ""
var _tip_at := Vector2.ZERO
var _dirty := true
var _beat := 0.0


## `ground`: the city it is drawn on, when somebody else holds it (the World); else it brings its own.
func _init(ground: CityViewGround = null) -> void:
	name = "CityView"
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	stage = ground if ground != null else CityViewGround.new(look)
	marks = CityViewSigns.new(stage, moves)
	hand = CityHand.new(marks, moves, choice)
	line = CityHeatLine.new(look)
	_over.name = "Over"
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.draw.connect(_draw_tip)
	if ground is World:
		(ground as World).lend(self)
	for c: Control in ([stage] if ground == null else []) + [marks, _over, hand, line]:
		add_child(c)
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	WorldPanels.here(self, &"city")


## Opens on the city in JSON file `city` with `p_model`. `map`, `from`, `to`: see CityViewGround.open.
func open(city: String, map: Texture2D, from: float, to: float, p_model: CityViewModel) -> void:
	var stood := (stage as World).shown() if stage is World else null
	stage.open(city, map, from, to, size)
	_pencil = PencilSet.under(_over)
	show_model(p_model)
	moves.finish()
	_pose = _to
	_apply()
	FirstNight.over(self, stood)  # a new campaign: it opens with the lights going out


## The campaign after what was done. What changed comes to where it counts: `by` is the good that did it ("repair", "recruit").
func show_model(p_model: CityViewModel, by: String = "") -> void:
	var before := model
	model = p_model
	moves.instant = _instant()
	stage.set_places(model)
	marks.model = model
	choice.fit(model)
	var card: Dictionary = {}
	for g in model.goods:
		if g["do"] == by:
			card = g
	hand.deal(model, card)
	for id: int in model.sites:
		var took := id in model.ours
		moves.go("own%d" % id, 1.0 if took else 0.0, look.front_seconds, look.shift_seconds)  # once the camera stands
		if (took or id in model.near or model.free.has(id)) and moves.at("wake%d" % id) < 1.0:
			_wakes[id] = stage.edge_towards(id, stage.at(CityViewModel.HOME))
			moves.go("wake%d" % id, 1.0, look.front_seconds, look.shift_seconds + look.front_seconds * 0.5)
	moves.go("gate", 1.0 if model.open else 0.0, look.front_seconds, look.shift_seconds + look.front_seconds * 0.5)
	if before == null:
		hand.settle()
		marks.health = model.health
		moves.put("money", model.money)
		moves.put("heat", model.heat)
	else:
		moves.go("heat", model.heat, look.gain_seconds)
		moves.go("money", model.money, look.gain_seconds, look.buy_seconds)
		if by == "repair" and model.health > before.health:
			hand.fly_good(by, marks.spot(CityViewModel.HOME), _mended)
		else:
			marks.health = model.health
		if by == "recruit" and choice.market:
			show_market(false)
	_rest = stage.rest(model)
	_close_pull()
	_follow(look.shift_seconds)


func _mended() -> void:
	marks.health = mini(marks.health + 1, model.health) if hand._flights.size() > 0 else model.health
	moves.put("gain", 1.0)
	moves.go("gain", 0.0, look.gain_seconds)
	_dirty = true


## Takes place `id`. False when it cannot be taken.
func pick_site(id: int) -> bool:
	if not choice.pick(model, id):
		return false
	_close_pull()
	_follow(look.lean_seconds if _named == CityViewModel.NOWHERE else look.shift_seconds)
	return true


## Sends person `i`. False when they are not free.
func send_person(i: int) -> bool:
	if not choice.send(model, i):
		return false
	if choice.market:
		show_market(false)
	_after_person()
	return true


## One step back. False when nothing was chosen.
func undo() -> bool:
	if pulling != NOBODY:
		_close_pull()
		return true
	var site := choice.site
	if not choice.undo():
		return false
	if site != choice.site:
		_follow(look.shift_seconds)
	else:
		_after_person()
	return true


## The hand holds goods (`on`) or people.
func show_market(on: bool) -> void:
	if choice.market == on:
		return
	choice.market = on
	hand.hot = -1
	hand.swap()
	_light()


## The run starts, when both are chosen. True then.
func go() -> bool:
	if not choice.ready():
		return false
	end_motion()
	jack_in.emit(choice.site, choice.person, hand.photos[choice.person].area(), marks.px(choice.site))
	return true


## Everything stands at its end at once; a photo in the air by hand goes home, a sticker that comes off is gone.
func end_motion() -> void:
	_let_go()
	for s: RaidSticker in _leaving:
		if is_instance_valid(s):
			s.queue_free()
	_leaving.clear()
	moves.finish()
	_apply()
	moves.finish()  # what set out as things arrived
	_apply()
	for s: RaidSticker in [verb, _name, _pull]:
		if s != null:
			s.vinyl.complete_motion()


## A panel lies over the city (`on`): all stands still where it is, and goes on afterwards. Only a photo in the air by hand goes home.
func hold(on: bool) -> void:
	if on:
		_let_go()
		if model != null:
			_apply()
	process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT


func _instant() -> bool:
	return Settings.reduce_motion or Settings.reduce_effects or (DisplayServer.get_name() == "headless" and not Motion.force_live)


## The camera, the lights, the name, the Heat line and their raid go to what is chosen now.
func _follow(seconds: float) -> void:
	moves.instant = _instant()
	var raid := _raid()
	var far := not raid.is_empty() and (int(raid["to"]) != choice.site or not (raid.get("way", PackedVector2Array()) as PackedVector2Array).is_empty())  # what is told of it lies elsewhere
	_from = _pose if _pose != Vector3.ZERO else _rest
	_to = _rest if choice.site == CityViewModel.NOWHERE or far else stage.leaned(_rest, choice.site)
	if marks.picked != choice.site:
		site_picked.emit.call_deferred(choice.site)
	marks.picked = choice.site
	stage.stand(_to)
	marks.settle_gives()
	stage.stand(_from)
	moves.put("cam", 0.0)
	moves.go("cam", 1.0, seconds)
	moves.go("far", 1.0 if far else 0.0, seconds)
	_peel_name()
	moves.put("heat+", 0.0)
	moves.put("beat", 0.0)
	moves.put("raid", 0.0)
	moves.put("name", 0.0)
	moves.put("ask", 0.0)
	for i in 4:
		moves.put("gift%d" % i, 0.0)
	_route_of = CityViewModel.NOWHERE
	marks.hit = _ringed if _has_ring() else CityViewModel.NOWHERE
	_preview(model.free[choice.site]["heat"] if choice.site != CityViewModel.NOWHERE else 0)
	if not raid.is_empty():
		moves.go("raid", 1.0, look.raid_after.y - look.raid_after.x, maxf(look.raid_after.x, seconds))
	if choice.site != CityViewModel.NOWHERE:
		moves.go("name", 1.0, 0.01, look.name_after)
		moves.go("heat+", 1.0, look.heat_after.y - look.heat_after.x, look.heat_after.x)
		moves.go("beat", 1.0, look.heat_beat.x, look.heat_after.x)
		for i in (model.free[choice.site]["gives"] as Array).size():
			moves.go("gift%d" % i, 1.0, look.gives_step * 2.0, look.gives_after + i * look.gives_step)
		if choice.person == NOBODY and not choice.market:  # once: these are who could go
			moves.put("ask", 0.0)
			moves.go("ask", 1.0, look.ask_after.y - look.ask_after.x, look.ask_after.x)
	_after_person()


func _after_person() -> void:
	moves.instant = _instant()
	var sent := choice.ready()
	moves.go("aside", 1.0 if sent else 0.0, look.land_seconds, look.fly_seconds if sent else 0.0)
	if not sent:
		moves.put("verb", 0.0)
		if verb != null:
			_drop(verb)
			verb = null
	elif verb == null:
		moves.put("verb", 0.0)
		moves.go("verb", 1.0, 0.01, look.verb_after)
	_light()


## The places that can be taken come up one after the other, lamp, coin and name: when the city is given back after something that hid them.
func raise_lamps() -> void:
	moves.instant = _instant()
	var n := 0
	for id in model.places():
		moves.put("come%d" % id, 0.0)
		moves.go("come%d" % id, 1.0, look.lamp_comes.x, n * look.lamp_comes.y)
		n += 1
	_dirty = true
	_apply()


## The lamps, and how dark the rest is.
func _light() -> void:
	for id in model.places():
		var k := look.lamp_rest
		if choice.site != CityViewModel.NOWHERE and id != choice.site and hand.held == NOBODY:
			k = look.lamp_other
		if id == marks.hot:
			k = look.lamp_hot
		moves.go("lamp%d" % id, k, 0.1)
	var dark := look.raid_dark if not _raid().is_empty() else 0.0
	moves.go("dark", maxf(dark, look.market_dark if choice.market else 0.0), look.dark_seconds)
	moves.go("outside", look.raid_outside if model.raid_shows() else look.finale_outside if model.finale() else 0.0, look.dark_seconds)
	_dirty = true


## The raid to be shown: the one at hand, else the one the picked place would bring (empty: none).
func _raid() -> Dictionary:
	return model.raid if model.raid_shows() else model.raid_of(choice.site)


## The way of the raid at hand is known now: it is drawn from its start.
func draw_way_again() -> void:
	_rest = stage.rest(model)  # where they start comes into the picture
	_follow(look.shift_seconds)
	_route_of = CityViewModel.NOWHERE
	moves.put("raid", 0.0)
	moves.go("raid", 1.0, look.raid_after.y - look.raid_after.x)


## The ring of the raid at hand has been on the map: whatever else is drawn anew, it stays.
func _has_ring() -> bool:
	return model.raid_shows() and _ringed == int(model.raid["to"])


## Somebody else draws the raid at hand: its way, its ring, the name.
func _told() -> bool:
	return model != null and model.raid.get("told", false)


func _preview(add: int) -> void:
	line.add = add
	line.due = not model.raid.is_empty()
	line.next = model.last_line() if line.due else model.raid_line()
	line.over = add > 0 and line.next != CityViewModel.NO_LINE and model.heat + add >= line.next


func _process(dt: float) -> void:
	if model == null:
		return
	hand.speed = lerpf(hand.speed, 0.0, minf(1.0, dt * 8.0))
	if moves.step(dt) or _dirty or hand.held != NOBODY:
		_dirty = false
		_apply()
	_flicker(dt)


## Our HQ is nearly down: its sign turns red and pink again and again, slower than the flash limit; with reduced motion it is red.
func _flicker(dt: float) -> void:
	var low := marks.hurt()
	_beat = fmod(_beat + dt, look.home_flicker.x + look.home_flicker.y) if low and not _instant() else 0.0
	var red := low and _beat < look.home_flicker.x
	if red != marks.home_red:
		marks.home_red = red
		marks.queue_redraw()


## Draws all as `moves` and `choice` stand.
func _apply() -> void:
	_pose = CityViewGround.between(_from, _to, moves.at("cam", 1.0))
	stage.stand(_pose)
	var ground := {}
	for id: int in model.sites:
		var free := model.free.has(id)
		ground[id] = Vector4(1.0 if id in model.ours else 0.0, 1.0 if free else 0.0, 1.0 if moves.at("wake%d" % id) <= 0.0 else 0.0, 0.0)
		if news:
			continue
		var own := moves.at("own%d" % id)
		var wake := moves.at("wake%d" % id)
		if own <= 0.0 and wake > 0.0 and wake < 1.0:
			stage.set_front(id, _wakes[id], wake, true)
		else:
			stage.set_front(id, stage.at(id), own)
	stage.set_ground(ground)
	if not news:
		stage.keep(int(model.raid.get("to", CityViewModel.NOWHERE)))
	if not news:
		stage.set_tower(model.powers, moves.at("gate"))
	_lamps()
	stage.set_fires(model.fires.map(func(id: int) -> Vector4: return Vector4(stage.at(id).x, stage.at(id).y, look.fire.x, look.fire.y)))
	stage.set_hush(moves.at("dark"))
	stage.set_outside(moves.at("outside"))
	line.heat = moves.at("heat")
	line.lines = model.lines
	line.of = String(model.sites[choice.site]["kind"]) if choice.site != CityViewModel.NOWHERE and choice.site != CityViewModel.THEIRS and pulling == NOBODY else ""
	line.beat = moves.at("beat")
	line.drawn = 1.0 if pulling != NOBODY else moves.at("heat+")
	line.queue_redraw()
	hand.money = roundi(moves.at("money"))
	if choice.site != CityViewModel.NOWHERE and moves.at("name") >= 1.0 and _name == null:
		_name = _sticker(model.sites[choice.site]["name"], UiTheme.HEADING, RaidSticker.YELLOW, -3.0).stamp_only()
		_named = choice.site
		_name.slap()
	if _name != null:
		var mid := marks.px(choice.site) + look.name_at - _name.size * 0.5
		_name.position = mid.clamp(Vector2(12, 78), size - _name.size - Vector2(12, 12))
	if choice.ready() and moves.at("verb") >= 1.0 and verb == null:
		verb = _sticker(GO, UiTheme.DISPLAY, RaidSticker.PINK, -2.0)
		verb.name = "Go"
		verb.pressed.connect(go)
		verb.position = look.verb_at - Vector2(verb.size.x, verb.size.y * 0.5)
		verb.slap()
	marks.hit = int(_raid().get("to", CityViewModel.NOWHERE)) if (moves.at("raid") >= 1.0 or _has_ring()) and not _told() else CityViewModel.NOWHERE
	marks.also.assign(CityViewModel.wanted(_raid()).map(func(r: Dictionary) -> int: return int(r["to"])).filter(func(id: int) -> bool: return id != marks.hit))
	_ringed = marks.hit if model.raid_shows() and marks.hit != CityViewModel.NOWHERE else _ringed if _has_ring() else CityViewModel.NOWHERE
	_alarm()
	marks.held = hand.held != NOBODY
	if moves.at("leaving") <= 0.0:
		marks.leaving = CityViewModel.NOWHERE
	hand.arrange()
	marks.posts.clear()
	for i in model.crew.size():
		var post := int(model.crew[i].get("site", CityViewModel.NOWHERE))
		if post != CityViewModel.NOWHERE and hand.photos.size() > i and hand.photos[i].posted:
			marks.posts[post] = hand.photos[i].area().get_center()
	marks.why.clear()
	if _tip != "":
		var r := hand.photos[hand.hot_posted].area()
		marks.why = PackedVector2Array([Vector2(r.get_center().x, r.position.y - 4.0), Vector2(line.x_of(model.next_line()), look.heat_bar.end.y + 36.0)])
	marks.queue_redraw()
	_draw_plan()
	_over.queue_redraw()


## Red light flares on the place they want, once for a raid: when the pencil has drawn their way to it.
func _alarm() -> void:
	if not model.raid_shows():
		_alarmed = CityViewModel.NOWHERE
		moves.put("alarm", 0.0)
	elif _alarmed != int(model.raid["to"]) and marks.hit == int(model.raid["to"]) and moves.at("raid") >= 1.0 and not (model.raid.get("way", PackedVector2Array()) as PackedVector2Array).is_empty():
		_alarmed = marks.hit
		if not _instant():
			moves.go("alarm", 1.0, look.alarm_seconds * 0.25)
			moves.then("alarm", 0.0, look.alarm_seconds * 0.75)
	stage.set_alarm(_alarmed, look.alarm_light * moves.at("alarm"))


## What is open flares once, from our HQ outward: here somebody can go now.
func call_out() -> void:
	var home := stage.at(CityViewModel.HOME)
	var all := model.places()
	all.sort_custom(func(a: int, b: int) -> bool:
		var da := home.distance_squared_to(stage.at(a))
		var db := home.distance_squared_to(stage.at(b))
		return a < b if da == db else da < db)
	for n in all.size():
		var key := "call%d" % all[n]
		moves.put(key, 0.0)
		if not moves.instant:
			moves.go(key, 1.0, look.call_seconds * 0.3, n * look.call_step)
			moves.then(key, 0.0, look.call_seconds * 0.7)


func _lamps() -> void:
	if model == null:
		return
	var out := []
	for id in model.places():
		var p := stage.at(id)
		var share := goal_share if goal_share >= 0.0 and id == choice.site else lamp_share
		out.append(Vector4(p.x, p.y, look.lamp_reach * (look.finale_reach if id == CityViewModel.THEIRS else 1.0), (moves.at("lamp%d" % id) + look.call_light * moves.at("call%d" % id)) * moves.at("come%d" % id, 1.0) * share))
	stage.set_spots(out)


func _sticker(word: String, step: int, fill: StringName, tilt: float) -> RaidSticker:
	var s := RaidSticker.new(word, step, fill, tilt)
	s.focus_mode = Control.FOCUS_NONE  # Enter, Tab and the arrows are the city's
	add_child(s)
	s.reset_size()
	return s


var _leaving: Array[RaidSticker] = []


## The sticker comes off and is gone.
func _drop(s: RaidSticker) -> void:
	s.disabled = true
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if moves.instant or s.peel() <= 0.0:
		s.queue_free()
	else:
		_leaving.append(s)
		s.vinyl.motion_finished.connect(func(_k: StringName) -> void:
			_leaving.erase(s)
			s.queue_free(), CONNECT_ONE_SHOT)


func _peel_name() -> void:
	if _name != null:
		marks.leaving = _named
		moves.put("leaving", 1.0)
		moves.go("leaving", 0.0, look.gain_seconds)
		_drop(_name)
	_name = null
	_named = CityViewModel.NOWHERE


# ---- pencil: red where they come if this run is made, yellow what a good would change

func _draw_plan() -> void:
	_pencil.begin()
	var raid := _raid() if not _told() else {}
	var share := moves.at("raid")
	if not raid.is_empty() and (share > 0.0 or _has_ring()):
		if _route_of != int(raid["to"]) or _cut_at != _pose:  # it lies on the ground, also while the camera moves
			_cut_at = _pose
			_route_of = int(raid["to"])
			_ways.clear()
			for r in CityViewModel.wanted(raid):
				_ways.append(_cut(r.get("way", PackedVector2Array()), marks.spot(int(r["to"]))))
			_dashes = _ways.back()
			_leads = _lead(raid.get("way", PackedVector2Array()))
		var wanted := CityViewModel.wanted(raid)
		marks.over.clear()
		for k in _ways.size():
			var way := _ways[k]
			var to := int(wanted[k]["to"])
			for i in ceili(share * way.size()):
				var dash: Array[PackedVector2Array] = [way[i]]
				if i == way.size() - 1:
					dash = PencilShapes.arrow(way[i], 22.0, 5)
				if to not in marks.over and RaidLine.meets(dash, marks.name_under(to).grow(4.0)):
					marks.over.append(to)
				_pencil.stroke("way%d" % i if k == _ways.size() - 1 else "way%d_%d" % [i, k], dash, GreasePencilMark.Ink.THREAT, 1.0, 0.0, false, 5, true)
			if share >= 1.0 or _has_ring():
				var last := wanted.size() > 1 and k == _ways.size() - 1
				_pencil.circle("hit" if k == _ways.size() - 1 else "hit_%d" % k, marks.spot(to), look.wanted_ring * (look.wanted_last if last else 1.0), GreasePencilMark.Ink.THREAT, 9, 1.0, true)
	if choice.market and hand.hot >= 0 and hand.hot < model.goods.size() and not hand.goods[hand.hot].shut:
		if model.goods[hand.hot]["do"] == "repair":
			_pencil.circle("aim", marks.spot(CityViewModel.HOME) + Vector2(0, 8), Vector2(58, 44), GreasePencilMark.Ink.PLAN, 3, PencilSet.AUTO, true)
		elif model.goods[hand.hot]["do"] == "recruit":
			_pencil.circle("aim", hand._tab(0).get_center(), Vector2(30, 19), GreasePencilMark.Ink.PLAN, 3, PencilSet.AUTO, true)
	if marks.why.size() == 2:  # why the photo pointed at is locked: dashes to the next raid on the Heat line
		_pencil.stroke("why", _dashed(marks.why[0], marks.why[1]), GreasePencilMark.Ink.PLAN, 1.0, 0.0, false, 7, false)
		_pencil.circle("why_ring", marks.why[1] - Vector2(0, 17), Vector2(19, 16), GreasePencilMark.Ink.PLAN, 7)
	var back := marks.far_way()
	if not back.is_empty():
		_pencil.stroke("from", [back] as Array[PackedVector2Array], GreasePencilMark.Ink.PLAN, 1.0, 0.0, false, 3, false, look.far_line)
	for id in model.gone:  # it was ours, and cannot be won back now
		if model.can_take(id):
			continue
		_pencil.stroke("gone%d" % id, [PackedVector2Array([marks.px(id) + Vector2(-17, 14), marks.px(id) + Vector2(17, -14)])] as Array[PackedVector2Array], GreasePencilMark.Ink.THREAT, 1.0, 0.0, false, id + 2, false)
	_pencil.end()


## A straight line from `a` to `b` in dashes.
func _dashed(a: Vector2, b: Vector2) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	var far := a.distance_to(b)
	var at := 0.0
	while at < far:
		out.append(PackedVector2Array([a.move_toward(b, at), a.move_toward(b, minf(at + look.dash.x, far))]))
		at += look.dash.x + look.dash.y
	return out


## The raid's way (metres) as dashes on the screen, from where it comes into sight to just short of the sign at `end`: the streets lead round it.
func _cut(way: PackedVector2Array, end: Vector2) -> Array[PackedVector2Array]:
	var pts := PackedVector2Array()
	var seen := Rect2(Vector2.ZERO, size).grow(-26.0)
	for p in way:
		var q := stage.pixel(p)
		if pts.size() > 1 and q.distance_to(end) < look.way_short:
			break
		if (pts.is_empty() and seen.has_point(q)) or (not pts.is_empty() and q.distance_to(pts[-1]) > look.dash.y):
			pts.append(q)
	var out: Array[PackedVector2Array] = []
	if pts.size() < 2:
		return out
	pts = PencilShapes.chaikin(pts)
	var dash := PackedVector2Array([pts[0]])
	var run := 0.0
	for i in range(1, pts.size()):
		var from := pts[i - 1]
		while from.distance_to(pts[i]) > 0.01:
			var on := run < look.dash.x
			var step := minf(from.distance_to(pts[i]), (look.dash.x if on else look.dash.x + look.dash.y) - run)
			from = from.move_toward(pts[i], step)
			run += step
			if on:
				dash.append(from)
				if run >= look.dash.x - 0.01:
					out.append(dash)
					run = look.dash.x
			elif run >= look.dash.x + look.dash.y - 0.01:
				run = 0.0
				dash = PackedVector2Array([from])
	out.append(PackedVector2Array([pts[-1], pts[-1] + (end - pts[-1]).normalized() * 14.0]))
	return out


## Why the one pointed at in the hand cannot go to the picked place.
func _why_not_hot() -> String:
	if choice.market or choice.site == CityViewModel.NOWHERE or _told() or hand.hot < 0 or hand.hot >= model.in_hand().size():
		return ""
	return model.too_far(model.in_hand()[hand.hot], choice.site)


## From their HQ along the streets, round our ground and off the way they take from there, to where the raid at hand starts, as dashes on the screen: they are seen to come from there.
func _lead(way: PackedVector2Array) -> Array[PackedVector2Array]:
	var none: Array[PackedVector2Array] = []
	if way.is_empty() or way[0].distance_to(stage.at(CityViewModel.THEIRS)) < look.lead_from:
		return none
	if _lead_to != way[0]:
		_lead_to = way[0]
		var shuns := func(p: Vector2) -> bool:
			return stage.whose(p) in model.ours or (p.distance_to(way[0]) > look.lead_clear and Array(way).any(func(q: Vector2) -> bool: return q.distance_to(p) < look.lead_clear))
		_lead_way = CityWays.straight(CityWays.along(CityMeshes.of_session().borrow_far().city, stage.at(CityViewModel.THEIRS), way[0], shuns), shuns)
	return _cut(_lead_way, stage.pixel(way[0]))


func _draw_tip() -> void:
	if not _told() and not _dashes.is_empty() and _route_of != CityViewModel.NOWHERE and moves.at("raid") > 0.0:
		for i in ceili(moves.at("raid") * _leads.size()):
			_over.draw_polyline(_leads[i], Color(Palette.SIGN_RED, look.lead_line.y), look.lead_line.x, true)
		RaidBoardGlyphs.unit(_over, "TROOPER", _dashes[0][0], 14.0, Palette.SIGN_RED)
	var why := _why_not_hot()
	if why != "":
		CityViewSigns.words(_over, why, look.hand_at + Vector2(hand.hot * look.hand_step, -look.lift - 10.0), look.text_name, Palette.STICKER_SAFE)
	if _tip != "":
		CityViewSigns.words(_over, _tip, _tip_at, look.text_name, Palette.STICKER_SAFE)


# ---- PULL OUT: only on the photo of who is locked at a place

func _open_pull(i: int) -> void:
	_close_pull()
	pulling = i
	_tip = ""
	var cost := int(model.crew[i]["pull_out"])
	_pull = _sticker(String(PULL_OUT) % cost if cost > 0 else CALL_BACK, UiTheme.HEADING, RaidSticker.YELLOW, 2.0)
	_pull.pressed.connect(func() -> void: pulled_out.emit(i))
	var r := hand.photos[i].area()
	_pull.position = Vector2(r.get_center().x - _pull.size.x * 0.5, r.end.y + 6.0).clamp(Vector2(12, 80), size - _pull.size - Vector2(12, 12))
	_pull.slap()
	_preview(cost)
	_dirty = true


func _close_pull() -> void:
	if pulling == NOBODY:
		return
	pulling = NOBODY
	_drop(_pull)
	_pull = null
	_preview(model.free[choice.site]["heat"] if choice.site != CityViewModel.NOWHERE else 0)
	_dirty = true


# ---- what the player does

func _gui_input(event: InputEvent) -> void:
	if model == null:
		return
	if event is InputEventMouseMotion:
		_point(event as InputEventMouseMotion)
	elif event is InputEventMouseButton:
		var b := event as InputEventMouseButton
		if b.button_index == MOUSE_BUTTON_LEFT:
			if b.pressed:
				_press(b.position)
			else:
				_release(b.position)
			accept_event()
		elif b.button_index == MOUSE_BUTTON_RIGHT and b.pressed:
			if hand.held != NOBODY:
				_let_go()
			else:
				undo()
			accept_event()


func _point(e: InputEventMouseMotion) -> void:
	hand.pointer = e.position
	if _down != NOBODY and not e.button_mask & MOUSE_BUTTON_MASK_LEFT:  # let go outside the window
		_let_go()
	if _down != NOBODY and hand.held == NOBODY and e.position.distance_to(_down_at) > look.drag_from:
		hand.held = _down
		_light()
	var hot := CityViewModel.NOWHERE
	if hand.held != NOBODY:
		hand.speed = lerpf(hand.speed, e.velocity.x, 0.35)
		hot = marks.free_at(e.position, look.drop_reach)
		hand.photos[hand.held].slash = hot == CityViewModel.NOWHERE and marks.other_at(e.position, look.point_reach * 1.5) != CityViewModel.NOWHERE
	else:
		var posted := hand.photo_at(e.position)
		hand.hot_posted = posted if posted >= 0 and posted != choice.person else -1
		hand.hot = hand.slot_at(e.position)
		_tip = ""
		if hand.hot_posted >= 0 and pulling == NOBODY:
			var r := hand.photos[hand.hot_posted].area()
			_tip = String(LOCKED) if int(hand.photos[hand.hot_posted].person.get("pull_out", 0)) > 0 else CALL_BACK  # it costs nothing: they may leave
			_tip_at = Vector2(minf(r.get_center().x + 14.0, size.x - 230.0), r.position.y - 16.0)  # beside the dashes: under the photo are signs
		if posted < 0 and hand.hot < 0:
			hot = marks.free_at(e.position, look.point_reach)
		marks.hot_far = marks.far_at(e.position, look.point_reach) if posted < 0 and hand.hot < 0 and hot == CityViewModel.NOWHERE else CityViewModel.NOWHERE
	if hot != marks.hot:
		marks.hot = hot
		_light()
	_dirty = true


func _press(at: Vector2) -> void:
	hand.pointer = at
	var tab := hand.tab_at(at)
	if tab >= 0:
		show_market(tab == 1)
		return
	var slot := hand.slot_at(at)
	if slot >= 0:
		if choice.market:
			_buy(slot)
		else:
			_down = model.in_hand()[slot]
			_down_at = at
		return
	var who := hand.photo_at(at)
	if who >= 0:
		if who == choice.person:
			_down = who
			_down_at = at
		else:
			_open_pull(who)
		return
	var site := marks.free_at(at, look.point_reach)
	if site != CityViewModel.NOWHERE:
		if site != choice.site:
			pick_site(site)
		return
	if marks.far_at(at, look.point_reach) != CityViewModel.NOWHERE:  # nobody gets there: what it says is why
		marks.hot_far = marks.far_at(at, look.point_reach)
		_dirty = true
		return
	if moves.running():  # nothing there: it only ends what moves
		end_motion()
	else:
		undo()


func _release(at: Vector2) -> void:
	var i := _down
	_down = NOBODY
	if i == NOBODY:
		return
	if hand.held == NOBODY:  # a click
		if i == choice.person:
			person_opened.emit(i)
		elif not send_person(i):
			_refuse(i)
		return
	var site := marks.free_at(at, look.drop_reach)
	hand.photos[i].slash = false
	hand.held = NOBODY
	if site == CityViewModel.NOWHERE or not i in model.at_hand() or model.too_far(i, site) != "":
		if choice.person == i:
			choice.person = NOBODY
		_refuse(i)
		_after_person()
		return
	var was := choice.site
	choice.person = NOBODY
	choice.send(model, i)
	if site != was:
		choice.pick(model, site)
		_follow(look.lean_seconds if was == CityViewModel.NOWHERE else look.shift_seconds)
	else:
		_after_person()


## A photo held by the pointer goes back to where it was.
func _let_go() -> void:
	_down = NOBODY
	if hand.held != NOBODY:
		hand.photos[hand.held].slash = false
		hand.held = NOBODY
		_light()


func _buy(slot: int) -> void:
	if slot >= model.goods.size():
		return
	if hand.goods[slot].shut:
		_refuse(100 + slot)
	else:
		bought.emit(String(model.goods[slot]["do"]))


func _refuse(what: int) -> void:
	hand.refused = what
	moves.instant = _instant()
	moves.put("shake", 1.0)
	moves.go("shake", 0.0, look.shake_seconds)


func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo or model == null or not is_visible_in_tree():
		return
	var used := true
	match k.keycode:
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6:
			var slot := k.keycode - KEY_1
			if choice.market:
				_buy(slot)
			elif slot < model.in_hand().size():
				var i: int = model.in_hand()[slot]
				if i != choice.person and not send_person(i):
					_refuse(i)
		KEY_ENTER, KEY_KP_ENTER:
			go()
		KEY_BACKSPACE:
			undo()
		KEY_TAB:
			if hand.only_people:
				market_pressed.emit()
			else:
				show_market(not choice.market)
		KEY_LEFT, KEY_RIGHT:
			pick_site(choice.next_site(model, -1 if k.keycode == KEY_LEFT else 1))
		_:
			used = moves.running() and not k.keycode in [KEY_ESCAPE, KEY_H, KEY_C]
			if used:
				end_motion()
	if used:
		get_viewport().set_input_as_handled()

