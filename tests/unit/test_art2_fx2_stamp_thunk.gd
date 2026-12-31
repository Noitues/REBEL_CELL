extends GutTest
## FX3-A (ART-FX3) stamp_thunk: the winner is the default; every event is configured and fits its budget and tier caps
## (length, hit-stop, shake, debris) at any speed and when squeezed, plans the same for the same seed, plays nothing
## headless, ends on a skip and draws through its life.
## Family rules: the word sits off its frame by a fixed misregistration (never a separate ghost); no rubber block (FX5
## #18); the lift-off (settle) is a frame (33 ms) shorter than FX2; the raid outcome stamps are the corp's holo print.

const Checks := preload("res://tests/helpers/fx3a_family_checks.gd")
const EVENTS: Array[StringName] = [&"default", &"lost", &"held", &"target_acquired", &"cleared", &"site_claimed", &"incoming", &"closed", &"level_up", &"turn", &"tick"]
## FX5 round 1: removed (#19 a flip is a fill, #27 not needed).
const REMOVED: Array[StringName] = [&"taken", &"saved"]
const EPS := 0.0001


func after_each() -> void:
	Motion.force_live = false
	Motion.set_speed(1.0)


func _ctx(seed: int) -> Dictionary:
	return {"seed": seed, "at": Vector2(400, 300), "label": "TAKEN", "poly_color": Palette.CELL_ACID}


func test_events_configured() -> void:
	Checks.configured(self, FxStampThunk, EVENTS)


func test_budget_and_tier_caps() -> void:
	Checks.caps(self, FxStampThunk, EVENTS, _ctx(3))


func test_same_seed_same_show() -> void:
	Checks.seeded(self, FxStampThunk, EVENTS, _ctx(5))


func test_headless_plays_nothing() -> void:
	Checks.headless(self, FxStampThunk, EVENTS, _ctx(1))


func test_skip_completes_and_restores_shake() -> void:
	Checks.skip(self, FxStampThunk, &"default", _ctx(6))


func test_draws_every_frame() -> void:
	await Checks.draws(self, FxStampThunk, EVENTS, _ctx(8))


func test_misregistration_inside_the_print() -> void:
	for s in [1, 2, 3]:
		assert_almost_eq(FxStampThunk.misregistration(s).length(), FxStampThunk.MISREG_PX, EPS)
	assert_ne(FxStampThunk.misregistration(1), FxStampThunk.misregistration(2))


func test_no_block_and_liftoff_short() -> void:
	assert_false(FxStampThunk.new().get_script().get_script_constant_map().has("BLOCK_ALPHA"), "FX5 #18: no rubber block")
	var e: FxEventData = FxStampThunk.event(&"default")
	assert_almost_eq(e.settle_ms, 110.0 - 33.0, 0.5)
	for f in FxStampThunk.plan(_ctx(2), &"default")["fx"]:
		assert_ne(f["kind"], &"st_double", "no permanent ghost")


func test_squeeze_is_deterministic_and_seeded() -> void:
	var d: FxEffectData = FxStampThunk.event(&"lost").effects[1]
	var sz := Vector2(80, 30)
	assert_eq(FxStampThunk.squeeze(d, 0.5, 9, 6, sz), FxStampThunk.squeeze(d, 0.5, 9, 6, sz))
	assert_ne(FxStampThunk.squeeze(d, 0.5, 9, 6, sz), FxStampThunk.squeeze(d, 0.5, 10, 6, sz))
	assert_eq(FxStampThunk.squeeze(d, 0.5, 9, 6, sz).size(), 12, "a speck and a satellite each")


func test_fx5_removed_events_and_corp_holo_outcomes() -> void:
	for ev in REMOVED:
		assert_null(FxStampThunk.event(ev), "FX5: %s is removed" % ev)
	for ev in [&"held", &"target_acquired"]:
		assert_eq(FxStampThunk.event(ev).effects[0].kind, &"st_holo", "FX5 #130 / #131: the corp's holo stamp")
	assert_eq(FxStampThunk.event(&"lost").effects[0].kind, &"st_thunk")


func test_turn_with_a_halo_draws_every_frame() -> void:
	var ctx: Dictionary = _ctx(9)
	ctx["halo"] = Palette.PAPER
	assert_gt(FxStampThunk.HALO_PX, 0.0, "FX5 round 2: the halo sits off the print")
	await Checks.draws(self, FxStampThunk, [&"turn"], ctx)
