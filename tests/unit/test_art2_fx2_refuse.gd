extends GutTest
## FX3-A (ART-FX3) refuse: the winner is the default; every event is configured and fits its budget and tier caps
## (length, hit-stop, shake, debris) at any speed and when squeezed, plans the same for the same seed, plays nothing
## headless, ends on a skip and draws through its life.
## Family rules: thin strokes inside the piece's box (the name and number stay legible), two strokes (one for a disabled
## reason), held still once drawn, a hold of about 70 ms, then a wipe.

const Checks := preload("res://tests/helpers/fx3a_family_checks.gd")
const EVENTS: Array[StringName] = [&"default", &"card", &"wedge", &"place", &"price", &"disabled_reason", &"move"]
const EPS := 0.0001


func after_each() -> void:
	Motion.force_live = false
	Motion.set_speed(1.0)


func _ctx(seed: int) -> Dictionary:
	return {"seed": seed, "at": Vector2(400, 300), "poly": PackedVector2Array([Vector2(360, 280), Vector2(440, 280), Vector2(440, 320), Vector2(360, 320)])}


func test_events_configured() -> void:
	Checks.configured(self, FxRefuse, EVENTS)


func test_budget_and_tier_caps() -> void:
	Checks.caps(self, FxRefuse, EVENTS, _ctx(3))


func test_same_seed_same_show() -> void:
	Checks.seeded(self, FxRefuse, EVENTS, _ctx(5))


func test_headless_plays_nothing() -> void:
	Checks.headless(self, FxRefuse, EVENTS, _ctx(1))


func test_skip_completes_and_restores_shake() -> void:
	Checks.skip(self, FxRefuse, &"default", _ctx(6))


func test_draws_every_frame() -> void:
	await Checks.draws(self, FxRefuse, EVENTS, _ctx(8))


func test_strokes_stay_inside_the_box_and_are_thin() -> void:
	var box := Rect2(Vector2(360, 280), Vector2(80, 40))
	for n in EVENTS:
		var d: FxEffectData = FxRefuse.event(n).effects[0]
		assert_true(d.size_px <= 3.0, "%s thin" % n)
		var strokes: Array[PackedVector2Array] = FxRefuse.cross(d, 1.0, 5, _ctx(1)["poly"])
		assert_eq(strokes.size(), int(d.cone_deg), "%s strokes" % n)
		for s in strokes:
			for q in s:
				assert_true(box.grow(FxRefuse.PEN_WOBBLE + 0.5).has_point(q), "%s inside" % n)


func test_held_still_then_wiped() -> void:
	var d: FxEffectData = FxRefuse.event(&"card").effects[0]
	var poly: PackedVector2Array = _ctx(1)["poly"]
	var a: Array[PackedVector2Array] = FxRefuse.cross(d, 0.4, 3, poly)
	var b: Array[PackedVector2Array] = FxRefuse.cross(d, 0.7, 3, poly)
	assert_eq(a, b, "the drawn X does not move during the hold")
	assert_almost_eq((FxRefuse.WIPE_AT - 2.0 * FxRefuse.STROKE_SHARE) * 150.0, 70.0, 2.0, "hold ~70 ms")


func test_one_stroke_for_a_disabled_reason() -> void:
	var d: FxEffectData = FxRefuse.event(&"disabled_reason").effects[0]
	assert_eq(FxRefuse.cross(d, 1.0, 3, _ctx(1)["poly"]).size(), 1)


func test_fx5_x_covers_a_box_and_centres_on_a_wedge() -> void:
	var box: PackedVector2Array = _ctx(1)["poly"]
	var b: Rect2 = FxRefuse.x_box(box)
	var whole: Rect2 = Rect2(box[0], Vector2.ZERO).expand(box[2])
	assert_true(b.size.x >= whole.size.x * 0.85 and b.size.y >= whole.size.y * 0.85, "FX5 #39: the X covers the sticker")
	assert_null(FxRefuse.event(&"nothing_picked"), "FX5 #43: removed")
	# a wedge-like piece: the X sits on its middle (ctx.at), inside it
	var c := Vector2(640, 280)
	var wedge := PackedVector2Array()
	for a in [-15.0, 15.0]:
		wedge.append(c + Vector2.from_angle(deg_to_rad(-90.0 + a)) * 80.0)
	for a in [15.0, -15.0]:
		wedge.append(c + Vector2.from_angle(deg_to_rad(-90.0 + a)) * 222.0)
	var at: Vector2 = c + Vector2(0, -151)
	var wb: Rect2 = FxRefuse.x_box(wedge, at)
	assert_almost_eq(wb.get_center().distance_to(at), 0.0, 0.01, "FX5 #40: centred on the wedge")
	assert_gt(wb.size.x, 20.0)
