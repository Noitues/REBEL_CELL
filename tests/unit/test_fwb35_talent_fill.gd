extends GutTest
## FWB35 (art NF14): talent wheel segments filled with the zoomed perk art. Every wheel talent has fill data or is listed here, the
## art's segment polygon is the wheel's own, the fit maps the anchor to the focus, and the config's variant switch changes the transform.

## Wheel talents with no fill data (the art lists 15; these keep their icon square).
const NO_FILL: Array[String] = [
	"AP", "BANK", "COMBO", "CQB", "CT_CQB", "CT_HAGGLE",
	"CT_OVERSEER", "CT_RANGEFINDER", "CT_SHRAPNEL", "CT_STATIC", "CT_SWARMTAC", "CT_VETHANDS",
	"CT_W_DEADSHOT", "CT_W_FOREMAN", "CT_W_GHOST", "CT_W_WRECK", "DMG", "EXEC",
	"FORT", "HAGGLE", "HEAD", "HOLSTER", "LEARN", "MENDER",
	"OVERRIDE", "OVERSEER", "PACK", "PIERCE", "QUICK", "RANGEFINDER",
	"REACH", "RESON", "SCOPE", "SHOT", "SHRAPNEL", "SIGNAL",
	"SKEET", "STAR", "STATIC", "SWARMTAC", "TANK", "TRAINER",
	"VETHANDS", "W_ACID", "W_DEADSHOT", "W_EDGE", "W_FOREMAN", "W_FUSE",
	"W_GHOST", "W_PATCH", "W_RELAY", "W_RIG", "W_SANDBAG", "W_SPIKE",
	"W_TILL", "W_TRACER", "W_TRIGGER", "W_WRECK",
]


func test_every_wheel_talent_has_fill_or_is_listed() -> void:
	var missing: Array[String] = []
	for id in TalentWheel2.cfg().w2_talents:
		if not TalentFillArt.has(String(id)) and not NO_FILL.has(String(id)):
			missing.append(String(id))
	IdSort.sort_ids(missing)
	assert_eq(missing, [], "wheel talents without fill data (add art or list them)")
	for id in NO_FILL:
		assert_false(TalentFillArt.has(id), "%s now has fill data: drop it from NO_FILL" % id)
	for t in TalentFillArt.talents():
		assert_not_null(TalentFillArt.texture(t), "png for %s" % t)


func test_clip_polygon_is_the_segment_polygon() -> void:
	var k: float = 1.2
	var c := Vector2(300.0, 300.0)
	for w2 in [true, false]:
		for cell in range(-1, 9):
			var shape: PackedVector2Array = TalentWheelGeom.shape(c, k, cell, w2)
			var art: PackedVector2Array = TalentFillArt.poly_px(w2, TalentFillArt.location_id(cell))
			assert_gt(art.size(), 2, "art polygon of cell %d" % cell)
			# every vertex of the art polygon lies on the wheel's polygon (within 1.5 ref px)
			for p in art:
				var best: float = INF
				for q in shape:
					best = minf(best, (q - c).distance_to(p * k))
				assert_lt(best, 1.5 * k + 1.0, "art vertex of cell %d (w2 %s) on the segment polygon" % [cell, w2])


func test_fit_puts_the_focus_at_the_anchor() -> void:
	var f: Dictionary = TalentFillArt.fit("AFTER", true, "r0_0", "fit_b")
	assert_false(f.is_empty())
	var tex := Vector2(1536.0, 1536.0)
	var c := Vector2(100.0, 50.0)
	var k: float = 1.5
	var a: Array = f["anchor_px"]
	var u: Array = f["centre_uv"]
	var uv: Vector2 = TalentFillArt.uv_of(c + Vector2(float(a[0]), float(a[1])) * k, c, k, f, tex)
	var want: Vector2 = (tex * 0.5 + Vector2(float(u[0]), float(u[1])) * TalentFillArt.PPU) / tex
	assert_almost_eq(uv.x, want.x, 0.0001)
	assert_almost_eq(uv.y, want.y, 0.0001)


func test_variant_switch_changes_the_transform() -> void:
	var b: Dictionary = TalentFillArt.fit("AFTER", true, "r0_0", "fit_b")
	var a: Dictionary = TalentFillArt.fit("AFTER", true, "r0_0", "fit")
	assert_false(a.is_empty())
	assert_ne(float(a["scale"]), float(b["scale"]))
	assert_true(TalentFillArt.fit("AFTER", true, "r0_0", "").is_empty(), "variant off: no fill")
	assert_true(TalentFillArt.fit("NOPE", true, "r0_0", "fit_b").is_empty(), "no data: today's look")
	var p := Vector2(150.0, 120.0)
	var tex := Vector2(1536.0, 1536.0)
	assert_ne(TalentFillArt.uv_of(p, Vector2.ZERO, 1.0, a, tex), TalentFillArt.uv_of(p, Vector2.ZERO, 1.0, b, tex))
	assert_eq(BTalentWheelConfigData.shipped().talent_fill_variant, "fit_b", "default variant is the designer's B")
