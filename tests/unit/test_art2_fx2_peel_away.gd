extends GutTest
## FX3-A (ART-FX3) peel_away: the winner is the default; every event is configured and fits its budget and tier caps
## (length, hit-stop, shake, debris) at any speed and when squeezed, plans the same for the same seed, plays nothing
## headless, ends on a skip and draws through its life.
## Family rules: the expiry smears one ghost; the torn fold edge is seeded; the streak holds the trajectory to the last frame;
## nothing is left behind (the sticker at the end is gone).

const Checks := preload("res://tests/helpers/fx3a_family_checks.gd")
const EVENTS: Array[StringName] = [&"default", &"discard", &"expiry", &"undo", &"toast_out", &"overlay_close", &"sell_tear_out", &"reward_skip"]
const EPS := 0.0001


func after_each() -> void:
	Motion.force_live = false
	Motion.set_speed(1.0)


func _ctx(seed: int) -> Dictionary:
	return {"seed": seed, "at": Vector2(400, 300), "size": Vector2(66, 30), "to": Vector2(700, 200), "label": "GUARD", "poly_color": Palette.CELL_ACID}


func test_events_configured() -> void:
	Checks.configured(self, FxPeelAway, EVENTS)


func test_budget_and_tier_caps() -> void:
	Checks.caps(self, FxPeelAway, EVENTS, _ctx(3))


func test_same_seed_same_show() -> void:
	Checks.seeded(self, FxPeelAway, EVENTS, _ctx(5))


func test_headless_plays_nothing() -> void:
	Checks.headless(self, FxPeelAway, EVENTS, _ctx(1))


func test_skip_completes_and_restores_shake() -> void:
	Checks.skip(self, FxPeelAway, &"default", _ctx(6))


func test_draws_every_frame() -> void:
	await Checks.draws(self, FxPeelAway, EVENTS, _ctx(8))


func test_expiry_has_one_ghost() -> void:
	var p: Dictionary = FxPeelAway.plan(_ctx(2), &"expiry")
	assert_eq(int(p["fx"][0]["count"]), 1)
	assert_eq(int(FxPeelAway.plan(_ctx(2), &"default")["fx"][0]["count"]), 2)
	var c: Dictionary = _ctx(2)
	c["budget"] = 0.2
	assert_true(float(FxPeelAway.plan(c, &"expiry")["end"]) <= 0.2 + EPS)


func test_torn_edge_seeded_with_fibres() -> void:
	var a: Array = FxPeelAway.torn_edge(Vector2(66, 30), Vector2(20, -5), Vector2(0.7, -0.7), 4)
	var b: Array = FxPeelAway.torn_edge(Vector2(66, 30), Vector2(20, -5), Vector2(0.7, -0.7), 4)
	assert_eq(a, b)
	assert_ne(a, FxPeelAway.torn_edge(Vector2(66, 30), Vector2(20, -5), Vector2(0.7, -0.7), 5))
	assert_eq((a[0] as PackedVector2Array).size(), FxPeelAway.TEETH + 1)


func test_leaves_nothing_and_holds_the_trajectory() -> void:
	var p: Dictionary = FxPeelAway.plan(_ctx(3), &"default")
	var d: FxEffectData = p["fx"][0]["data"]
	var end: Dictionary = FxPeelAway.flick_pose(d, p, float(p["total"]), _ctx(3))
	assert_almost_eq(float(end["alpha"]), 0.0, EPS, "the sticker is gone")
	assert_almost_eq(float(end["leave"]), 1.0, EPS)
	assert_true(Vector2(end["pos"]).distance_to(Vector2(700, 200)) < 1.0, "it ends at its destination")
	assert_gt(FxPeelAway.streak(Vector2(400, 300), Vector2(700, 200)).size(), 3, "the streak is drawn")
