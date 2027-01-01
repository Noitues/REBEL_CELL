extends GutTest
## Netrun street B4: the shared route-state tokens (NetrunStreetInk) are Palette tokens, each state has its
## own colour and its non-colour pair (dash, hatch), so the overlay and build's ROUTE KEY read the same.


func test_states_map_to_palette_tokens() -> void:
	assert_eq(NetrunStreetInk.color_of(NetrunStreetInk.STATE_WALKED), Palette.CELL_ACID, "walked is lime")
	assert_eq(NetrunStreetInk.color_of(NetrunStreetInk.STATE_NEXT), Palette.RING_AVAILABLE, "next is the run orange")
	assert_eq(NetrunStreetInk.color_of(NetrunStreetInk.STATE_HOVERED), Palette.CELL_PINK, "hovered is pink")
	assert_eq(NetrunStreetInk.color_of(NetrunStreetInk.STATE_AHEAD), Palette.RING_UNAVAILABLE, "ahead is white")
	assert_eq(NetrunStreetInk.color_of(NetrunStreetInk.STATE_CUT), Palette.RING_CUT, "cut off is the dim grey")


func test_states_are_distinct_and_paired() -> void:
	var seen: Dictionary = {}
	for st: StringName in NetrunStreetInk.KEY_ORDER:
		var c := NetrunStreetInk.color_of(st)
		assert_false(seen.has(c), "state %s has its own colour" % st)
		seen[c] = true
	assert_eq(NetrunStreetInk.KEY_ORDER.size(), 5, "the key shows five states")
	assert_true(NetrunStreetInk.is_dashed(NetrunStreetInk.STATE_AHEAD), "ahead is dashed")
	assert_false(NetrunStreetInk.is_dashed(NetrunStreetInk.STATE_NEXT), "next is solid")
	assert_true(NetrunStreetInk.is_hatched(NetrunStreetInk.STATE_CUT), "cut off is hatched")
	assert_false(NetrunStreetInk.is_hatched(NetrunStreetInk.STATE_AHEAD), "ahead is not hatched")
