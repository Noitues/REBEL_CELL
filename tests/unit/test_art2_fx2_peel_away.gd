extends GutTest
## FX3-A (ART-FX3) peel_away: the winner is the default; every event is configured and fits its budget and tier caps
## (length, hit-stop, shake, debris) at any speed and when squeezed, plans the same for the same seed, plays nothing
## headless, ends on a skip and draws through its life.
## Family rules: the expiry smears one ghost; nothing is left behind (the sticker at the end is gone).
## FX5-2 (designer notes #30-#37): the peel starts at the top-right corner, the tag is die-cut like a sticker, the fold
## is a clean crease (no torn edge, no streak), the undo is the discard backwards.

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


func test_peel_starts_top_right_with_a_clean_crease() -> void:
	for dir in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2(-1, -1)]:
		assert_eq(FxPeelAway.corner(Vector2(66, 30), dir), Vector2(33, -15), "top-right whichever way it goes")
	assert_false((load("res://scripts/ui/kit/fx/families/fx_peel_away.gd") as Script).get_script_method_list().any(func(m: Dictionary) -> bool: return m["name"] in ["torn_edge", "streak"]), "no torn edge, no streak")
	var sh: PackedVector2Array = FxPeelAway.shape_of(Vector2(66, 30), {})
	assert_gt(sh.size(), 4, "the tag is die-cut, not a rectangle")


func test_undo_is_the_discard_backwards() -> void:
	var dis: Dictionary = FxPeelAway.plan(_ctx(3), &"discard")
	var und: Dictionary = FxPeelAway.plan(_ctx(3), &"undo")
	assert_almost_eq(float(und["total"]), float(dis["total"]), EPS, "same length as the discard")
	assert_true(bool(und["reverse"]))
	assert_false(bool(dis["reverse"]))
	var d: FxEffectData = und["fx"][0]["data"]
	var start: Dictionary = FxPeelAway.flick_pose(d, und, FxPeelAway.clock(und, 0.0), _ctx(3))
	var end: Dictionary = FxPeelAway.flick_pose(d, und, FxPeelAway.clock(und, float(und["total"])), _ctx(3))
	assert_true(Vector2(start["pos"]).distance_to(Vector2(700, 200)) < 1.0, "it comes from where the discard sent it")
	assert_true(Vector2(end["pos"]).distance_to(Vector2(400, 300)) < 1.0, "it lands on its spot")
	assert_almost_eq(float(end["fold"]), 0.0, EPS, "its corner lays down last")


func test_leaves_nothing() -> void:
	var p: Dictionary = FxPeelAway.plan(_ctx(3), &"default")
	var d: FxEffectData = p["fx"][0]["data"]
	var end: Dictionary = FxPeelAway.flick_pose(d, p, float(p["total"]), _ctx(3))
	assert_almost_eq(float(end["alpha"]), 0.0, EPS, "the sticker is gone")
	assert_almost_eq(float(end["leave"]), 1.0, EPS)
	assert_true(Vector2(end["pos"]).distance_to(Vector2(700, 200)) < 1.0, "it ends at its destination")
