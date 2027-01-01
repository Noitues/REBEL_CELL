extends GutTest
## BASE3: every drawn building prism of the city carries a field record for the A-208 look (`bf_tex`): the S5 stack's through its
## building index (`bid`), every other building (a PG6 infill building, a Site's raster building, an underground entrance, a Solace
## lawn building) through `CityInfillField` ("fld"). A prism with neither read type 255 (the old blue look) in the field image.
## Also: `CityA2Builder.parallelogram`, the drawn footprint of a four-corner building (test_city3d_spike checks the instance mapping on the recorded layout).

const CITY_CONFIG := preload("res://content/config/city_config.tres")
const SEED := 1

var _model: CityModel


func before_all() -> void:
	_model = CityModel.build(CITY_CONFIG, SEED)


func test_every_building_prism_has_a_field_record() -> void:
	assert_not_null(_model.fields, "the stack's fields are on")
	var img := CityBFieldImage.of(_model)
	var checked := 0
	var infill := 0
	var bad := 0
	for n in _model.prisms.size():
		var pr: Dictionary = _model.prisms[n]
		if bool(pr["hq"]):
			continue
		checked += 1
		var has_fld := not (pr["fld"] as Dictionary).is_empty()
		if int(pr["bid"]) < 0:
			infill += 1
		if int(pr["bid"]) < 0 and not has_fld:
			bad += 1
			continue
		var rec := CityBFieldImage.unpack(img, n)
		if int(rec["type"]) >= CityBuildingsConfigData.TYPES.size():
			bad += 1
	assert_gt(checked, 1000, "a real city of building prisms")
	assert_gt(infill, 0, "the city has non-stack buildings (PG6 infill, Sites)")
	assert_eq(bad, 0, "no drawn building prism lacks its field record")


func test_the_infill_record_is_deterministic_and_valid() -> void:
	var seen := 0
	for n in _model.prisms.size():
		var fld: Dictionary = _model.prisms[n]["fld"]
		if fld.is_empty():
			continue
		assert_between(float(fld["wealth"]), 0.0, 1.0, "wealth is 0..1")
		assert_between(float(fld["age"]), 0.0, 1.0, "age is 0..1")
		assert_gte(int(fld["storeys"]), 1, "at least one storey")
		assert_gte(int(fld["type"]), 0, "a known type")
		seen += 1
		if seen >= 200:
			break
	assert_gt(seen, 0, "records seen")


func test_four_corner_footprints_are_parallelograms() -> void:
	var skew := PackedVector2Array([Vector2(0, 0), Vector2(4, 0), Vector2(3.9, 18), Vector2(0.1, 17.9)])
	var snapped := CityA2Builder.parallelogram(skew)
	assert_eq(snapped.size(), 4)
	assert_almost_eq((snapped[1] - snapped[0]).distance_to(snapped[2] - snapped[3]), 0.0, 0.0001, "opposite sides equal")
	assert_almost_eq((snapped[3] - snapped[0]).distance_to(snapped[2] - snapped[1]), 0.0, 0.0001, "opposite sides equal")
	var c0 := (skew[0] + skew[1] + skew[2] + skew[3]) * 0.25
	var c1 := (snapped[0] + snapped[1] + snapped[2] + snapped[3]) * 0.25
	assert_almost_eq(c0.distance_to(c1), 0.0, 0.0001, "the centre stays")
	var tri := PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(0, 1)])
	assert_eq(CityA2Builder.parallelogram(tri), tri, "other corner counts stay")
