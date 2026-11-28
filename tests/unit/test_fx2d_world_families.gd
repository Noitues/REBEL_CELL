extends GutTest
## FX2-D (ART-FX2): the world-space effect families on the 3D raid city (world_kill_burst, world_spawn_tracer,
## place_snap). Each has three options (A / B / C); every option on every event fits the budget (the raid tick or the
## dock's entry, at any speed, and a shorter budget the caller gives) and its tier's caps (length, debris, shake);
## nothing outlives the plan; the same seed plans the same, another seed differs; headless gives no burst (the end
## state at once); one skip completes a burst and puts the camera back.

const EPS := 0.0001
const OPTIONS: Array[StringName] = [&"A", &"B", &"C"]


func after_each() -> void:
	Motion.force_live = false
	Motion.set_speed(1.0)


func _families() -> Array:
	return [
		[WorldKillBurst.config(), WorldKillBurst.EVENTS, WorldKillBurst.plan],
		[WorldSpawnTracer.config(), WorldSpawnTracer.EVENTS, WorldSpawnTracer.plan],
		[PlaceSnap.config(), PlaceSnap.EVENTS, PlaceSnap.plan],
	]


func _ctx(seed: int) -> Dictionary:
	return {"seed": seed, "at": Vector3(100, 0, 40), "from": Vector3(20, 0, -30), "lot_bu": 36.0}


func test_three_options_each() -> void:
	for f in _families():
		var fam: WorldFxFamilyData = f[0]
		assert_not_null(fam)
		assert_true(Motion.has(fam.budget_motion), "%s budget %s" % [fam.id, fam.budget_motion])
		for oid in OPTIONS:
			var o: WorldFxOptionData = fam.option_data(oid)
			assert_not_null(o, "%s option %s" % [fam.id, oid])
			assert_not_null(FxKit.config().tier(o.tier), "%s %s tier" % [fam.id, oid])
			assert_has(WorldFxPlan.PEN_KINDS, o.pen_kind, "%s %s pen" % [fam.id, oid])
		assert_eq(fam.events.size(), fam.event_scale.size(), "%s scales" % fam.id)


func test_budget_and_caps_hold() -> void:
	for speed in [1.0, 2.0]:
		Motion.set_speed(speed)
		for f in _families():
			var fam: WorldFxFamilyData = f[0]
			var budget: float = Motion.seconds(fam.budget_motion) * fam.budget_share
			for ev in f[1]:
				for oid in OPTIONS:
					var p: Dictionary = (f[2] as Callable).call(ev, _ctx(3), oid)
					var tag: String = "%s %s %s x%.0f" % [fam.id, ev, oid, speed]
					assert_false(p.is_empty(), tag)
					var tier: FxTierData = FxKit.config().tier(fam.option_data(oid).tier)
					assert_lte(float(p["end"]), budget + EPS, tag + " in the budget")
					assert_lte(float(p["end"]), tier.length_cap_ms() / 1000.0 + EPS, tag + " in the tier")
					assert_lte(WorldFxPlan.last_t(p), float(p["end"]) + EPS, tag + " nothing outlives it")
					assert_lte(WorldFxPlan.pieces(p), tier.debris_max, tag + " debris")
					if p.has("shake"):
						assert_lte(float(p["shake"]["px"]), tier.shake_cap_px() + EPS, tag + " shake")
	# a shorter budget the caller gives holds too
	var short: Dictionary = WorldKillBurst.plan(WorldKillBurst.UNIT_KILL, _ctx(3).merged({"budget": 0.2}), &"A")
	assert_lte(float(short["end"]), 0.2 + EPS)
	assert_lte(WorldFxPlan.last_t(short), 0.2 + EPS)


func test_same_seed_same_show() -> void:
	for f in _families():
		for oid in OPTIONS:
			var ev: StringName = (f[1] as Array)[0]
			var a: Dictionary = (f[2] as Callable).call(ev, _ctx(11), oid)
			var b: Dictionary = (f[2] as Callable).call(ev, _ctx(11), oid)
			var c: Dictionary = (f[2] as Callable).call(ev, _ctx(12), oid)
			assert_eq(var_to_str(a), var_to_str(b), "%s %s replays" % [f[0].id, oid])
			assert_ne(var_to_str(a), var_to_str(c), "%s %s another seed differs" % [f[0].id, oid])


func test_options_differ() -> void:
	for f in _families():
		var ev: StringName = (f[1] as Array)[0]
		var seen: Dictionary = {}
		for oid in OPTIONS:
			var p: Dictionary = (f[2] as Callable).call(ev, _ctx(5), oid)
			var keys: Array = []
			for k in ["flash", "glow", "ring", "column", "decal", "drop", "tracer", "pen"]:
				if p.has(k):
					keys.append(k)
			for k in ["sparks", "smoke", "debris"]:
				if not (p.get(k, []) as Array).is_empty():
					keys.append(k)
			if p.has("pen"):
				keys.append(String(p["pen"]["kind"]))
			seen[",".join(keys)] = oid
		assert_eq(seen.size(), 3, "%s: three options made of different pieces" % f[0].id)


func test_event_tuning() -> void:
	var kill: Dictionary = WorldKillBurst.plan(WorldKillBurst.UNIT_KILL, _ctx(2), &"A")
	var crew: Dictionary = WorldKillBurst.plan(WorldKillBurst.CREW_DEATH, _ctx(2), &"A")
	assert_gt(float(crew["flash"]["energy"]), float(kill["flash"]["energy"]), "a crew death is bigger")
	assert_eq(crew["pen_ink"], Palette.PENCIL_THREAT, "our loss is marked in threat red")
	assert_eq(kill["pen_ink"], Palette.PENCIL_PLAN, "a corp unit's kill is our yellow")
	var spawn: Dictionary = WorldSpawnTracer.plan(WorldSpawnTracer.ENEMY_SPAWN, _ctx(2), &"A")
	var snipe: Dictionary = WorldSpawnTracer.plan(WorldSpawnTracer.ENEMY_SNIPE, _ctx(2), &"A")
	assert_false(spawn.has("tracer"), "a spawn fires no tracer")
	assert_true(snipe.has("tracer") and not snipe.has("drop"), "a snipe is a tracer, no drop-in")
	assert_gt(float(snipe["contact"]), 0.0, "the snipe winds up before it hits")
	var lift: Dictionary = PlaceSnap.plan(PlaceSnap.LIFT, _ctx(2), &"A")
	assert_true(WorldFxPlan.pieces(lift) == 0 and not lift.has("pen"), "a lift throws nothing and marks nothing")


func test_headless_gives_no_burst() -> void:
	var world := Node3D.new()
	add_child_autofree(world)
	assert_null(WorldKillBurst.play(WorldKillBurst.UNIT_KILL, _ctx(1), world, null, null), "the end state at once")


func test_skip_completes_and_restores_camera() -> void:
	Motion.force_live = true
	var world := Node3D.new()
	add_child_autofree(world)
	var cam := Camera3D.new()
	world.add_child(cam)
	var host := Control.new()
	add_child_autofree(host)
	var b: WorldFxBurst = WorldKillBurst.play(WorldKillBurst.UNIT_KILL, _ctx(4), world, cam, host, Callable(), 0.1, &"A")
	assert_not_null(b)
	b.seek(float(b.plan["contact"]) + 0.01)
	assert_ne(cam.h_offset, 0.0, "shaking after the contact")
	assert_eq(host.get_child_count(), 1, "the pen lays its mark over the picture")
	watch_signals(b)
	MotionSkip.complete_all(world)
	assert_false(b.motion_running(), "one skip ends it")
	assert_signal_emitted(b, "finished")
	assert_eq(cam.h_offset, 0.0, "the camera is home")
	assert_eq(cam.v_offset, 0.0)


func test_pen_draws_on_twos_then_holds() -> void:
	Motion.force_live = true
	var world := Node3D.new()
	add_child_autofree(world)
	var b: WorldFxBurst = PlaceSnap.play(PlaceSnap.DOCK_WEAPON, _ctx(4), world, null, null, Callable(), 1.0, &"C")
	assert_not_null(b)
	var q: Dictionary = b.plan["pen"]
	var fps: float = float(b.plan["drawn_fps"])
	assert_gt(fps, 0.0)
	b.seek(float(q["t0"]) + 0.2 / fps)
	var u0: float = b.pen_u()
	b.seek(float(q["t0"]) + 0.7 / fps)
	assert_eq(b.pen_u(), u0, "the stroke steps on the drawn frames")
	b.seek(float(q["t0"]) + 1.2 / fps)
	assert_gt(b.pen_u(), u0, "the next drawn frame lays more")
	b.seek(float(q["t0"]) + float(q["len"]) + 0.01)
	assert_eq(b.pen_u(), 1.0, "drawn, it holds")
	b.complete_motion()
