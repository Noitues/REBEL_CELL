extends GutTest
## PLU1 (NR4 / NR5 / NR6): the netrun street's rooms and underground.
## NR4: every room kind (and module: sewer, gallery, rail, shaft, atrium), street level and underground, has at least one animated
## effect; the effect maths are pure, deterministic, never a strobe, and at rest under reduce effects. NR6: the underground's depth
## lanes (a volume keeps its depth and is clipped to its free run). NR5: the underground layer is darker and has no bloom.

var def: NetrunKit3dDef = null


func before_all() -> void:
	def = load(NetrunKit3dDef.CONTENT_PATH) as NetrunKit3dDef


func _kinds() -> Array[String]:
	var out: Array[String] = []
	for k: Variant in def.light_presets.keys():
		out.append(String(k))
	for extra in ["rail", "atrium"]:
		out.append(extra)
	out.sort()
	return out


func test_every_kind_has_an_effect_above_and_under_grade() -> void:
	var cfg: Dictionary = def.dims.get("room_life", {})
	assert_false(cfg.is_empty(), "the kit has a room_life table")
	var table: Dictionary = cfg.get("kinds", {})
	for kind in _kinds():
		assert_true(table.has(kind), "kind %s is in the room_life table (not the fallback)" % kind)
		for under in [false, true]:
			var p: Array[Dictionary] = NetrunRoomLife.plan(cfg, kind, under, "r1")
			assert_gt(p.size(), 0, "%s (under %s) has an effect" % [kind, str(under)])
			for e: Dictionary in p:
				assert_true(NetrunRoomLife.FX_ALL.has(String(e["fx"])), "known effect %s" % str(e["fx"]))
	assert_true("drip" in NetrunRoomLife.plan(cfg, "terminal", true, "r1").map(func(e: Dictionary) -> String: return String(e["fx"])),
		"a room under grade drips")
	var sewer: Array = NetrunRoomLife.plan(cfg, "sewer", true, "x").map(func(e: Dictionary) -> String: return String(e["fx"]))
	assert_true(sewer.has("drip"), "a sewer room drips")


func test_plan_is_deterministic_and_never_in_step() -> void:
	var cfg: Dictionary = def.dims.get("room_life", {})
	assert_eq(str(NetrunRoomLife.plan(cfg, "router", true, "a")), str(NetrunRoomLife.plan(cfg, "router", true, "a")), "same key, same plan")
	var hs: Dictionary = {}
	for i in 20:
		for e: Dictionary in NetrunRoomLife.plan(cfg, "terminal", false, "room%d" % i):
			if e["fx"] == "flicker":
				hs[int(e["h"])] = true
	assert_eq(hs.size(), 20, "twenty rooms, twenty phases")
	assert_eq(NetrunRoomLife.plan({}, "x", false, "k").size(), 1, "an empty table still gives the flicker")


func test_flicker_factor_bounds_and_no_strobe() -> void:
	var slot := 2.4
	var dip_s := 0.4
	var depth := 0.75
	var dips: int = 0
	for h in [1, 77, 12345, 999999]:
		for s in 60:
			var lo: float = 1.0
			var first: float = -1.0
			var last: float = -1.0
			var t: float = float(s) * slot
			while t < float(s + 1) * slot:
				var f: float = NetrunRoomLife.flicker_factor(h, t, slot, 0.4, dip_s, depth)
				assert_gte(f, 1.0 - depth - 0.0001, "never darker than the depth")
				assert_lte(f, 1.0, "never brighter than 1")
				if f < 0.999:
					lo = minf(lo, f)
					if first < 0.0:
						first = t
					last = t
				t += 0.02
			if first >= 0.0:
				dips += 1
				assert_lte(last - first, dip_s + 0.05, "one dip in a slot, at most dip_s long")
	assert_gt(dips, 0, "some slots dip")
	assert_eq(NetrunRoomLife.flicker_factor(5, -1.0, slot, 1.0, dip_s, depth), 1.0, "the rest state (reduce effects) is full light")
	var a: float = 0.0
	for s in 40:
		a += absf(NetrunRoomLife.flicker_factor(1, float(s) * 0.3, slot, 0.4, dip_s, depth) - NetrunRoomLife.flicker_factor(2, float(s) * 0.3, slot, 0.4, dip_s, depth))
	assert_gt(a, 0.0, "two sources do not flicker together")


func test_drip_cycles() -> void:
	var seen_wait := false
	var seen_fall := false
	for i in 200:
		var s: float = NetrunRoomLife.drip_at(3, float(i) * 0.05, 1.7, 0.45)
		assert_lte(s, 1.0, "the drop never passes the floor")
		if s < 0.0:
			seen_wait = true
		else:
			seen_fall = true
	assert_true(seen_wait and seen_fall, "a drop waits, then falls, again and again")


func test_built_room_carries_its_life() -> void:
	var kit := NetrunModuleKit.new(def, 3)
	var r: Dictionary = {"id": "7", "kind": "router", "x0": 0.0, "x1": 8.0, "y0": -6.0, "y1": -2.5, "up": false}
	var room: Node3D = kit.room(r, 10.0, 7.0, true)
	add_child_autofree(room)
	var room2: Node3D = NetrunModuleKit.new(def, 3).room(r, 10.0, 7.0, true)
	add_child_autofree(room2)
	var pa := PackedStringArray()
	var pb := PackedStringArray()
	NetrunModuleKit._digest_into(room, pa)
	NetrunModuleKit._digest_into(room2, pb)
	for i in range(1, mini(pa.size(), pb.size())):
		assert_eq(pa[i], pb[i], "same seed, same room (part %d)" % i)
	var life: NetrunRoomLife = room.get_node_or_null("Life") as NetrunRoomLife
	assert_not_null(life, "the room has a Life node")
	if life == null:
		return
	var fx: Array = life.effects.map(func(e: Dictionary) -> String: return String(e["fx"]))
	assert_true(fx.has("flicker") and fx.has("drip") and fx.has("fan"), "router under grade: flicker, fan, drip (%s)" % str(fx))
	var key: OmniLight3D = room.get_node("Flick") as OmniLight3D
	assert_false((room.get_node("Key") as OmniLight3D).shadow_enabled == false, "the shadow light is left alone")
	var base: float = key.light_energy
	var lowest: float = 1.0
	for i in 400:
		life.set_time(float(i) * 0.05)
		lowest = minf(lowest, key.light_energy / base)
	assert_lt(lowest, 0.99, "the key light dips somewhere in 20 s")
	life.set_time(-1.0)
	assert_almost_eq(key.light_energy, base, 0.0001, "the rest state is the built light")


func test_lane_clip_keeps_the_depth_and_the_widest_run() -> void:
	var vr := Rect2(0.0, -6.0, 20.0, 2.0)
	var rooms: Array = [Rect2(4.0, -7.0, 2.0, 4.0)]
	var c: Rect2 = NetrunDioramaBridge.lane_clip(vr, rooms, [], [], 2.0)
	assert_eq(c.position.y, vr.position.y, "the lane (depth) is kept")
	assert_eq(c.size.y, vr.size.y, "its height is kept")
	assert_gt(c.size.x, 12.0, "the right run, the wider one, stays")
	assert_gt(c.position.x, 6.0, "clear of the room")
	var none: Rect2 = NetrunDioramaBridge.lane_clip(Rect2(0.0, -6.0, 3.0, 2.0), [Rect2(1.0, -7.0, 1.0, 4.0)], [], [], 2.0)
	assert_eq(none.size.x, 0.0, "no run wide enough: dropped")
	assert_eq(str(NetrunDioramaBridge.lane_clip(vr, rooms, [], [], 2.0)), str(c), "deterministic")


func test_underground_layer_is_dark_and_has_no_bloom() -> void:
	var u: Dictionary = def.layers.get("under", {})
	var st: Dictionary = def.layers.get("street", {})
	assert_eq(float(u.get("glow_intensity", 1.0)), 0.0, "no bloom underground")
	assert_eq(float(u.get("rim_k", 1.0)), 0.0, "no emissive rim underground")
	assert_lt(float(u.get("exposure", 9.0)), float(st.get("exposure", def.exposure)), "darker than the street")
	assert_lt(float(u.get("solid_k", 1.0)), 0.8, "the solid ground is darkened")
