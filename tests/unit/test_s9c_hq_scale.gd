extends GutTest
## S9c (designer 2026-11-21): the Solace HQ is 4x linear (S9d); one config factor (`cfg.hq_scale_by_corp`) reaches the landmark slot, the
## compound's placement, slots, entry, central server and HQ-run camera; other corporations stay at 1.

const CORPS: Array[StringName] = [&"meridian", &"halcyon", &"orbital", &"rebel_cell"]

var _cfg: CityConfig


func before_all() -> void:
	_cfg = CityView3D.CONFIG


func test_solace_is_at_least_quadruple_and_others_unchanged() -> void:
	assert_gte(HqCompoundStage.hq_scale(_cfg, &"solace"), 4.0)
	for c in CORPS:
		assert_eq(HqCompoundStage.hq_scale(_cfg, c), 1.0, "%s unscaled" % c)


func test_factor_reaches_placement() -> void:
	var m := HqCompoundStage.manifest(&"solace")
	var at := HqCompoundStage.place(_cfg, &"solace", m)
	var s := HqCompoundStage.hq_scale(_cfg, &"solace")
	assert_almost_eq(at.basis.get_scale().x, s, 0.0001)
	assert_almost_eq(at.basis.get_scale().y, s, 0.0001)
	var m2 := HqCompoundStage.manifest(&"meridian")
	assert_almost_eq(HqCompoundStage.place(_cfg, &"meridian", m2).basis.get_scale().x, 1.0, 0.0001)


func test_slots_entry_and_server_stay_inside_the_scaled_building() -> void:
	var m := HqCompoundStage.manifest(&"solace")
	var l := HqCompoundStage.layout(&"solace")
	var at := HqCompoundStage.place(_cfg, &"solace", m)
	var fp: Dictionary = m["footprint"]
	var lo := Vector3(float(fp["min"][0]), float(fp["min"][1]), float(fp["min"][2]))
	var hi := Vector3(float(fp["max"][0]), float(fp["max"][1]), float(fp["max"][2]))
	var box := AABB(at * lo, Vector3.ZERO).expand(at * hi)
	assert_almost_eq(box.size.y, (hi.y - lo.y) * HqCompoundStage.hq_scale(_cfg, &"solace"), 0.01, "height scaled")
	box = box.grow(at.basis.get_scale().x * 3.0)  # the entry stands a little outside the wall
	assert_true(box.has_point(HqCompoundStage.server_point(l, at)), "central server inside")
	assert_true(box.has_point(HqCompoundStage.entry_point(l, at)), "entry inside")
	for i in range(0, l.layer_slots.size()):
		assert_true(box.has_point(at * l.layer_slots[i]), "slot %d inside" % i)
	var r := HqCompoundStage.footprint_rect(m, at)
	assert_almost_eq(r.size.x, 26.124 * HqCompoundStage.hq_scale(_cfg, &"solace"), 0.01)


func test_hq_run_camera_refits() -> void:
	var m := HqCompoundStage.manifest(&"solace")
	var one := HqCompoundStage.camera(_cfg, m, Transform3D(Basis(), Vector3.ZERO), Vector2(1920, 1080))
	var at := HqCompoundStage.place(_cfg, &"solace", m)
	var big := HqCompoundStage.camera(_cfg, m, at, Vector2(1920, 1080))
	assert_almost_eq(big.ortho, one.ortho * HqCompoundStage.hq_scale(_cfg, &"solace"), 0.01)


## S9e.5: the boss-fight backdrop's HQ close-up reads the factor: the fitted landmark box is hq_scale times the unscaled one, and its
## shot's camera still frames the whole box.
func test_backdrop_landmark_box_follows_the_factor() -> void:
	var path := BackdropCatalog.hq_landmark_path(&"solace")
	if path == "":
		pending("no Solace landmark path")
		return
	var lot := BackdropCatalog.hq_lot(&"solace")
	var scaled := BackdropCatalog.landmark_box(_cfg, path, lot, &"solace")
	var one := _cfg.duplicate() as CityConfig
	one.hq_scale_by_corp = {}
	var plain := BackdropCatalog.landmark_box(one, path, lot, &"solace")
	var k := HqCompoundStage.hq_scale(_cfg, &"solace")
	assert_almost_eq(scaled.size.y, plain.size.y * k, 0.01, "height scaled")
	assert_almost_eq(scaled.size.x, plain.size.x * k, 0.01, "width scaled")
	assert_gt(scaled.end.y, plain.end.y, "the crown stands higher")
	var m := BackdropCatalog.landmark_box(_cfg, BackdropCatalog.hq_landmark_path(&"meridian"), BackdropCatalog.hq_lot(&"meridian"), &"meridian")
	var m1 := BackdropCatalog.landmark_box(one, BackdropCatalog.hq_landmark_path(&"meridian"), BackdropCatalog.hq_lot(&"meridian"), &"meridian")
	assert_eq(m, m1, "other corps unchanged")
