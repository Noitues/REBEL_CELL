extends GutTest
## FX2-D / FX3-D (ART-FX1): the world-space effect families on the 3D raid city (world_kill_burst, world_spawn_tracer,
## place_snap), finalized (FX3): each holds one option, the critic's winner, as its default, and one row per event.
## Every event fits its budget (the raid tick or the dock's entry plus the event's hit-stop, at any speed, and a
## shorter budget the caller gives) and its tier's caps; nothing outlives the plan; the same seed plans the same,
## another seed differs; the fixes hold (kill: roof light, faint ring, the X held longer; spawn: a corp-colour light
## sight and no pen; place: an acid pen ring closing on the landing); the raid cues read a round record in a fixed
## order with their hit-stop; headless gives no burst; one skip completes a burst and puts the camera back.

const EPS := 0.0001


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
	return {"seed": seed, "at": Vector3(100, 0, 40), "from": Vector3(20, 0, -30), "lot_bu": 36.0, "owner": Palette.CORP_MERIDIAN}


func test_default_is_the_winner_and_every_event_has_a_row() -> void:
	for f in _families():
		var fam: WorldFxFamilyData = f[0]
		assert_not_null(fam)
		assert_true(Motion.has(fam.budget_motion), "%s budget %s" % [fam.id, fam.budget_motion])
		assert_eq(fam.options.size(), 1, "%s: the losing variants are gone" % fam.id)
		assert_eq(fam.option, &"A", "%s: the winner is the default" % fam.id)
		assert_not_null(fam.option_data(), "%s default option" % fam.id)
		assert_eq(fam.event_ids(), f[1], "%s: one row per event, in order" % fam.id)
		for r in fam.rows:
			assert_not_null(FxKit.config().tier(r.tier), "%s %s tier" % [fam.id, r.event])
			assert_has([WorldFxEventData.OWNER_CORP, WorldFxEventData.OWNER_OURS, WorldFxEventData.OWNER_DAMAGE], r.owner)
			assert_has([WorldFxEventData.PEN_PLAN, WorldFxEventData.PEN_ACID, WorldFxEventData.PEN_THREAT, WorldFxEventData.PEN_NONE], r.pen)
			for k in r.off:
				assert_has(WorldFxPlan.PIECES, k, "%s %s off %s" % [fam.id, r.event, k])
		assert_has(WorldFxPlan.PEN_KINDS, fam.option_data().pen_kind)


func test_every_event_holds_its_budget_and_caps() -> void:
	for speed in [1.0, 2.0]:
		Motion.set_speed(speed)
		for f in _families():
			var fam: WorldFxFamilyData = f[0]
			for ev in f[1]:
				var p: Dictionary = (f[2] as Callable).call(ev, _ctx(3))
				var tag: String = "%s %s x%.0f" % [fam.id, ev, speed]
				assert_false(p.is_empty(), tag)
				var tier: FxTierData = FxKit.config().tier(StringName(p["tier"]))
				var budget: float = WorldFxPlan.budget_of(fam, fam.option_data(), ev)
				assert_lte(budget, Motion.seconds(fam.budget_motion) * fam.budget_share + tier.hitstop_cap_ms() / 1000.0 / speed + EPS, tag + " hit-stop capped")
				assert_lte(float(p["end"]), budget + EPS, tag + " in the budget")
				assert_lte(float(p["end"]), tier.length_cap_ms() / 1000.0 + EPS, tag + " in the tier")
				assert_lte(WorldFxPlan.last_t(p), float(p["end"]) + EPS, tag + " nothing outlives it")
				assert_lte(WorldFxPlan.pieces(p), tier.debris_max, tag + " debris")
				if p.has("shake"):
					assert_lte(float(p["shake"]["px"]), tier.shake_cap_px() + EPS, tag + " shake")
	var short: Dictionary = WorldKillBurst.plan(WorldKillBurst.UNIT_KILL, _ctx(3).merged({"budget": 0.2}))
	assert_lte(float(short["end"]), 0.2 + EPS, "a shorter budget the caller gives holds")
	assert_lte(WorldFxPlan.last_t(short), 0.2 + EPS)


func test_same_seed_same_show() -> void:
	for f in _families():
		for ev in f[1]:
			var a: Dictionary = (f[2] as Callable).call(ev, _ctx(11))
			var b: Dictionary = (f[2] as Callable).call(ev, _ctx(11))
			assert_eq(var_to_str(a), var_to_str(b), "%s %s replays" % [f[0].id, ev])
		var ev0: StringName = (f[1] as Array)[0]
		assert_ne(var_to_str((f[2] as Callable).call(ev0, _ctx(11))), var_to_str((f[2] as Callable).call(ev0, _ctx(12))),
			"%s another seed differs" % f[0].id)


func test_kill_burst_fixes() -> void:
	var kill: Dictionary = WorldKillBurst.plan(WorldKillBurst.UNIT_KILL, _ctx(2))
	var crew: Dictionary = WorldKillBurst.plan(WorldKillBurst.CREW_DEATH, _ctx(2))
	assert_true(kill.has("roof"), "a warm light kicks across the roofs")
	assert_lte(float(kill["roof"]["len"]), 0.1, "for a frame or two")
	assert_lt(float(kill["ring"]["alpha"]), 0.5, "C's ring lies faint under the sparks")
	var pen_drawn: float = float(kill["pen"]["t0"]) + float(kill["pen"]["len"])
	assert_gte(float(kill["end"]) - pen_drawn, 0.3, "the X holds about 150 ms longer than FX2's 178 ms")
	assert_eq(kill["owner"], Palette.CORP_MERIDIAN, "a corp kill wears the corp's colour")
	assert_eq(kill["pen_ink"], Palette.PENCIL_PLAN, "and our yellow X")
	assert_gt(float(kill["hitstop"]), 0.0, "a kill asks for a hit-stop")
	assert_gt(float(crew["flash"]["energy"]), float(kill["flash"]["energy"]), "a crew death is bigger")
	assert_eq(crew["owner"], Palette.CELL_PINK, "our loss is damage pink")
	assert_true((kill["debris"] as Array).is_empty(), "a unit kill is sparks, no debris")
	var wall: Dictionary = WorldKillBurst.plan(WorldKillBurst.BARRICADE_BROKEN, _ctx(2))
	assert_false((wall["debris"] as Array).is_empty(), "a broken barricade throws debris")
	assert_false(wall.has("pen"))
	var breach: Dictionary = WorldKillBurst.plan(WorldKillBurst.BREACH, _ctx(2))
	assert_eq(float(breach["ring"]["alpha"]), 1.0, "a breach is a full pink ring")
	assert_eq(float(breach["shake"]["px"]), 4.0, "with a 4 px shake")


func test_spawn_tracer_fixes() -> void:
	var spawn: Dictionary = WorldSpawnTracer.plan(WorldSpawnTracer.ENEMY_SPAWN, _ctx(2))
	var snipe: Dictionary = WorldSpawnTracer.plan(WorldSpawnTracer.ENEMY_SNIPE, _ctx(2))
	assert_true(spawn.has("drop") and not spawn.has("tracer"), "a spawn drops a pod, fires no tracer")
	assert_true(spawn.has("roof") and spawn["owner"] == Palette.CORP_MERIDIAN, "a corp-colour pulse on the roofs")
	assert_true(snipe.has("tracer") and not snipe.has("drop"), "a snipe is a tracer, no pod")
	assert_gt(float(snipe["tracer"]["sight"]), 0.0, "the telegraph is a light sight")
	assert_gt(float(snipe["contact"]), 0.0, "drawn on through a wind-up before the hit")
	assert_true(snipe.has("flash"), "the hit flash lights the target")
	for ev in WorldSpawnTracer.EVENTS:
		assert_false(WorldSpawnTracer.plan(ev, _ctx(2)).has("pen"), "%s: no pen on the enemy's act" % ev)


func test_place_snap_fixes() -> void:
	var dock: Dictionary = PlaceSnap.plan(PlaceSnap.DOCK_WEAPON, _ctx(2))
	assert_eq(StringName(dock["pen"]["kind"]), &"ring", "the hand-drawn ring replaces the tick")
	assert_eq(dock["pen_ink"], Palette.CELL_ACID, "in acid, not the planning yellow")
	assert_almost_eq(float(dock["pen"]["t0"]) + float(dock["pen"]["len"]), float(dock["contact"]), EPS, "it closes on the landing")
	assert_almost_eq(float(dock["flash"]["t0"]), float(dock["contact"]), EPS, "with the down-light")
	assert_lte(float(dock["contact"]), 0.15, "no long wind-up")
	assert_false((dock["smoke"] as Array).is_empty(), "the dust kicks out")
	var lift: Dictionary = PlaceSnap.plan(PlaceSnap.LIFT, _ctx(2))
	assert_true(WorldFxPlan.pieces(lift) == 0 and not lift.has("pen") and not lift.has("drop"), "a lift throws nothing and marks nothing")


func _rev() -> Dictionary:
	return {"round": 2, "frames": [
		{"t": 0, "units": [{"id": 7, "cell": 30, "hp": 5, "st": ""}], "walls": [{"cell": 12, "hp": 4}]},
		{"t": 1, "units": [{"id": 7, "cell": 31, "hp": 3, "st": ""}, {"id": 9, "cell": 40, "hp": 6, "st": ""}],
			"walls": [{"cell": 12, "hp": 2}]},
		{"t": 2, "units": [{"id": 9, "cell": 41, "hp": 6, "st": "S"}], "walls": [{"cell": 12, "hp": 0}]},
	],
	"kills": [{"id": 7, "cell": 31, "tick": 2}], "breaches": [{"id": 3, "tick": 2}],
	"snipes": [{"t": 2, "u": "Marksman #9", "at": "K1+K2"}]}


func test_raid_cues_read_the_round() -> void:
	var c0: Array = WorldFxRaidCues.of_tick(_rev(), 0)
	assert_eq(c0.size(), 1)
	assert_eq(c0[0]["event"], WorldSpawnTracer.ENEMY_SPAWN, "frame 0 spawns what it shows")
	var c1: Array = WorldFxRaidCues.of_tick(_rev(), 1)
	var evs1: Array = c1.map(func(q: Dictionary) -> StringName: return q["event"])
	assert_eq(evs1, [WorldSpawnTracer.BARRICADE_DAMAGE, WorldSpawnTracer.ENEMY_SPAWN, WorldSpawnTracer.HIT_RING])
	var c2: Array = WorldFxRaidCues.of_tick(_rev(), 2)
	var evs2: Array = c2.map(func(q: Dictionary) -> StringName: return q["event"])
	assert_eq(evs2, [WorldKillBurst.BARRICADE_BROKEN, WorldKillBurst.BREACH, WorldKillBurst.UNIT_KILL,
		WorldSpawnTracer.ENEMY_SNIPE, WorldSpawnTracer.UNIT_STATUS])
	var snipe: Dictionary = c2[3]
	assert_eq(int(snipe["from_cell"]), 41, "the shooter's cell")
	assert_eq(snipe["to_cs"], ["K1", "K2"], "the crew it aims at")
	assert_eq(int(c2[1]["cell"]), WorldFxRaidCues.CORE, "a breach plays at the core")
	assert_eq(var_to_str(c2), var_to_str(WorldFxRaidCues.of_tick(_rev(), 2)), "a replay gives the same cues")
	assert_ne(int(c2[0]["seed"]), int(c2[2]["seed"]), "each cue its own seed")
	var hold: float = WorldFxRaidCues.hold_of(c2)
	assert_almost_eq(hold, WorldFxPlan.hitstop_of(WorldKillBurst.config(), WorldKillBurst.config().option_data(), WorldKillBurst.BARRICADE_BROKEN), EPS,
		"the playback holds the longest hit-stop")
	assert_eq(WorldFxRaidCues.hold_of(c1), 0.0, "no kill, no hold")
	assert_eq(WorldFxRaidCues.shooter_id("Marksman #9"), 9)
	assert_eq(WorldFxRaidCues.shooter_id("?"), -1)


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
	var b: WorldFxBurst = WorldKillBurst.play(WorldKillBurst.UNIT_KILL, _ctx(4), world, cam, host, Callable(), 0.1)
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
	var b: WorldFxBurst = PlaceSnap.play(PlaceSnap.DOCK_WEAPON, _ctx(4), world, null, null, Callable(), 1.0)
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
