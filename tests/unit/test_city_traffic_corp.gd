extends GutTest
## Art variant "traffic carries the corporation colour": the switch is off by default (r43 look), a car's corporation is deterministic per city seed and car key, cars near an HQ lean to its corporation,
## and the head / tail tints follow the config (head = corp lerped to white, tail = corp hue at the tail value, saturated).

var _cfg: CityConfig
const HQS := {&"solace": Rect2i(0, 0, 4, 4), &"halcyon": Rect2i(100, 0, 4, 4), &"meridian": Rect2i(0, 100, 4, 4)}


func before_all() -> void:
	_cfg = CityView3D.CONFIG


func test_switch_off_by_default() -> void:
	assert_false(CityConfig.new().traffic_corp_colour_on, "script default")
	assert_false(_cfg.traffic_corp_colour_on, "shipped city_config.tres")


func test_car_corp_deterministic_per_seed() -> void:
	var a := CityTrafficCorp.make(_cfg, HQS, 777)
	var b := CityTrafficCorp.make(_cfg, HQS, 777)
	var c := CityTrafficCorp.make(_cfg, HQS, 778)
	var same := 0
	var differs := 0
	for k in 200:
		var lot := Vector2(float(k % 40), float(k / 40) * 20.0)
		assert_eq(a.corp_of(lot, k), b.corp_of(lot, k), "same seed, same car")
		same += 1
		if a.corp_of(lot, k) != c.corp_of(lot, k):
			differs += 1
	assert_eq(same, 200)
	assert_gt(differs, 0, "another seed changes some cars")


func test_cars_lean_to_nearest_hq_and_respect_cap() -> void:
	var t := CityTrafficCorp.make(_cfg, HQS, 5)
	var near := 0
	var total := 400
	var counts := {}
	for k in total:
		var c := t.corp_of(Vector2(2.0, 2.0), k)
		counts[c] = int(counts.get(c, 0)) + 1
		if c == &"solace":
			near += 1
	assert_gt(float(near) / total, 1.0 / 3.0, "the HQ's own corporation leads beside its HQ")
	assert_lte(float(near) / total, _cfg.corp_max_share + 0.08, "capped at corp_max_share (sampling slack)")
	assert_gt(counts.size(), 1, "other corporations still appear")


func test_head_and_tail_tints() -> void:
	var corp := Color(1.0, 0.55, 0.10)
	var h := CityTrafficCorp.head(_cfg, corp)
	assert_almost_eq(h.r, lerpf(corp.r, 1.0, _cfg.traffic_head_white), 0.001)
	assert_almost_eq(h.g, lerpf(corp.g, 1.0, _cfg.traffic_head_white), 0.001)
	assert_almost_eq(h.b, lerpf(corp.b, 1.0, _cfg.traffic_head_white), 0.001)
	var tl := CityTrafficCorp.tail(_cfg, corp)
	assert_almost_eq(tl.v, _cfg.traffic_tail_value, 0.001)
	assert_almost_eq(tl.s, _cfg.traffic_tail_saturation, 0.001)
	assert_almost_eq(tl.h, corp.h, 0.001)


func _street() -> Array:
	return [{"lot": Vector2i(0, 0), "along_i": true, "along_j": false, "col": Color(1.0, 0.0, 0.8), "traffic": 0.5}]


func _max_chroma(m: ArrayMesh) -> float:
	var cols: PackedColorArray = m.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var worst := 0.0
	for c in cols:
		worst = maxf(worst, maxf(c.r, maxf(c.g, c.b)) - minf(c.r, minf(c.g, c.b)))
	return worst


func test_roads_carry_no_colour_with_switch_on() -> void:
	var on := _cfg.duplicate() as CityConfig
	on.traffic_corp_colour_on = true
	var off := _cfg.duplicate() as CityConfig
	assert_gt(_max_chroma(CityMeshKit.lane_mesh_of(off, _street())), 0.3, "r43: the lane strips carry the street colour")
	assert_lt(_max_chroma(CityMeshKit.lane_mesh_of(on, _street())), 0.15, "variant: neutral lane strips")
	var glow := Color(0.55, 0.45, 0.40)
	assert_eq(CityA2Features._road_tint(off, glow), glow, "switch off: unchanged")
	var t := CityA2Features._road_tint(on, glow)
	assert_almost_eq(t.r, t.g, 0.0001)
	assert_almost_eq(t.g, t.b, 0.0001)
