extends GutTest
## Art variant "traffic carries the corporation colour": the switch is off by default (r43 look), a car's corporation is deterministic per city seed and car key, cars near an HQ lean to its corporation,
## the head / tail tints follow the config (head = corp hue at value 0.55, tail = the same hue darker), the random traffic (CityTrafficGen) is seeded and varied, speeds scale, and the streak swap has a threshold.

var _cfg: CityConfig
const HQS := {&"solace": Rect2i(0, 0, 4, 4), &"halcyon": Rect2i(100, 0, 4, 4), &"meridian": Rect2i(0, 100, 4, 4)}


func before_all() -> void:
	_cfg = CityView3D.CONFIG


func test_switch_on_by_default() -> void:
	assert_true(CityConfig.new().traffic_corp_colour_on, "script default (port: ON, B-085)")
	assert_true(_cfg.traffic_corp_colour_on, "shipped city_config.tres")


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
	off.traffic_corp_colour_on = false
	assert_gt(_max_chroma(CityMeshKit.lane_mesh_of(off, _street())), 0.3, "r43: the lane strips carry the street colour")
	assert_lt(_max_chroma(CityMeshKit.lane_mesh_of(on, _street())), 0.15, "variant: neutral lane strips")
	var glow := Color(0.55, 0.45, 0.40)
	assert_eq(CityA2Features._road_tint(off, glow), glow, "switch off: unchanged")
	var t := CityA2Features._road_tint(on, glow)
	assert_almost_eq(t.r, t.g, 0.0001)
	assert_almost_eq(t.g, t.b, 0.0001)


const CORPS := {&"solace": Color(0.588, 1.0, 0.275), &"halcyon": Color(0.69, 0.43, 1.0), &"meridian": Color(1.0, 0.55, 0.10), &"orbital": Color(0.80, 0.94, 1.0), &"aurelian": Color(0.16, 0.86, 0.65)}


func test_head_is_corp_hue_and_tail_a_darker_glowing_shade() -> void:
	for id: StringName in CORPS:
		var corp: Color = CORPS[id]
		var h := CityTrafficCorp.head(_cfg, corp)
		var t := CityTrafficCorp.tail(_cfg, corp)
		assert_almost_eq(h.h, corp.h, 0.001, "%s head hue" % id)
		assert_almost_eq(t.h, corp.h, 0.001, "%s tail hue" % id)
		assert_almost_eq(h.s, 1.0, 0.001)
		assert_almost_eq(t.s, 1.0, 0.001)
		assert_almost_eq(h.v, _cfg.traffic_head_value, 0.001, "head = the old tail value")
		assert_almost_eq(t.v, _cfg.traffic_tail_value, 0.001)
		assert_between(_cfg.traffic_tail_value, 0.35, 0.40, "tail V about 0.35 to 0.4")
		assert_lt(t.v, h.v, "tail darker than head")
		var lit := t * _cfg.traffic_tail_gain
		assert_gt(maxf(lit.r, maxf(lit.g, lit.b)), 0.45, "%s tail still glows (never black)" % id)
		assert_lt(minf(lit.r, minf(lit.g, lit.b)), 0.3 * maxf(lit.r, maxf(lit.g, lit.b)) + 0.001, "%s tail keeps its hue (not grey / white)" % id)


func _gen_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for run in 8:
		for dir in 2:
			for lane in 2:
				rows.append({"length": 300.0, "tail": dir == 1, "run": run, "pool": run * 2 + dir})
	return rows


func _lane_positions(cars: Array[Dictionary], row: int) -> Array[float]:
	var out: Array[float] = []
	for c in cars:
		if int(c["row"]) == row:
			out.append(float(c["phase"]) * 300.0)
	out.sort()
	return out


func test_random_traffic_is_seeded_and_varied() -> void:
	var rows := _gen_rows()
	var a := CityTrafficGen.cars(_cfg, rows, 11, CityTrafficGen.Kind.STREET, 30.0)
	var b := CityTrafficGen.cars(_cfg, rows, 11, CityTrafficGen.Kind.STREET, 30.0)
	var c := CityTrafficGen.cars(_cfg, rows, 12, CityTrafficGen.Kind.STREET, 30.0)
	assert_gt(a.size(), 20)
	assert_eq(a.size(), b.size(), "same seed, same traffic")
	for i in a.size():
		assert_eq(a[i]["phase"], b[i]["phase"])
		assert_eq(a[i]["row"], b[i]["row"])
	var same := a.size() == c.size()
	if same:
		for i in a.size():
			if a[i]["phase"] != c[i]["phase"]:
				same = false
				break
	assert_false(same, "another seed gives other traffic")
	# Gaps: the variance is above 0, no gap below the minimum, platoons (tight gaps) and long gaps both occur.
	var gaps: Array[float] = []
	for r in rows.size():
		var pos := _lane_positions(a, r)
		for i in range(1, pos.size()):
			gaps.append(pos[i] - pos[i - 1])
	assert_gt(gaps.size(), 20)
	var mean := 0.0
	for g in gaps:
		mean += g
	mean /= gaps.size()
	var var_sum := 0.0
	for g in gaps:
		var_sum += (g - mean) * (g - mean)
	assert_gt(var_sum / gaps.size(), 1.0, "gap variance above 0 (random spacing)")
	assert_gte(gaps.min(), _cfg.traffic_min_gap.x - 0.01, "no gap under the minimum")
	assert_gt(gaps.max(), mean * 2.0, "long gaps between platoons")


func test_random_density_speed_and_no_passing() -> void:
	var rows := _gen_rows()
	var cars := CityTrafficGen.cars(_cfg, rows, 5, CityTrafficGen.Kind.STREET, 30.0)
	var per_run := {}
	var speeds := {}
	for c in cars:
		var r := int(c["row"])
		per_run[int(rows[r]["run"])] = int(per_run.get(int(rows[r]["run"]), 0)) + 1
		var v := float(c["speed"]) * 300.0
		if speeds.has(r):
			assert_almost_eq(float(speeds[r]), v, 0.001, "one speed per lane: cars of a lane never pass each other")
		speeds[r] = v
		assert_between(v, 30.0 * (1.0 - _cfg.traffic_speed_var) - 0.01, 30.0 * (1.0 + _cfg.traffic_speed_var) + 0.01, "lane speed within the variance")
	var lo := 1000000
	var hi := 0
	for run in 8:
		lo = mini(lo, int(per_run.get(run, 0)))
		hi = maxi(hi, int(per_run.get(run, 0)))
	assert_gt(hi, lo * 1.5 + 1, "random density per street: quiet and busy ones")
	var distinct := {}
	for r in speeds:
		distinct[snappedf(float(speeds[r]), 0.01)] = true
	assert_gt(distinct.size(), 3, "the lanes run at different speeds")
	var lanes_used := {}
	for c in cars:
		lanes_used[int(c["row"])] = true
	assert_gt(lanes_used.size(), 8, "cars choose among the lanes of a pool")


func test_speed_scaling_deck_and_street() -> void:
	var lot_bu := 6.0
	var lot_s := 2.4
	var street := CityTrafficCorp.street_speed_bu(_cfg, lot_bu, lot_s)
	var deck := CityTrafficCorp.deck_speed_bu(_cfg, lot_bu, lot_s)
	assert_almost_eq(street, lot_bu / lot_s * _cfg.traffic_street_speed, 0.0001)
	assert_gte(_cfg.traffic_street_speed / 1.4, 9.9, "street traffic is about 10x the round 2 speed (1.4 x base)")
	assert_almost_eq(deck / street, _cfg.traffic_deck_speed_mult, 0.0001)
	assert_between(deck / street, 3.0, 4.0, "deck about 3.5x street")


func test_streak_swap_threshold() -> void:
	var bpp := 0.1
	var thr_bu := _cfg.traffic_streak_px_per_s * bpp
	assert_eq(CityTrafficGen.streak_mix(_cfg, thr_bu * 0.9, bpp), 0.0, "below the threshold: the car")
	assert_eq(CityTrafficGen.streak_mix(_cfg, thr_bu * _cfg.traffic_streak_blend * 1.01, bpp), 1.0, "above it: the streak")
	var mid := CityTrafficGen.streak_mix(_cfg, thr_bu * (1.0 + _cfg.traffic_streak_blend) * 0.5, bpp)
	assert_between(mid, 0.1, 0.9, "cross-fade between the two")
	var last := 0.0
	for i in 40:
		var m := CityTrafficGen.streak_mix(_cfg, thr_bu * (0.8 + float(i) * 0.05), bpp)
		assert_gte(m, last, "monotonic: no pop")
		assert_lt(m - last, 0.2, "small steps: a cross-fade")
		last = m
	assert_gt(CityTrafficGen.streak_mix(_cfg, thr_bu, bpp * 0.5), CityTrafficGen.streak_mix(_cfg, thr_bu, bpp * 2.0), "zoomed in the same car is faster on screen")
