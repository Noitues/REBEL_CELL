extends GutTest
## Raid board, package 7 Bike, scout, blast (WIPEOUT, SPILL, BUSY HANDS, BACKFIRE).
## Its cue lists and numbers are in content/config/raid_shots/blast.tres.

const SHOTS := preload("res://content/config/raid_shots/blast.tres")


func test_its_lists_are_whole_and_on_the_board() -> void:
	assert_true(RaidBoardView.LOOK.shot_files.has(SHOTS), "the look knows the file")
	assert_eq(RaidBoardCues.faults(SHOTS.lists), [] as Array[String])
	for key: StringName in SHOTS.lists:
		assert_eq(RaidBoardView.LOOK.list(key), SHOTS.lists[key], "%s stands in no other file" % key)


func test_a_bike_goes_over_its_front_wheel_once_and_lies_on_its_side() -> void:
	var tumble := RaidBoardTumble.new(RaidBoardView.LOOK)
	var axle := RaidBoardTumble.AXLE
	assert_eq(tumble.place(0.0), Transform3D.IDENTITY)
	assert_almost_eq((tumble.place(tumble.grip) * axle).distance_to(axle), 0.0, 0.001, "the foam holds the front wheel where it is")
	var over := tumble.place(tumble.grip + 0.25)
	assert_lt(over.basis.y.y, -0.7, "1.2 s after the press it is upside down")
	assert_gt((over * RaidBoardTumble.MIDDLE).y, 0.8, "and clear of the foam")
	var was := tumble.place(0.0)
	var most := 0.0
	for i in range(1, 120):
		var now := tumble.place(i * 0.01)
		most = maxf(most, (now * RaidBoardTumble.MIDDLE).distance_to(was * RaidBoardTumble.MIDDLE))
		was = now
	assert_lt(most, 0.12, "it never jumps")
	var down := tumble.place(tumble.lands())
	assert_lt(absf(down.basis.y.y), 0.3, "it comes down on its side")
	var end := tumble.place(tumble.lands() + tumble.slides)
	assert_almost_eq((end * RaidBoardTumble.MIDDLE).z - (down * RaidBoardTumble.MIDDLE).z, tumble.slide, 0.001, "and slides on")
	assert_true(end.is_equal_approx(tumble.place(9.0)), "to where it stays")


func test_the_rings_draw_only_while_it_flies() -> void:
	var tumble := RaidBoardTumble.new(RaidBoardView.LOOK)
	assert_eq(tumble.trail(0, tumble.grip * 0.5, 0.3, 9).size(), 0, "nothing before it goes over")
	assert_eq(tumble.trail(1, tumble.grip + 0.4, 0.3, 9).size(), 9)
	assert_eq(tumble.trail(1, tumble.lands() + 0.31, 0.3, 9).size(), 0, "gone so long after it is down")
	var trails := RaidBoardTrails.new()
	add_child_autofree(trails)
	trails.draw("a", tumble.trail(1, tumble.grip + 0.4, 0.3, 9), 1.0, Palette.STICKER_DIE_CUT, Vector3.DOWN)
	assert_true(trails.has("a"))
	trails.draw("a", PackedVector3Array(), 1.0, Palette.STICKER_DIE_CUT, Vector3.DOWN)
	assert_false(trails.has("a"))
