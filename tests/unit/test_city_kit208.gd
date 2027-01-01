extends GutTest
## Art city kit 1 (tier fast): CityKit208 on the real seed-7 city. Deterministic; every piece obeys its switch; per-chunk caps hold;
## the ads are abstract layouts only (A-213: no figures, no faces) and no emitter is red (A-214); clutter grows as wealth falls and the
## corp precinct carries none; wall items keep out of neighbouring buildings (PG5c); mast tips turn amber / white; the LOD floor
## round-trips through the phase channel and leaves non-kit phases alone.

const CITY_CONFIG := preload("res://content/config/city_config.tres")
const SEED := 7

var _m: CityModel


## The shipped city has rooftop masts off since look1 (2026-11-23, r6_mast_share 0); the mast and beacon rules are tested on a copy
## with the script's default share, so they stay covered for a city look that turns masts back on.
func _mast_cfg() -> CityConfig:
	var c := CITY_CONFIG.duplicate() as CityConfig
	c.r6_mast_share = CityConfig.new().r6_mast_share
	return c
var _kc: CityKitConfigData


func before_all() -> void:
	_m = CityModel.build(CITY_CONFIG, SEED)
	_kc = CityKitConfigData.shipped().duplicate() as CityKitConfigData
	for p: String in ["blades", "billboards", "holo", "storefront", "clutter", "lights", "beacon", "life"]:
		_kc.set("%s_on" % p, true)


func _plan(kc: CityKitConfigData) -> Array[Dictionary]:
	return CityKit208.plan(CITY_CONFIG, kc, _m.prisms, _m.fields, _m.streets, func(l: Vector2) -> float: return _m.ground_at(l), SEED)


func _sig(quads: Array[Dictionary]) -> String:
	var parts := PackedStringArray()
	for q: Dictionary in quads:
		parts.append("%s|%s|%s|%.4f|%d" % [q["cat"], str(q["pts"]), str(q["cols"][0]), float(q["phase"]), int(q["mode"])])
	return "\n".join(parts).md5_text()


func test_shipped_config_loads_and_its_defaults_follow_the_panel() -> void:
	var kc := CityKitConfigData.shipped()
	assert_not_null(kc, "city_kit.tres loads")
	assert_eq(kc.validate().size(), 0)
	assert_eq(kc.palette.size(), 7, "RECIPE 6 palette")
	assert_eq(kc.beacon_cols.size(), 1, "one beacon colour")
	assert_true(CityKit208._is_red(kc.beacon_cols[0]), "A-223.5: the beacons are red")
	# kit1 panels (city_kit1a / 1b): no sign / clutter / life piece beat before on STYLE, so they ship off; A-223.5: the beacons ship on.
	var shipped := CityKit208.plan(CITY_CONFIG, kc, _m.prisms, _m.fields, _m.streets, func(l: Vector2) -> float: return _m.ground_at(l), SEED)
	assert_gt(shipped.size(), 0, "the beacons draw")
	for q: Dictionary in shipped:
		assert_true(String(q["cat"]).begins_with("kit_beacon"), "only the beacon piece ships on (%s)" % q["cat"])


func test_plan_is_deterministic_and_places_every_piece() -> void:
	var a := _plan(_kc)
	var b := _plan(_kc)
	assert_eq(a.size(), b.size())
	assert_eq(_sig(a), _sig(b), "same seed, same quads")
	var cen := CityKit208.census(a)
	for cat in ["kit_blade", "kit_billboard", "kit_holo", "kit_store", "kit_clutter", "kit_lights", "kit_beacon", "kit_steam"]:
		assert_gt(int(cen.get(cat, 0)), 0, "seed 7 carries %s" % cat)


func test_each_switch_turns_its_piece_off() -> void:
	var pairs := {"blades_on": ["kit_blade"], "billboards_on": ["kit_billboard"], "holo_on": ["kit_holo"], "storefront_on": ["kit_store"],
		"clutter_on": ["kit_clutter", "kit_lights"], "lights_on": ["kit_lights"], "beacon_on": ["kit_beacon"], "life_on": ["kit_steam"]}
	for sw: String in pairs:
		var kc := _kc.duplicate() as CityKitConfigData
		kc.set(sw, false)
		var cen := CityKit208.census(_plan(kc))
		for cat: String in pairs[sw]:
			assert_eq(int(cen.get(cat, 0)), 0, "%s off leaves no %s" % [sw, cat])
	var off := _kc.duplicate() as CityKitConfigData
	off.kit_on = false
	assert_eq(_plan(off).size(), 0, "kit_on off: nothing")


func test_per_chunk_caps_hold() -> void:
	var kc := _kc.duplicate() as CityKitConfigData
	kc.cap_blades = 2
	kc.cap_billboards = 1
	kc.cap_holo = 1
	var per := {}
	for q: Dictionary in _plan(kc):
		var cat := String(q["cat"])
		# One sign quad (mode 7) per blade / board; a holo body is mode 4.
		var head: bool = (cat in ["kit_blade", "kit_billboard"] and int(q["mode"]) == CityKit208.SIGN_MODE) or (cat == "kit_holo" and int(q["mode"]) == CityKit208.HOLO_MODE)
		if not head:
			continue
		var ch := CityKit208._chunk_of(CITY_CONFIG, _m.prisms[int(q["own"])])
		var k := "%s:%s" % [cat, str(ch)]
		per[k] = int(per.get(k, 0)) + 1
	assert_false(per.is_empty())
	for k: String in per:
		var cap := 2 if k.begins_with("kit_blade") else 1
		assert_lte(int(per[k]), cap, "cap per chunk: %s" % k)


func test_ads_are_abstract_layouts_and_no_emitter_is_red() -> void:
	var banned := ["face", "figure", "person", "people", "portrait", "body", "human"]
	for l: StringName in CityKitConfigData.AD_LAYOUTS:
		for w: String in banned:
			assert_false(String(l).contains(w), "A-213: layout %s is no figure" % l)
	for key in 500:
		assert_has(CityKitConfigData.AD_LAYOUTS, CityKit208.ad_layout(key))
	var red := 0
	for q: Dictionary in _plan(_kc):
		if String(q["cat"]).begins_with("kit_beacon"):
			continue  # A-223.5: red beacons are exempt
		var emit: Array = (q["cols"] as Array) + ([Color((q["ck"] as Color).r, (q["ck"] as Color).g, (q["ck"] as Color).b)] if q.has("ck") else [])
		for c: Color in emit:
			if c.v > 0.05 and CityKit208._is_red(c):
				red += 1
	assert_eq(red, 0, "A-214: no red emitter but the beacons")
	for c: Color in _kc.palette + _kc.fascia_warm + _kc.awning_cols + _kc.roof_light_cols + _kc.cloth_cols:
		assert_false(CityKit208._is_red(c), "palette colour %s is not red" % str(c))


func test_clutter_grows_as_wealth_falls_and_skips_the_precinct() -> void:
	var f := _m.fields
	var by_own := {}
	for q: Dictionary in _plan(_kc):
		if String(q["cat"]).begins_with("kit_beacon"):
			continue  # A-223.5: red beacons are exempt
		if String(q["cat"]) == "kit_clutter":
			by_own[int(q["own"])] = int(by_own.get(int(q["own"]), 0)) + 1
	var poor := [0, 0]
	var rich := [0, 0]
	for n in _m.prisms.size():
		var bid := int(_m.prisms[n].get("bid", -1))
		if bid < 0 or f.buildings.type[bid] == CityBuildings.NONE:
			continue
		if f.corp[bid] != &"":
			assert_false(by_own.has(n), "no clutter in the corp precinct (prism %d)" % n)
		var w := f.wealth[bid]
		if w < 0.3:
			poor[0] += int(by_own.get(n, 0))
			poor[1] += 1
		elif w >= _kc.clutter_wealth:
			rich[0] += int(by_own.get(n, 0))
			rich[1] += 1
	assert_gt(poor[1], 0)
	assert_gt(rich[1], 0)
	assert_gt(float(poor[0]) / poor[1], 2.0 * float(rich[0]) / rich[1], "poor blocks carry more clutter: %s vs %s" % [str(poor), str(rich)])


func test_wall_items_keep_out_of_neighbours() -> void:
	var by_lot := CityNeonKit._prisms_by_lot(_m.prisms)
	var bad := 0
	var n := 0
	for q: Dictionary in _plan(_kc):
		if String(q["cat"]).begins_with("kit_beacon"):
			continue  # A-223.5: red beacons are exempt
		if not (String(q["cat"]) in ["kit_blade", "kit_billboard", "kit_store"]):
			continue
		var pts: Array = q["pts"]
		var mid := ((pts[0] as Vector3) + (pts[1] as Vector3)) * 0.5
		n += 1
		if CityNeonKit._inside_other(CITY_CONFIG, _m.prisms, by_lot, Vector2(mid.x, mid.z), int(q["own"]), (pts[0] as Vector3).y + 0.05):
			bad += 1
	assert_gt(n, 0)
	# 2026-11-25: 1.007 % on the denser look1 city (380 of 37,736); the guard stays near 1 %.
	assert_lt(float(bad) / n, 0.011, "PG5c guard: %d of %d wall quads stand inside a neighbour" % [bad, n])


func test_mast_tips_turn_amber_or_white() -> void:
	var masts := CityNeonKit.masts(_mast_cfg(), _m.prisms)
	var rc := CityKit208.recolour_beacons(_kc, masts)
	assert_eq(rc.size(), masts.size())
	var tips := 0
	for q: Dictionary in rc:
		if not bool(q.get("tip", false)):
			continue
		tips += 1
		var c: Color = q["cols"][0]
		var ok := false
		for b: Color in _kc.beacon_cols:
			var bb := b * _kc.beacon_gain
			ok = ok or (absf(c.r - bb.r) < 0.01 and absf(c.g - bb.g) < 0.01 and absf(c.b - bb.b) < 0.01)
		assert_true(ok, "tip is a beacon colour")
	assert_gt(tips, 0)
	assert_eq(CityKit208.mast_overdraw(_kc, masts).size(), tips, "one overdraw per tip")
	assert_true(masts[0].has("mast"), "the inputs are not changed")


func test_lod_floor_round_trips_and_leaves_plain_phases() -> void:
	for lod: float in [0.0, 0.5, 1.2, 2.0]:
		for ph: float in [0.0, 0.37, 0.99]:
			var p := CityKit208.pack_phase(ph, lod)
			assert_almost_eq(CityKit208.lod_of(p), lod, 0.001)
			assert_almost_eq(fposmod(p, 16.0), ph * 0.999, 0.001)
	assert_eq(CityKit208.lod_of(0.73), 0.0, "a neon phase (under 1) has no floor")


## Street light (judges' "unlit streets"): pools under the lamps, spill out of shop fronts, wet streaks toward the camera; each part
## obeys its switch, the shapes lie on the ground (flat quads), pools stay out of buildings, colours are never red (A-214), caps hold.
func test_street_light_pools_spill_and_wet_streaks() -> void:
	var lamps := PackedVector2Array()
	for st: Dictionary in _m.streets:
		var l: Vector2i = st["lot"]
		lamps.append(Vector2(l) + Vector2(0.2, 0.5))
		lamps.append(Vector2(l) + Vector2(0.8, 0.5))
	var kc := CityKitConfigData.shipped().duplicate() as CityKitConfigData
	kc.beacon_on = false  # the street light parts alone (A-223.5 ships the beacons on)
	var ground := func(l: Vector2) -> float: return _m.ground_at(l)
	assert_eq(CityKit208.plan(CITY_CONFIG, kc, _m.prisms, _m.fields, _m.streets, ground, SEED, lamps).size(), 0, "street light ships off: nothing drawn")
	kc.street_light_on = true
	var a := CityKit208.plan(CITY_CONFIG, kc, _m.prisms, _m.fields, _m.streets, ground, SEED, lamps)
	assert_eq(_sig(a), _sig(CityKit208.plan(CITY_CONFIG, kc, _m.prisms, _m.fields, _m.streets, ground, SEED, lamps)), "deterministic")
	var cen := CityKit208.census(a)
	for cat in ["kit_pool", "kit_spill", "kit_wet"]:
		assert_gt(int(cen.get(cat, 0)), 0, "seed 7 carries %s" % cat)
	var by_lot := CityNeonKit._prisms_by_lot(_m.prisms)
	var per_chunk := {}
	for q: Dictionary in a:
		var pts: Array = q["pts"]
		var y0: float = (pts[0] as Vector3).y
		for p: Vector3 in pts:
			assert_almost_eq(p.y, y0, 0.001, "%s lies flat on the ground" % q["cat"])
		assert_true(int(q["mode"]) in [CityKit208.POOL_MODE, CityKit208.SPILL_MODE, CityKit208.WET_MODE], "haze modes only")
		assert_false(CityKit208._is_red(q["cols"][0]), "no red light (A-214)")
		if q["cat"] == "kit_pool":
			var c := ((pts[0] as Vector3) + (pts[2] as Vector3)) * 0.5
			assert_false(CityNeonKit._inside_other(CITY_CONFIG, _m.prisms, by_lot, Vector2(c.x, c.z), -1, c.y + 0.5), "a pool is never inside a building")
			var lot := CityIsoCamera.world_to_lot(CITY_CONFIG, c)
			var ch := Vector2i(floori(lot.x / CITY_CONFIG.chunk_lots), floori(lot.y / CITY_CONFIG.chunk_lots))
			per_chunk[ch] = int(per_chunk.get(ch, 0)) + 1
	for part: String in ["pools_on", "spill_on", "wet_on"]:
		var k2 := kc.duplicate() as CityKitConfigData
		k2.set(part, false)
		var c2 := CityKit208.census(CityKit208.plan(CITY_CONFIG, k2, _m.prisms, _m.fields, _m.streets, ground, SEED, lamps))
		var cat: String = {"pools_on": "kit_pool", "spill_on": "kit_spill", "wet_on": "kit_wet"}[part]
		assert_eq(int(c2.get(cat, 0)), 0, "%s off: no %s" % [part, cat])
	if per_chunk.size() > 1:
		for ch: Vector2i in per_chunk:
			assert_lte(int(per_chunk[ch]), kc.cap_pools, "pools per chunk under the cap")


## A-223.5: the red beacons are bright lights: every mast gets one flat glow sprite in the screen plane (a disc and flare, wider
## than tall, never a ball on a stick), carrying its size floor; the blink phase is a hash of the building (same key, same phase,
## no RNG); the roof-corner beacons of tall buildings carry a core and a glow; the switch turns all of it off; nothing of it lies on
## the ground (no red street light).
func test_red_beacons_are_flat_glows_with_a_per_building_blink() -> void:
	var kc := CityKitConfigData.shipped()
	CityCorpColor.prepare(CITY_CONFIG, _m.hqs, _m.prisms, SEED)
	var masts := CityNeonKit.masts(_mast_cfg(), _m.prisms)
	CityCorpColor.kinds.clear()
	var glows := CityKit208.beacon_glows(_mast_cfg(), kc, masts, _m.prisms)
	var tips := 0
	for q: Dictionary in CityKit208.recolour_beacons(kc, masts):
		tips += 1 if bool(q.get("tip", false)) else 0
	assert_gt(glows.size(), 0)
	assert_eq(glows.size() * 2, tips, "one glow per mast (two crossed tip bars each)")
	var phase_of := {}
	for q: Dictionary in glows:
		assert_eq(int(q["mode"]), CityKit208.BEACON_MODE)
		var pts: Array = q["pts"]
		var c := Vector3.ZERO
		for p: Vector3 in pts:
			c += p
		c /= 4.0
		for p: Vector3 in pts:
			assert_almost_eq((p - c).dot(CityKit208.FACE_N), 0.0, 0.001, "flat in the screen plane: a disc, not a ball")
		var w := (pts[1] as Vector3).distance_to(pts[0])
		var h := (pts[3] as Vector3).distance_to(pts[0])
		assert_gte(w, h, "a flare wider than tall")
		assert_true(CityKit208._is_red(q["cols"][0]), "red glow")
		assert_eq((q["ck"] as Color).g, kc.beacon_glow_min_px, "size floor on screen")
		var own := int(q["own"])
		if phase_of.has(own):
			assert_eq(float(q["phase"]), float(phase_of[own]), "one building, one blink phase")
		phase_of[own] = q["phase"]
	var distinct := {}
	for k in phase_of:
		distinct[snappedf(float(phase_of[k]), 0.001)] = true
	assert_gt(distinct.size(), mini(phase_of.size() / 2, 500), "phases differ building to building (0.001 buckets)")
	var plan := CityKit208.plan(CITY_CONFIG, kc, _m.prisms, _m.fields, _m.streets, func(l: Vector2) -> float: return _m.ground_at(l), SEED)
	var cen := CityKit208.census(plan)
	assert_gt(int(cen.get("kit_beacon", 0)), 0, "roof-corner cores")
	assert_eq(int(cen.get("kit_beacon_glow", 0)), int(cen.get("kit_beacon", 0)), "a glow per roof-corner core")
	for q: Dictionary in plan:
		var lo := INF
		for p: Vector3 in q["pts"]:
			lo = minf(lo, p.y)
		assert_gt(lo, 1.0, "beacons stand on roofs, never on the street")
		if String(q["cat"]) == "kit_beacon_glow":
			assert_almost_eq(CityKit208.lod_of(float(q["phase"])), kc.lod_px_beacon_glow_corner, 0.001, "A-223.6: corner glows drop out at map zoom")
	for q: Dictionary in glows:
		assert_almost_eq(CityKit208.lod_of(float(q["phase"])), kc.lod_px_beacon, 0.001, "A-223.6: the mast light shows at every zoom")
	var off := kc.duplicate() as CityKitConfigData
	off.beacon_on = false
	assert_eq(CityKit208.plan(CITY_CONFIG, off, _m.prisms, _m.fields, _m.streets, func(l: Vector2) -> float: return _m.ground_at(l), SEED).size(), 0, "the switch turns it off")


## S9e.1: only `beacon_share` of the beacon-eligible buildings keep a beacon, the tallest first; the same city gives the same set.
func test_beacon_share_is_honoured_tallest_first_and_deterministic() -> void:
	var kc := CityKitConfigData.shipped().duplicate() as CityKitConfigData
	kc.beacon_share = 1.0
	var all_keep := CityKit208.mast_keep(_mast_cfg(), kc, _m.prisms)
	assert_gt(all_keep.size(), 10, "the seed-7 city has masts")
	kc.beacon_share = 0.34
	var keep := CityKit208.mast_keep(_mast_cfg(), kc, _m.prisms)
	assert_eq(keep.size(), ceili(0.34 * float(all_keep.size())), "the share of masts keeps a beacon")
	assert_eq(keep.keys(), CityKit208.mast_keep(_mast_cfg(), kc, _m.prisms).keys(), "same seed, same set")
	var kept_h := 0.0
	var drop_h := 0.0
	for own: int in all_keep:
		var pr: Dictionary = _m.prisms[own]
		var h := float(pr["y0"]) + float(pr["h"])
		if keep.has(own):
			kept_h += h
		else:
			drop_h += h
	assert_gt(kept_h / float(keep.size()), drop_h / float(all_keep.size() - keep.size()), "the kept beacons are the taller buildings")
	var masts := CityNeonKit.masts(_mast_cfg(), _m.prisms)
	var tips_all := 0
	var tips_kept := 0
	for q: Dictionary in CityKit208.recolour_beacons(kc, masts, all_keep):
		tips_all += 1 if bool(q.get("tip", false)) else 0
	for q: Dictionary in CityKit208.recolour_beacons(kc, masts, keep):
		tips_kept += 1 if bool(q.get("tip", false)) else 0
	assert_lt(tips_kept, tips_all, "fewer recoloured mast tips")
	var glows := CityKit208.beacon_glows(_mast_cfg(), kc, masts, _m.prisms, keep)
	assert_lt(glows.size(), CityKit208.beacon_glows(_mast_cfg(), kc, masts, _m.prisms, all_keep).size(), "fewer mast glows")
	var plan_all := _count_cat(_plan_with_share(1.0), "kit_beacon")
	var plan_few := _count_cat(_plan_with_share(0.34), "kit_beacon")
	assert_lt(plan_few, plan_all, "fewer roof-corner beacons")
	assert_gt(plan_few, 0, "some roof-corner beacons remain")


func _plan_with_share(share: float) -> Array[Dictionary]:
	var kc := CityKitConfigData.shipped().duplicate() as CityKitConfigData
	kc.beacon_share = share
	return _plan(kc)


func _count_cat(quads: Array[Dictionary], cat: String) -> int:
	var n := 0
	for q: Dictionary in quads:
		if String(q["cat"]) == cat:
			n += 1
	return n


## S9e.2: the corp tint amount is within min..max (Solace scaled), the same seed gives the same amount, a neutral lot none.
func test_corp_tint_amount_range_seed_and_neutral() -> void:
	var kc := CityKitConfigData.shipped()
	assert_gt(kc.corp_tint_max, kc.corp_tint_min, "a range")
	var lo := 9.0
	var hi := -1.0
	for i in 400:
		var seed := float(i) * 0.0137 + 0.2
		var t := kc.corp_tint_of(seed, 2)
		lo = minf(lo, t)
		hi = maxf(hi, t)
		assert_eq(t, kc.corp_tint_of(seed, 2), "same seed, same tint")
		assert_almost_eq(kc.corp_tint_of(seed, 1), t * kc.corp_tint_solace_k, 0.00001, "Solace scaled")
		assert_eq(kc.corp_tint_of(seed, 0), 0.0, "neutral lot: no tint")
	assert_gte(lo, kc.corp_tint_min, "never under min")
	assert_lte(hi, kc.corp_tint_max, "never over max")
	assert_gt(hi - lo, 0.2, "the amount really varies")
	assert_eq(kc.validate().size(), 0, "the shipped config validates")
