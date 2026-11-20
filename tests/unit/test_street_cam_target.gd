extends GutTest
## STREET-CAM (art-pass A-025): the rule `StreetRouteRules.target_word_place` (the one the overlay lays the red TARGET word with) keeps
## the word's padded box inside the frame. RET1 (designer 2026-11-20): the seed sweep over the legacy OVERVIEW pose is retired with it.


func test_the_word_flips_to_the_circles_inside_at_the_right_edge() -> void:
	var frame := Rect2(0, 0, 1000, 600)
	var size := Vector2(80, 24)
	var a := StreetRouteRules.target_word_place(Vector2(400, 300), 45.0, size, 8.0, frame)
	assert_false(a["flipped"], "room on the right: the word sits right of the circle")
	var b := StreetRouteRules.target_word_place(Vector2(960, 300), 45.0, size, 8.0, frame)
	assert_true(b["flipped"], "at the right edge the word flips to the circle's left")
	assert_true(frame.encloses(b["rect"]))
	var c := StreetRouteRules.target_word_place(Vector2(40, 20), 45.0, size, 8.0, frame)
	assert_true(frame.encloses(c["rect"]), "the last clamp keeps it in the frame")
