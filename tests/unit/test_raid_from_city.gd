extends GutTest
## A raid of the campaign from the city map to the board, played by its rules, and back to the map (RaidFromCity), with the rules' own answer
## to what it did.

const GROUND := preload("res://content/config/raid_b_ground.tres")
const RULES := preload("res://content/config/raid_b.tres")
const BOOK := "res://tools/raid_board_lab/fixtures/book.json"
## Seconds of game time a part of the way may take: the rules are asked beside the picture.
const PATIENCE := 120.0

var _trip: RaidFromCity
var _round: CityRound
var _stand := RaidBStand.new()
var _campaign := CityLabCampaign.new()
var _free := false
var _overs := 0


func test_from_the_map_to_the_posts_through_the_raid_and_home() -> void:
	await _announce()
	assert_signal_emitted(_trip, "ready_to_go", "the order lies over the city")
	assert_null(_trip.board, "no board before the player goes")
	var known: Array = _trip.live.model.frames[0]["groups_known"]
	var paper := _trip._paper(_trip.live.model)
	var column := paper.body.get_child(-1) as RaidBoardColumn
	assert_true(column.is_barred(2), "nobody knows of the third group yet")
	for u: Dictionary in _trip.live.model.frames[0]["units"]:
		assert_eq(column.is_barred(int(u["group"])), not known.has(u["group"]), "the order is black where the board's is")
	paper.free()
	_trip.coming.to_the_posts.emit()
	assert_signal_emitted(_trip, "at_the_posts")
	assert_true(_trip.board.cues.running(), "the board is laid out")
	assert_eq(_trip.board.cues._left.back(), _trip.board.look.list(RaidBoardOpening.FROM_CITY_LATER).back(), "quickly: it is not the first raid")
	assert_false(_round.view.visible, "the map has become the raid's table")
	var live := _trip.live
	await BoundedWait.until(get_tree(), func() -> bool:
		if live.raid.state.phase == RaidBState.Phase.DONE and not live.is_busy():
			return true
		if not live.is_busy() and not live.is_running():
			live.play(RaidLivePlayer.next(live))
		_trip.board.finish()
		return false, PATIENCE)
	assert_eq(live.raid.state.phase, RaidBState.Phase.DONE)
	var after := live.after.aftermath
	assert_eq(int(live.model.frames[-1]["result"]["hq"]["after"]), after.stand.hq, "the report says what the campaign becomes")
	assert_eq(_stand.raids, 1, "the campaign it was given is as it was")
	assert_signal_not_emitted(_trip, "over", "the player looks at the report")
	var goes := [0, 0]  # pictures while the board goes, and those in which the city was let go already: it would take the one camera to its own stand
	await BoundedWait.until(get_tree(), func() -> bool:
		if is_instance_valid(_trip) and is_instance_valid(_trip.board) and _trip.board.leaving():
			goes[0] += 1
			goes[1] += 0 if _round.view.process_mode == Node.PROCESS_MODE_DISABLED else 1
		if not _free and _trip.live.model.frames[-1]["phase"] in ["done", "keep"] and not _trip.live._asks_on:
			_trip.live.play({"do": "step"})
		return _free, PATIENCE)
	assert_true(_free, "the city is the player's again")
	assert_gt(goes[0], 0, "the board takes its time to go")
	assert_eq(goes[1], 0, "and the city is held until it has gone")
	assert_eq(_round.view.process_mode, Node.PROCESS_MODE_INHERIT)
	assert_eq(_overs, 1, "the campaign was told once")
	assert_true(_round.view.visible)
	assert_eq(_round.view.model.ours.has(after.site), false, "the site they came for is lost")


## The lab's campaign with a raid the rules make from it, announced over its city.
func _announce() -> void:
	var map := RaidBoardCity.read(CityLabCampaign.CITY)
	CityMeshes.of_session().open(CityLabCampaign.CITY, RaidBoardView.LOOK)
	_round = add_child_autofree(CityRound.new(func(_site: int) -> int: return 7))
	_round.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	var ground := RaidBGround.new(RaidBCity.new(map, GROUND), GROUND)
	var w := ground.the_city()
	_stand.held = PackedInt32Array(_campaign.ours.filter(func(id: int) -> bool: return id != w.home))
	_stand.open = PackedInt32Array(_campaign.free)
	_stand.raids = 1
	for p in _campaign.crew:
		p["site"] = CityViewModel.NOWHERE
		_stand.crew.append(RaidBPerson.new(p["sign"], p["cls"]))
	var next := RaidBNext.new(ground)
	_stand.wanted = next.aim(w, _stand)
	_round.view.open(CityLabCampaign.CITY, CityLabCampaign.MAP, _campaign.from, _campaign.to, _campaign.model())
	_round.free.connect(func() -> void: _free = true)
	_trip = RaidFromCity.new(_round, _city_after)
	add_child_autofree(_trip)
	watch_signals(_trip)
	_trip.over.connect(func(_a: RaidBAftermath) -> void: _overs += 1)
	_trip.announce(ground, next.order(w, _stand, 1, false), RULES, _stand, func(_s: RaidBStand) -> Array: return [2, false], _campaign.model(), map,
		RaidBoardBook.read(BOOK), 44, false)
	await get_tree().process_frame


func _city_after(_record: RaidOverRecord) -> CityViewModel:
	var then := _trip.live.after.aftermath.stand
	_campaign.ours.assign([0] + Array(then.held))
	_campaign.free.assign(Array(then.open))
	return _campaign.model()
