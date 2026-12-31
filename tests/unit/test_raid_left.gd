extends GutTest
## A raid's board is left after each of its nine ends, and the city has it back (F6): one flow over all of them. Tier full: it builds nine quarters.

const FIX := "res://tools/raid_board_lab/fixtures/"
const NONE := CityViewModel.NOWHERE

var _campaign: CityLabCampaign


func before_each() -> void:
	_campaign = CityLabCampaign.new()
	CityMeshes.of_session().open(CityLabCampaign.CITY, RaidBoardView.LOOK)


func after_each() -> void:
	Motion.force_live = false


func after_all() -> void:
	CityMeshes.of_session().close()  # its threads are done before the program ends
	await get_tree().process_frame


func _facts(heat: int, ours: Array[int], free: Array[int], at: int, lost: bool = false) -> CityViewModel:
	_campaign.heat = heat
	_campaign.ours = ours
	_campaign.free = free
	_campaign.crew = [{"sign": "DRIFT", "cls": "GUNNER", "site": at, "lost": lost}, {"sign": "HEX", "cls": "HACKER", "site": 0 if at != NONE else NONE}]
	return _campaign.model()


func _city(model: CityViewModel) -> CityView:
	var city := CityView.new(World.of_session())
	add_child_autofree(city)
	city.size = Vector2(1280, 720)
	city.open(CityLabCampaign.CITY, CityLabCampaign.MAP, _campaign.from, _campaign.to, model)
	return city


## All nine ends: from the last picture until the city has it back the camera makes no jump, and it never goes down to where it has been already.
func test_every_ending_is_left_without_a_jump_of_the_camera() -> void:
	var map := RaidBoardCity.read(FIX + "city.json")
	var book := RaidBoardBook.read(FIX + "book.json")
	for raid: String in ["found", "burned", "spoils", "stay", "two", "last", "held", "hq0", "hqfalls"]:
		var model := RaidBoardModel.read(FIX + "raid_%s.json" % raid, map, book)
		var target: Dictionary = (model.data["targets"] as Array).back()
		var site := int(target["id"])
		var before := _facts(52, [0, 7, 10], [], 7)
		var city := _city(before)
		var board := RaidBoardView.new()
		add_child(board)
		board.size = city.size
		board.open(model, 0)
		board.show_frame(model.frames.size() - 1, true)
		CityMeshes.of_session().prepare_near(raid, model)
		var got: Array[RaidOverRecord] = []
		board.left.connect(func(r: RaidOverRecord) -> void: got.append(r))
		var stood := CityPose.of(board.stage.camera)
		Motion.force_live = true
		board.leave_board()
		var steps := 0
		while got.is_empty() and steps < 100:
			board._process(0.05)
			steps += 1
			assert_true(CityPose.of(board.stage.camera).same_as(stood), "%s: the camera stays while the board goes" % raid)
		assert_eq(got.size(), 1, raid)
		if got.is_empty() or CityRound.fallen(got[0]):  # the campaign's end takes over from this picture (HqLost)
			assert_true(raid in ["hq0", "hqfalls"], raid)
		else:
			var over := RaidOver.new()
			add_child(over)
			over.size = city.size
			over.play(city, board, raid, before, before, {site: RaidOver.Mark.CROSS} as Dictionary[int, RaidOver.Mark], got[0].marks)
			assert_true(CityPose.of(board.stage.camera).same_as(stood), "%s: it goes on from the same picture" % raid)
			var was := board.stage.camera.ortho
			var frames := roundi((RaidOver.LOOK.down + over._late) * 60.0)
			for i in frames + 1:
				over.show_at(i / 60.0)
				var now := board.stage.camera.ortho
				assert_between(now / was, 0.8, 1.25, "%s: no jump in one frame" % raid)
				if over._late > 0.0:
					assert_gt(now, was * 0.999, "%s: from the house only up" % raid)
				was = now
			over.complete_motion()
			assert_null((city.stage as World).raid, raid)
			over.free()
		Motion.force_live = false
		board.free()
		city.free()


## Found by the mouse that plays: a raid that took the last of the crew ended the campaign, and the way back to the city failed for want of people.
func test_the_way_back_stands_when_nobody_is_left() -> void:
	var before := _facts(52, [0, 7, 10], [], 7)
	assert_gt(before.crew.size(), 0)
	var after := _facts(52, [0, 7, 10], [], 7)
	after.crew.clear()
	var city := _city(before)
	var model := RaidBoardModel.read(FIX + "raid_found.json", RaidBoardCity.read(FIX + "city.json"), RaidBoardBook.read(FIX + "book.json"))
	var board := RaidBoardView.new()
	add_child(board)
	board.size = city.size
	board.open(model, 0)
	CityMeshes.of_session().prepare_near("found", model)
	var over := RaidOver.new()
	add_child(over)
	over.size = city.size
	Motion.force_live = true
	over.play(city, board, "found", before, after, {int((model.data["targets"] as Array).back()["id"]): RaidOver.Mark.CROSS} as Dictionary[int, RaidOver.Mark])
	over.show_at(over.seconds() * 0.99)
	assert_eq(city.hand.photos.size(), 2, "both photos hang there")
	assert_true(city.hand.photos.all(func(p: Control) -> bool: return bool(p.get("person").get("lost", false))), "everybody is shown as taken")
	over.complete_motion()
	over.free()
	board.free()
	city.free()
