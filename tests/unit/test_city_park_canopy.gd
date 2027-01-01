extends GutTest
## A-213 (2026-11-20): the park and apron trees (CityParkKit) read as trees, not crowds. Each clump is one merged canopy: every lobe
## overlaps its main dome (one silhouette, never a lone dot), the canopy is at least `park_canopy_min_district_px` wide at the district
## pose (no person-scale speck), wider than tall (a low crown, not a standing figure), in readable teal-greens (not near-black), and
## hashed (same lot, same canopy).

const CITY_SEED := 7
## The plate census district pose: ortho 440 BU across 1920 px (CityIsoCamera.ortho is the view's width).
const DISTRICT_PPB := 1920.0 / 440.0

var _cfg: CityConfig
var _kc: CityKitConfigData
var _parks: Array[Vector2i] = []


func before_all() -> void:
	_cfg = CityView3D.CONFIG
	_kc = CityKitConfigData.shipped()
	_parks = CityParkKit.parks_in(CITY_SEED, _cfg.city_rect)


func test_canopies_ship_on_in_readable_teal_greens() -> void:
	assert_true(_kc.park_canopy_on, "A-213: the merged canopies ship on")
	assert_eq(_kc.validate(), [] as Array[String], "the kit config validates")
	assert_false(_kc.park_canopy_cols.is_empty())
	for c: Color in _kc.park_canopy_cols:
		assert_gt(c.v, 0.3, "not near-black on the dark lawn: %s" % str(c))
		assert_gt(c.g, c.r, "green to teal, not red or brown: %s" % str(c))
		assert_gt(c.v, _cfg.park_lawn.v * 2.0, "lighter than the lawn it stands on")


func test_every_canopy_is_one_silhouette_of_more_than_person_scale() -> void:
	assert_gt(_parks.size(), 0, "seed 7 has parks")
	var n := 0
	for l: Vector2i in _parks:
		for canopy: Array in CityParkKit.canopies(_cfg, _kc, l, _kc.park_canopy_cols):
			n += 1
			var main: Dictionary = canopy[0]
			var w := float(main["w"])
			assert_gte(2.0 * w * DISTRICT_PPB, _kc.park_canopy_min_district_px, "canopy %s wide enough at district (no person-scale speck)" % str(l))
			for d: Dictionary in canopy:
				assert_lt(float(d["h"]), float(d["w"]) * 2.0, "a low crown, wider than tall (not a standing figure)")
				var off := ((d["at"] as Vector2) - (main["at"] as Vector2)).length() * _cfg.lot_bu
				assert_lt(off, w, "every lobe's centre lies inside the main dome: one merged silhouette")
	assert_gt(n, 0, "canopies planned")


func test_canopies_are_hashed() -> void:
	var l: Vector2i = _parks[0]
	assert_eq(str(CityParkKit.canopies(_cfg, _kc, l, _kc.park_canopy_cols)), str(CityParkKit.canopies(_cfg, _kc, l, _kc.park_canopy_cols)), "same lot, same canopies")


func test_the_switch_restores_the_old_tree_clumps() -> void:
	var terrain := CityModel.build(_cfg, CITY_SEED).terrain
	var lots: Array[Vector2i] = [_parks[0], _parks[_parks.size() / 2]]
	var on := CityParkKit.blueprint(_cfg, lots, terrain, {}, true, false)
	var off_kc := _kc.duplicate() as CityKitConfigData
	off_kc.park_canopy_on = false
	CityKitConfigData.tool_override = off_kc
	var off := CityParkKit.blueprint(_cfg, lots, terrain, {}, true, false)
	CityKitConfigData.tool_override = null
	assert_not_null(on)
	assert_not_null(off)
	assert_ne(str(on.to_mesh().get_aabb()) + str(on.to_mesh().surface_get_array_len(0)), str(off.to_mesh().get_aabb()) + str(off.to_mesh().surface_get_array_len(0)), "park_canopy_on switches the canopy look")
