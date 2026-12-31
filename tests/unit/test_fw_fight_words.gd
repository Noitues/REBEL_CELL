extends GutTest
## The one-line words on hover in the fight (`FwFightWords`): each number, needle and arrow says what the rules mean by it.

const G := {"cx": 960.0, "cy": 468.0, "R0": 146.0, "R1": 372.0}


func _wedge(slot: int, side: String, extra: Dictionary = {}) -> Dictionary:
	var w := {"slot": slot, "side": side, "type": "ATTACK", "hp": 8, "value": 3, "acts": 1, "statuses": {"JAM": 0}}
	w.merge(extra, true)
	return w


func _model(w: Dictionary) -> Dictionary:
	return {"geometry": G, "ours_owned": 7, "corp_owned": 5, "needles": [{"slot": 0, "wedge": 0, "angle_deg": -90.0}], "wedges": [w]}


func _at(r: float, deg: float) -> Vector2:
	return Vector2(G["cx"], G["cy"]) + Vector2.from_angle(deg_to_rad(deg)) * r


func test_the_two_numbers_of_a_wedge() -> void:
	var ours := _model(_wedge(0, "ours", {"acts": 2}))
	assert_eq(FwFightWords.on_wheel(ours, _at(180.0, -90.0)), "Health 8: at 0 the corp takes this wedge.")
	assert_eq(FwFightWords.on_wheel(ours, _at(320.0, -90.0)), "Your ATTACK wedge: strength 3, acts twice this turn.")
	var theirs := _model(_wedge(3, "corp"))
	assert_eq(FwFightWords.on_wheel(theirs, _at(180.0, 0.0)), "Health 8: at 0 this wedge is yours.")
	assert_eq(FwFightWords.on_wheel(_model(_wedge(3, "corp", {"acts": 0, "statuses": {"JAM": 1}})), _at(320.0, 0.0)),
		"The corp's ATTACK wedge is jammed: it loses its next action.")


func test_the_hub_the_needle_and_nothing() -> void:
	var m := _model(_wedge(0, "ours"))
	assert_eq(FwFightWords.on_wheel(m, _at(0.0, 0.0)), "7 wedges are yours, 5 are the corp's. Take them all to win.")
	assert_eq(FwFightWords.on_wheel(m, _at(420.0, -90.0)), "x2: the wedge under this needle acts twice.")
	assert_eq(FwFightWords.on_wheel(m, _at(420.0, 0.0)), "", "beside the needles there is only the room")
	assert_eq(FwFightWords.on_wheel({}, Vector2.ZERO), "")


func test_every_row_of_the_legend_and_the_header_has_its_line() -> void:
	var legend := FwFightLegend.new()
	add_child_autofree(legend)
	legend.setup(1920.0)
	assert_eq(legend.rows().size(), FwFightWords.LEGEND.size())
	for row in legend.rows():
		assert_eq(FwFightWords.on_legend(legend.rows(), Vector2(1100.0, float(row["y"]))), FwFightWords.LEGEND[int(row["i"])])
	assert_eq(FwFightWords.on_legend(legend.rows(), Vector2(640.0, 360.0)), "")
	var header := FwFightHeader.new()
	add_child_autofree(header)
	header.setup(1920.0)
	header.show_state("SEPSIS CLUSTER", 4, 6, "VIRUS")
	var ring := header.ring_node()
	assert_eq(FwFightWords.on_header(header, ring.position + ring.size * 0.5), "The corp still holds 6 wedges.")
	var tape := header.tape_node()
	assert_string_contains(FwFightWords.on_header(header, tape.position + tape.size * 0.5), "VIRUS")
