extends GutTest
## FX5-2 (designer reel notes round 1): code bits are glyphs in the owner's colour; a wedge we take fills like rising
## water whose line is bits; a corp take sweeps in from the rim with corp-colour bits and leaves the corp's own colour;
## a counter throws bits, not a puff; HUD changes drop a "+N" sticker on that HUD item that dissolves into bits.

const EPS := 0.0001
## A wedge round a hub at (400, 400): inner radius 60, outer 160, 30 degrees wide, pointing up.
const HUB := Vector2(400, 400)


func after_each() -> void:
	Motion.force_live = false
	Motion.set_speed(1.0)


func _wedge() -> PackedVector2Array:
	var out := PackedVector2Array()
	var a0: float = -PI * 0.5 - deg_to_rad(15.0)
	var a1: float = -PI * 0.5 + deg_to_rad(15.0)
	for k in 7:
		out.append(HUB + Vector2.from_angle(lerpf(a0, a1, k / 6.0)) * 160.0)
	for k in 7:
		out.append(HUB + Vector2.from_angle(lerpf(a1, a0, k / 6.0)) * 60.0)
	return out


func _area(polys: Array) -> float:
	var a: float = 0.0
	for poly in polys:
		var pp: PackedVector2Array = poly
		var s: float = 0.0
		for k in pp.size():
			s += pp[k].cross(pp[(k + 1) % pp.size()])
		a += absf(s) * 0.5
	return a


func _take_ctx() -> Dictionary:
	return {"seed": 4, "poly": _wedge(), "hub": HUB, "ink": Palette.CELL_ACID}


func test_take_us_rises_like_water_until_the_wedge_is_full() -> void:
	var ctx: Dictionary = _take_ctx()
	var p: Dictionary = FxFamCodeBits.plan(&"take_us", ctx)
	assert_false(p.is_empty())
	var poly: PackedVector2Array = ctx["poly"]
	var full: float = _area([poly])
	var last: float = -1.0
	for k in 11:
		var lv: float = FxFamCodeBits.level_of(poly, HUB, k / 10.0)
		assert_true(lv >= last - EPS, "the level never drops")
		last = lv
	assert_almost_eq(_area(FxFamCodeBits.water_poly(poly, HUB, FxFamCodeBits.level_of(poly, HUB, 0.3))) / full, 0.5, 0.45,
		"part full on the way")
	assert_lt(_area(FxFamCodeBits.water_poly(poly, HUB, FxFamCodeBits.level_of(poly, HUB, 0.3))), full * 0.95)
	assert_almost_eq(_area(FxFamCodeBits.water_poly(poly, HUB, FxFamCodeBits.level_of(poly, HUB, FxFamCodeBits.W_RISE))),
		full, full * 0.02, "full at the brim")
	# the water line is bits in the owner's colour, inside the wedge, near the level
	var f: Dictionary = FxFamPrims.fx_of(p, &"bits_water")
	assert_false(f.is_empty(), "take_us is the water")
	var t: float = float(f["t0"]) + float(f["dur"]) * 0.4
	var u: float = FxFamPrims.smooth(p, f, t)
	var lv2: float = FxFamCodeBits.level_of(poly, HUB, u)
	var glyphs: int = 0
	var floating: int = 0
	for pr in FxFamCodeBits.frame(p, t, ctx):
		assert_false(pr["k"] in [&"rect", &"circle"], "no boxes or circles")
		if pr["k"] == &"text":
			glyphs += 1
			assert_true(Color(Color(pr["c"]), 1.0).is_equal_approx(Palette.CELL_ACID), "owner's colour")
			assert_true(Geometry2D.is_point_in_polygon(pr["at"], FxFamPrims.inflate(poly, 3.0)), "inside the wedge")
			var above: float = Vector2(pr["at"]).distance_to(HUB) - lv2
			assert_gt(above, -40.0, "never far under the surface")
			assert_lt(above, 120.0, "within the floating rows")
			if above > 14.0:
				floating += 1
	assert_gt(glyphs, 3, "a line of bits")
	assert_gt(floating, 1, "FX5 round 2: bits float and rise above the surface")


func test_dissolve_is_a_public_bits_event() -> void:
	var ctx: Dictionary = {"seed": 2, "at": HUB, "size": Vector2(90, 40), "to": HUB, "label": "SEND IT"}
	var p: Dictionary = FxFamCodeBits.plan(&"dissolve", ctx)
	assert_false(p.is_empty())
	var mid: Array = FxFamCodeBits.frame(p, float(p["total"]) * 0.5, ctx)
	assert_false(mid.is_empty(), "bits mid-way")
	for pr in mid:
		assert_eq(pr["k"], &"text", "glyphs only")
	var host := Control.new()
	add_child_autofree(host)
	assert_null(FxFamCodeBits.play(&"dissolve", ctx, host), "headless: the end state at once")


func test_corp_take_rides_bits_in_from_the_rim_and_settles_on_the_corp_colour() -> void:
	var e: FxEventData = HoloGlitch.config().event_for(&"take_corp")
	assert_not_null(FxFamilyData.part(e, &"holo_bits"), "take_corp carries corp bits")
	var ctx: Dictionary = {"seed": 3, "poly": _wedge(), "from": HUB + Vector2(0, -200), "poly_color": Color(0.18, 0.21, 0.25)}
	var poly: PackedVector2Array = ctx["poly"]
	assert_gt(HoloGlitch.reach_dir(ctx, poly, 3).y, 0.5, "from the rim toward the hub (down the wedge)")
	var p: Dictionary = HoloGlitch.plan(&"take_corp", ctx)
	var d: FxEffectData = FxFamilyData.part(e, &"holo_scan")
	assert_almost_eq(HoloGlitch.settle_of(d, p, float(p["total"])), 1.0, EPS, "settled on the corp's own colour")
	assert_almost_eq(HoloGlitch.settle_of(d, p, 0.0), 0.0, EPS)


func test_counter_throws_bits_not_specks() -> void:
	var ctx: Dictionary = {"seed": 5, "at": HUB, "from_text": "12", "to_text": "9", "delta": "-3"}
	var p: Dictionary = FxFamNumberPop.plan(&"counter", ctx)
	var t: float = float(p["a"]) + (float(p["end"]) - float(p["a"])) * 0.3
	var bits: int = 0
	for pr in FxFamNumberPop.frame(p, t, ctx):
		if bool(pr["debris"]):
			assert_eq(pr["k"], &"text", "debris are bits")
			bits += 1
	assert_gt(bits, 0, "bits fly")


func test_hud_sticker_drops_then_dissolves_into_the_item() -> void:
	var r := Rect2(Vector2(500, 10), Vector2(100, 44))
	var ctx: Dictionary = FxFamNumberPop.sticker_ctx(r, "+12", 6)
	assert_true(r.grow(10.0).has_point(ctx["at"]), "the sticker sits on the item")
	assert_eq(ctx["to"], r.get_center(), "its bits sink into the item")
	assert_eq(ctx["label"], "+12")
	for ev in FxFamNumberPop.HUD_EVENTS:
		var p: Dictionary = FxFamNumberPop.plan(ev, ctx)
		assert_false(p.is_empty(), "%s plans" % ev)
		assert_false(FxFamPrims.fx_of(p, &"np_hud").is_empty(), "%s drops a sticker" % ev)
		var bits: Dictionary = FxFamPrims.fx_of(p, &"bits_sink")
		assert_false(bits.is_empty(), "%s dissolves into bits" % ev)
		assert_true(float(bits["t0"]) >= float(p["a"]) - EPS, "%s: the bits start after it lands" % ev)
		# a hard stop: at the contact it is at its own size and stays there
		assert_almost_eq(float(FxFamNumberPop.hud_pose(p, float(p["a"]))["sc"]), 1.0, EPS, "%s lands at size" % ev)
		assert_almost_eq(float(FxFamNumberPop.hud_pose(p, float(p["a"]) + 0.05)["sc"]), 1.0, EPS, "%s no bounce" % ev)
		assert_gt(float(FxFamNumberPop.hud_pose(p, 0.0)["sc"]), 1.2, "%s drops from big" % ev)
		var t: float = float(bits["t0"]) + float(bits["dur"]) * 0.6
		var glyphs: int = 0
		for pr in FxFamNumberPop.frame(p, t, ctx):
			if pr["k"] == &"text":
				glyphs += 1
		assert_gt(glyphs, 0, "%s: bits mid-dissolve" % ev)


func test_hud_place_finds_the_item_on_screen() -> void:
	var host := Control.new()
	host.position = Vector2(20, 30)
	add_child_autofree(host)
	assert_true(FxFamNumberPop.hud_place(host, &"credits").is_empty(), "no HUD: nothing")
	var bar := HudBar.new()
	bar.size = Vector2(1280, 56)
	add_child_autofree(bar)
	bar.set_stats([["CREDITS", "120", "", "", "banked"], ["CREW", "1", "/6", "", "crew"]])
	await get_tree().process_frame
	await get_tree().process_frame
	var pl: Dictionary = FxFamNumberPop.hud_place(host, &"credits")
	assert_false(pl.is_empty(), "the credits tag is found")
	if pl.is_empty():
		return
	var rects: Array[Rect2] = bar.stats.tag_rects()
	var g: Vector2 = bar.stats.get_global_transform_with_canvas() * rects[0].get_center()
	assert_almost_eq(Vector2(pl["at"]), g - host.position, Vector2(1, 1), "in the host's own space")
	assert_false(FxFamNumberPop.hud_ctx(host, &"credits", "+12", 1).is_empty())
	assert_true(FxFamNumberPop.hud_place(host, &"nothing_here").is_empty())
