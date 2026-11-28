extends GutTest
## FX3-A (ART-FX3) stamp_thunk: the winner is the default; every event is configured and fits its budget and tier caps
## (length, hit-stop, shake, debris) at any speed and when squeezed, plans the same for the same seed, plays nothing
## headless, ends on a skip and draws through its life.
## Family rules: the word sits off its frame by a fixed misregistration (never a separate ghost); the block is faint; the
## lift-off (settle) is a frame (33 ms) shorter than FX2.

const Checks := preload("res://tests/helpers/fx3a_family_checks.gd")
const EVENTS: Array[StringName] = [&"default", &"taken", &"lost", &"held", &"target_acquired", &"cleared", &"site_claimed", &"incoming", &"closed", &"saved", &"level_up", &"turn"]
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


func test_block_is_faint_and_liftoff_short() -> void:
	assert_true(FxStampThunk.BLOCK_ALPHA <= 0.4)
	assert_true(FxStampThunk.BLOCK_MARGIN <= 0.06)
	var e: FxEventData = FxStampThunk.lang().event(&"stamp_thunk_default")
	assert_almost_eq(e.settle_ms, 110.0 - 33.0, 0.5)
	for f in FxStampThunk.plan(_ctx(2), &"default")["fx"]:
		assert_ne(f["kind"], &"st_double", "no permanent ghost")


func test_squeeze_is_deterministic_and_seeded() -> void:
	var d: FxEffectData = FxStampThunk.lang().event(&"stamp_thunk_taken").effects[1]
	var sz := Vector2(80, 30)
	assert_eq(FxStampThunk.squeeze(d, 0.5, 9, 6, sz), FxStampThunk.squeeze(d, 0.5, 9, 6, sz))
	assert_ne(FxStampThunk.squeeze(d, 0.5, 9, 6, sz), FxStampThunk.squeeze(d, 0.5, 10, 6, sz))
	assert_eq(FxStampThunk.squeeze(d, 0.5, 9, 6, sz).size(), 12, "a speck and a satellite each")
