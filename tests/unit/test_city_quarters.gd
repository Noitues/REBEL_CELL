extends GutTest
## The far city's light keeps together in quarters: always the same ones, with dark ground between two, and quiet round a place.

func test_the_quarters_are_always_the_same() -> void:
	assert_eq(CityQuarters.build()._bytes, CityQuarters.build()._bytes)


func test_there_is_dark_between_two_and_light_in_the_middle() -> void:
	var bytes := CityQuarters.build()._bytes
	var edge := 0
	var heart := 0
	for i in range(0, bytes.size(), 4):
		edge += int(bytes[i] < 30)
		heart += int(bytes[i] > 90)
	var all := bytes.size() / 4.0
	assert_between(edge / all, 0.1, 0.5)
	assert_gt(heart / all, 0.2)


func test_it_is_quiet_round_a_place_and_nowhere_else() -> void:
	var image := CityQuarters.build().texture(PackedVector2Array([Vector2.ZERO]), 230.0).get_image()
	var mid := CityQuarters.TEXELS / 2
	assert_lt(image.get_pixel(mid, mid).a, 0.1)
	assert_eq(image.get_pixel(mid + 8, mid).a, 1.0)
