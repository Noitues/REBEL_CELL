extends "res://tools/raid_b/raid_live_by_hand.gd"
## From the city map into a live raid and back to the map, all with the mouse (`RaidFromCity`): the order, TO THE POSTS, the raid, the report, the plays that
## may stay, the city after it. The campaign is the small one of the city's lab, the raid is made from it by the rules (`RaidBNext`).
##   godot --path . res://tools/raid_b/city_raid_by_hand.tscn [-- --quick]
##   --quick: the raid itself is played by itself, for a look at both ways.

const GROUND := preload("res://content/config/raid_b_ground.tres")
const RUNNERS := 7

var campaign := CityLabCampaign.new()
var round_ := CityRound.new(func(_site: int) -> int: return RUNNERS)
var trip: RaidFromCity
var stand := RaidBStand.new()
var _home := false


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var map := RaidBoardCity.read(CityLabCampaign.CITY)
	CityMeshes.of_session().open(CityLabCampaign.CITY, RaidBoardView.LOOK)
	await get_tree().process_frame
	add_child(round_)
	round_.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_pointer = Control.new()
	_pointer.mouse_filter = MOUSE_FILTER_IGNORE
	_pointer.z_index = 100
	_pointer.draw.connect(_draw_pointer)
	await get_tree().process_frame
	campaign.heat = 52
	campaign.hq = CityLabCampaign.HQ_MOST
	var ground := RaidBGround.new(RaidBCity.new(map, GROUND), GROUND)
	var w := ground.the_city()
	stand.held = PackedInt32Array(campaign.ours.filter(func(id: int) -> bool: return id != w.home))
	stand.open = PackedInt32Array(campaign.free)
	stand.raids = 1
	for p in campaign.crew:
		p["site"] = CityViewModel.NOWHERE
		stand.crew.append(RaidBPerson.new(p["sign"], p["cls"]))
	var next := RaidBNext.new(ground)
	stand.wanted = next.aim(w, stand)
	var order := next.order(w, stand, 1, false)
	round_.view.open(CityLabCampaign.CITY, CityLabCampaign.MAP, campaign.from, campaign.to, campaign.model())
	trip = RaidFromCity.new(round_, _city_after)
	add_child(trip)
	add_child(_pointer)
	_live = trip.live
	_live.refused.connect(_on_refused)
	_live.stopped.connect(func(l: Array[RaidBStop]) -> void: _say("STOP: " + l[0].text))
	round_.free.connect(func() -> void: _home = true)
	round_.hq_fell.connect(func(_r: RaidOverRecord) -> void: _say("OUR HQ HAS FALLEN"))
	trip.over.connect(func(a: RaidBAftermath) -> void: _say("OVER: hq %d, lost %s, gone %s, best plays %s, stay %d" % [a.stand.hq, a.lost, a.people, a.best.map(func(o: RaidBOffer) -> String: return "%s %d" % [o.title, o.score]), a.stand.lasting.size()]))
	var arrived := [false, false]
	trip.ready_to_go.connect(func() -> void: arrived[0] = true)
	trip.at_the_posts.connect(func() -> void: arrived[1] = true)
	await _wait(1.5)
	_say("announced")
	trip.announce(ground, order, RULES, stand, func(s: RaidBStand) -> Array: return [mini(s.raids, GROUND.last_kind - 1), false], campaign.model(), map,
		RaidBoardBook.read(DIR + "book.json"), 44, false)
	await _until(func() -> bool: return arrived[0])
	_say("ready to go")
	await _hit("TO THE POSTS", _middle.bind(func() -> Control: return trip.coming.hand.verb), func() -> bool: return trip.board != null)
	_view = trip.board
	await _until(func() -> bool: return arrived[1])
	_say("at the posts")
	if OS.get_cmdline_user_args().has("--quick"):
		await _by_itself()
	else:
		await _play()
	await _home_again()
	await _wait(3.0)
	print("BY HAND DONE %.1f" % _t)
	get_tree().quit()


## NEXT, the first of the plays that may stay, NEXT, until the city is the player's.
func _home_again() -> void:
	var from := _t
	var pressed := _t
	while not _home and _t - from < 90.0:
		var at := _live.model.frames.size()
		if trip == null or not is_instance_valid(trip) or not is_instance_valid(_view):
			break
		var phase: String = _live.model.frames[-1]["phase"]
		var done := func() -> bool: return _home or not is_instance_valid(_view) or _live.model.frames.size() != at or _view._leaving >= 0.0
		if phase == "keep" and _spoils_lie():
			_say("the offers lie there %.1f after the press" % (_t - pressed))
			await _wait(0.8)
			_say("%d plays may stay" % (_live.model.frames[-1]["keep"] as Array).size())
			await _hit("the first play", func() -> Vector2: return _spoils().seat(0), done)
		elif phase == "done" and _view.go.is_visible_in_tree():
			_say("NEXT is there")
			await _wait(1.0)
			pressed = _t
			await _hit("NEXT", _middle.bind(func() -> Control: return _view.go), done)
		await get_tree().process_frame
	_say("the city is the player's" if _home else "NOT HOME AGAIN")


func _by_itself() -> void:
	while _live.raid.state.phase != RaidBState.Phase.DONE:
		await get_tree().process_frame
		if _live.is_busy() or _live.is_running():
			_view.finish()
			continue
		var move := _wish([])
		if move.is_empty():
			break
		_live.play(move)
	_say("the raid is over, %d left" % _live.raid.state.evidence)


func _until(what: Callable) -> void:
	while not what.call():
		await get_tree().process_frame


## The city after the raid, by what the rules made of the campaign.
func _city_after(_record: RaidOverRecord) -> CityViewModel:
	var then := _live.after.aftermath.stand
	campaign.hq = roundi(then.hq * CityLabCampaign.HQ_MOST / 100.0)
	for id in _live.after.aftermath.lost:
		campaign.gone.append(id)
	campaign.ours.assign([0] + Array(then.held))
	campaign.free.assign(Array(then.open) + campaign.gone.filter(func(id: int) -> bool: return not then.open.has(id)))
	for p in campaign.crew:
		p["lost"] = _live.after.aftermath.people.has(p["sign"])
	return campaign.model()


## The plays that may stay, as they lie on the board.
func _spoils() -> RaidBoardSpoils:
	return (_view._parts.filter(func(p: RaidBoardPart) -> bool: return p is RaidBoardEndings)[0] as RaidBoardEndings).spoils


## Whether the plays that may stay lie there to be taken.
func _spoils_lie() -> bool:
	return _view.go.is_visible_in_tree() and _view.go.text == "KEEP NOTHING"
