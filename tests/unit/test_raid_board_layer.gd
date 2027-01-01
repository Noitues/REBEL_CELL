extends GutTest
## The raid's map is drawn on sheets (RaidBoardLayer): at rest only what moves by itself is drawn anew in every picture.

var _drawn: Dictionary = {}


func _draws(name_: String) -> void:
	_drawn[name_] = int(_drawn.get(name_, 0)) + 1


func _lay(layer: RaidBoardLayer, all: bool, key: Variant = 1) -> void:
	layer.begin(all)
	layer.sheet(_draws.bind("beats"), RaidBoardLayer.BEATS)
	layer.sheet(_draws.bind("settles"), RaidBoardLayer.SETTLES)
	layer.sheet(_draws.bind("still"), RaidBoardLayer.STILL, key)
	layer.end()


func _drawn_in_a_picture() -> Dictionary:
	_drawn = {}
	await get_tree().process_frame
	await get_tree().process_frame
	return _drawn


func _layer() -> RaidBoardLayer:
	var layer := RaidBoardLayer.new()
	add_child_autofree(layer)
	_lay(layer, true)
	await _drawn_in_a_picture()
	return layer


func test_all_are_drawn_when_the_frame_or_the_camera_is_another() -> void:
	var layer: RaidBoardLayer = await _layer()
	_lay(layer, true)
	assert_eq(await _drawn_in_a_picture(), {"beats": 1, "settles": 1, "still": 1})


func test_a_sheet_that_shows_something_else_is_drawn_at_once() -> void:
	var layer: RaidBoardLayer = await _layer()
	_lay(layer, false, 2)
	assert_eq((await _drawn_in_a_picture()).get("still", 0), 1)


func test_a_sheet_that_lies_where_another_lay_is_drawn() -> void:
	var layer: RaidBoardLayer = await _layer()
	layer.begin(false)
	layer.sheet(_draws.bind("beats"), RaidBoardLayer.STILL, "it was the third")
	layer.end()
	assert_eq(await _drawn_in_a_picture(), {"beats": 1})
	layer.begin(false)
	layer.sheet(_lies_there, RaidBoardLayer.STILL, "it was the third")
	layer.end()
	assert_eq(await _drawn_in_a_picture(), {"another": 1})


func _lies_there() -> void:
	_draws("another")


func test_while_something_happens_only_the_still_ones_rest() -> void:
	var layer: RaidBoardLayer = await _layer()
	assert_true(layer.beat(true), "they are laid again")
	_lay(layer, false)
	assert_eq(await _drawn_in_a_picture(), {"beats": 1, "settles": 1})


func test_at_rest_one_beats_and_the_others_take_turns() -> void:
	var layer: RaidBoardLayer = await _layer()
	var all := {}
	for i in 3:
		layer.beat(false)
		var now := await _drawn_in_a_picture()
		assert_eq(now.get("beats", 0), 1)
		assert_lt(now.size(), 3, "never all of them")
		all.merge(now)
	assert_eq(all.size(), 3, "but each once in a while: nothing stays wrong")


func test_points_along_a_way_are_the_same_one_by_one_and_all_at_once() -> void:
	var way := PackedVector2Array([Vector2.ZERO, Vector2(10, 0), Vector2(10, 0), Vector2(10, 7), Vector2(-3, 9)])
	var far := PackedFloat64Array([-2.0, 0.0, 4.0, 10.0, 10.5, 17.0, 20.0, 99.0])
	var on := RaidBoardMarks.alongs(way, far)
	for i in far.size():
		assert_almost_eq(on[i], RaidBoardMarks.along(way, far[i]), Vector2.ONE * 0.001)


## One without a size is left out of the picture once a jolt moves it up or to the left by a pixel: all signs were gone for that picture.
func test_each_sheet_is_as_large_as_its_layer() -> void:
	var layer: RaidBoardLayer = await _layer()
	layer.size = Vector2(640, 360)
	assert_eq(layer.get_child_count(), 3)
	for sheet: Control in layer.get_children():
		assert_eq(sheet.size, layer.size)
