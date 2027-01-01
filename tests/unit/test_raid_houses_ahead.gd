extends GutTest
## The houses of a raid made while the city is still in the picture (RaidHousesAhead) are those the board makes itself, and one raid's are never another's.

const DIR := "res://tools/raid_board_lab/fixtures/"


func _model(raid: String) -> RaidBoardModel:
	return RaidBoardModel.read(DIR + "raid_%s.json" % raid, RaidBoardCity.read(DIR + "city.json"))


func _board(model: RaidBoardModel, ahead: RaidHousesAhead) -> RaidBoardEndings:
	var view := RaidBoardView.new()
	add_child_autofree(view)
	view.size = Vector2(1280, 720)
	for p in view.parts():
		if p is RaidBoardEndings:
			(p as RaidBoardEndings).ahead = ahead
			view.open(model)
			return p
	return null


func test_made_ahead_they_are_the_same_houses() -> void:
	var model := _model("last")
	var ahead := RaidHousesAhead.new(model, RaidBoardView.LOOK)
	var steps := 1
	while not ahead.step():
		steps += 1
	assert_gt(steps, (model.data["targets"] as Array).size(), "one piece after the other")
	var early := _board(model, ahead)
	var late := _board(_model("last"), null)
	assert_gt(early.houses.size(), 0)
	assert_eq(early.houses.keys(), late.houses.keys())
	for i: int in late.houses:
		assert_eq(early._lots[i].ring, late._lots[i].ring, "the same lot")
		var a: RaidBoardHouse = early.houses[i]
		var b: RaidBoardHouse = late.houses[i]
		assert_eq(a.transform, b.transform, "in the same place")
		assert_eq(a.size, b.size)
		assert_eq(a.find_children("*", "", true, false).size(), b.find_children("*", "", true, false).size(), "of as many pieces")
	assert_null(early.ahead, "they are the board's now")


func test_another_raid_makes_its_own() -> void:
	var ahead := RaidHousesAhead.new(_model("burned"), RaidBoardView.LOOK)
	while not ahead.step():
		pass
	var spare: Array = ahead._houses.values()
	assert_false(spare.is_empty())
	var ends := _board(_model("last"), ahead)
	for house: Variant in spare:
		assert_false(ends.houses.values().has(house))
	spare = spare.map(func(h: RaidBoardHouse) -> int: return h.get_instance_id())
	ahead = null
	for id: int in spare:
		assert_false(is_instance_id_valid(id), "what nobody came for is gone")
