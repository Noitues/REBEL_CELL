extends GutTest
## FwWheelParts: while the wheel turns every icon, number and tag goes where its wedge goes, upright; what lies along the rim turns.

var _model: Dictionary = {}
var _parts: FwWheelParts = null


func before_all() -> void:
	_model = FwWheelModel.from_kit_state(FwKit.still_state("idle"))
	_parts = FwWheelParts.new(_model)


func _turn(deg: float) -> Transform2D:
	var c := Vector2(960, 468)
	return Transform2D(0.0, c) * Transform2D(deg_to_rad(deg), Vector2.ZERO) * Transform2D(0.0, -c)


func test_a_thing_goes_with_its_wedge_and_stays_upright() -> void:
	var turns := 0
	for p in _parts.places():
		var way := _parts.way(p["role"], p["at"], _turn(40.0))
		assert_almost_eq(way * (p["at"] as Vector2), _turn(40.0) * (p["at"] as Vector2), Vector2.ONE * 0.01)
		assert_almost_eq(way.get_rotation(), deg_to_rad(40.0) if p["turns"] else 0.0, 0.001)
		turns += int(p["turns"])
	assert_between(turns, 1, _parts.places().size() - 1, "both kinds are on this wheel")


func test_every_text_on_a_wedge_has_a_thing_to_go_with() -> void:
	var layers := FwWheelSvg.layers(_model)
	for role: String in ["wedge_ink", "wedge_st"]:
		for it in FwSvgText.parse(layers[role]):
			var at := FwWheelParts.middle_of(it)
			assert_true(_parts.places().any(func(p: Dictionary) -> bool:
				return p["role"] == role.trim_prefix("wedge_") and at.distance_to(p["at"]) < float(p["r"])), "%s %s" % [role, it["text"]])


func test_no_two_parts_hold_the_same_piece_of_the_picture() -> void:
	var all := _parts.places()
	for i in all.size():
		assert_gte((all[i]["part"] as PackedVector2Array).size(), 3)
		for j in range(i + 1, all.size()):
			if all[i]["role"] != all[j]["role"]:
				continue
			for both in Geometry2D.intersect_polygons(all[i]["part"], all[j]["part"]):
				var area := 0.0
				for k in range(1, both.size() - 1):
					area += (both[k] - both[0]).cross(both[k + 1] - both[0]) * 0.5
				assert_lt(absf(area), 1.0, "%s and %s" % [all[i]["at"], all[j]["at"]])
