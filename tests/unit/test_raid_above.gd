extends GutTest
## Raid board, package 6 From above, and sites (CRUSH, ROADBLOCK FOR GOOD, FREIGHT, MARKET, MARKET DAY, HARBOR, RADIO).
## Its cue lists and numbers are in content/config/raid_shots/above.tres.

const SHOTS := preload("res://content/config/raid_shots/above.tres")
const DIR := "res://tools/raid_board_lab/fixtures/"

var _city: RaidBoardCity


func before_all() -> void:
	_city = RaidBoardCity.read(DIR + "city.json")


func test_its_lists_are_whole_and_on_the_board() -> void:
	assert_true(RaidBoardView.LOOK.shot_files.has(SHOTS), "the look knows the file")
	assert_eq(RaidBoardCues.faults(SHOTS.lists), [] as Array[String])
	for key: StringName in SHOTS.lists:
		assert_eq(RaidBoardView.LOOK.list(key), SHOTS.lists[key], "%s stands in no other file" % key)


func _model(raid: String) -> RaidBoardModel:
	return RaidBoardModel.read(DIR + "raid_%s.json" % raid, _city)


func test_a_container_comes_down_where_its_victims_stand() -> void:
	var crush := _model("crush")
	assert_eq(RaidBoardDrops.end_of(crush, 11), 8, "three stand there, one at the other end")
	var at := RaidBoardDrops.spot(crush, 11, 14.0)
	assert_almost_eq(at.distance_to(crush.corners[8]), 14.0, 2.0)
	assert_eq(RaidBoardDrops.victims(crush, 11).size(), 4)
	assert_eq(RaidBoardDrops.under(crush, 11), [7, 8, 9] as Array[int])


func test_when_all_it_hits_are_streets_away_it_lies_at_the_end_towards_them() -> void:
	assert_eq(RaidBoardDrops.end_of(_model("drop"), 48), 34)


func test_a_container_that_hits_nobody_lies_in_the_middle() -> void:
	var wall := _model("wall")
	assert_eq(RaidBoardDrops.end_of(wall, 56), -1, "it came with the one of street 55")
	assert_eq(RaidBoardDrops.spot(wall, 56, 14.0), wall.middle(56)[0])


func _open(raid: String, at: int) -> RaidBoardView:
	var view := RaidBoardView.new()
	add_child_autofree(view)
	view.size = Vector2(1280, 720)
	view.open(_model(raid), at)
	return view


func test_nobody_who_is_held_slides_under_the_container() -> void:
	var view := _open("crush", 7)
	view.event.off = true
	view.show_frame(8)
	assert_eq(view.marks._doomed.size(), 4)
	for q in view.marks._doomed:
		assert_eq(q["from"], q["to"])
		assert_eq(q["far"], int(q["unit"]["id"]) == 0, "the scout at the other end breaks after them")


func test_who_stands_streets_away_breaks_once_the_map_is_seen() -> void:
	var view := _open("drop", 3)
	view.show_frame(4)
	assert_eq(view._what["list"], &"CRUSH_FAR")
	assert_eq(view._what["place"], RaidBoardDrops.spot(view.model, 48, view.look.number(&"DROP_IN")))
	view.finish()
	assert_false(view.cues.running())
	assert_same(view.marks.frame(), view.model.frames[4])
