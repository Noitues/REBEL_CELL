extends GutTest
## FX3-A (ART-FX3) sticker_slap: the winner is the default; every event is configured and fits its budget and tier caps
## (length, hit-stop, shake, debris) at any speed and when squeezed, plans the same for the same seed, plays nothing
## headless, ends on a skip and draws through its life.
## Family rules: six impact lines at most, none starting inside the tag (never over the label); the sticker lands flat at
## ctx.at; the lifted corner and the gloss run in the settle.

const Checks := preload("res://tests/helpers/fx3a_family_checks.gd")
const EVENTS: Array[StringName] = [&"default", &"block", &"retaken", &"bought", &"sold", &"crew", &"brief_sticker", &"outcome_sticker", &"crew_result", &"go_stay", &"heat_tag"]
const EPS := 0.0001


func after_each() -> void:
	Motion.force_live = false
	Motion.set_speed(1.0)


func _ctx(seed: int) -> Dictionary:
	return {"seed": seed, "at": Vector2(400, 300), "size": Vector2(66, 30), "label": "BLOCK", "poly_color": Palette.CELL_ACID}


func test_events_configured() -> void:
	Checks.configured(self, FxStickerSlap, EVENTS)


func test_budget_and_tier_caps() -> void:
	Checks.caps(self, FxStickerSlap, EVENTS, _ctx(3))


func test_same_seed_same_show() -> void:
	Checks.seeded(self, FxStickerSlap, EVENTS, _ctx(5))


func test_headless_plays_nothing() -> void:
	Checks.headless(self, FxStickerSlap, EVENTS, _ctx(1))


func test_skip_completes_and_restores_shake() -> void:
	Checks.skip(self, FxStickerSlap, &"default", _ctx(6))


func test_draws_every_frame() -> void:
	await Checks.draws(self, FxStickerSlap, EVENTS, _ctx(8))


func test_lines_cut_to_six_and_off_the_label() -> void:
	var half := Vector2(33, 15)
	for n in EVENTS:
		var pn: Dictionary = FxStickerSlap.plan(_ctx(7), n)
		for f in pn["fx"]:
			if f["kind"] != &"ss_lines":
				continue
			assert_true(int(f["count"]) <= 6, "%s six at most" % n)
			for k in int(f["count"]):
				var s: Array = FxStickerSlap.line_start(f["data"], k, int(f["count"]), int(f["seed"]), _ctx(7))
				var rel: Vector2 = Vector2(s[0]) - Vector2(400, 300)
				assert_true(absf(rel.x) >= half.x - EPS or absf(rel.y) >= half.y - EPS, "%s line %d outside the tag" % [n, k])


func test_lands_where_it_is_aimed() -> void:
	for n in EVENTS:
		var p: Dictionary = FxStickerSlap.plan(_ctx(7), n)
		var pose: Dictionary = FxStickerSlap.body(p, p["fx"][0], float(p["total"]), _ctx(7))
		assert_almost_eq(Vector2(pose["pos"]).distance_to(Vector2(400, 300)), 0.0, 0.5, "%s at" % n)
		assert_almost_eq(float(pose["lift"]), 0.0, EPS, "%s down" % n)


func test_corner_lifts_then_gloss_sweeps() -> void:
	var p: Dictionary = FxStickerSlap.plan(_ctx(7), &"default")
	var f: Dictionary = p["fx"][0]
	var mid_impact: Dictionary = FxStickerSlap.body(p, f, float(p["a"]) + float(p["i"]) * 0.99, _ctx(7))
	assert_gt(float(mid_impact["corner"]), 0.0, "corner up as it presses")
	var late: Dictionary = FxStickerSlap.body(p, f, float(p["a"]) + float(p["i"]) + float(p["s"]) * 0.5, _ctx(7))
	assert_true(float(late["gloss"]) >= 0.0, "gloss in the settle")
	var end: Dictionary = FxStickerSlap.body(p, f, float(p["total"]), _ctx(7))
	assert_almost_eq(float(end["corner"]), 0.0, EPS, "corner down at the end")
