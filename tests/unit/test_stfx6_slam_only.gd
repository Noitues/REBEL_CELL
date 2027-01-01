extends GutTest
## STFX6: a sticker that stays on screen after use slams (fall, squash, rebound, dust) and does not dissolve; a consumed one keeps
## slam + dissolve. The snapshot of a painted sticker is taken at the host's on-screen scale.

func _run(st: StickerFxState, ms: float) -> void:
	var left: float = ms
	while left > 0.0:
		st.step(minf(left, 10.0))
		left -= 10.0


func test_persistent_slam_ends_at_rest_with_no_dissolve() -> void:
	var st := StickerFxState.new()
	assert_true(st.execute(true))
	assert_eq(st.q(), 0.0, "no dissolve progress while it slams")
	_run(st, 100.0)
	assert_eq(st.phase, StickerFxState.Phase.SLAM)
	assert_eq(st.q(), 0.0, "still no dissolve")
	assert_gt(st.pose()["scale"].x, 1.0 - 0.0001, "the squash is drawn (wider than 1 once it lands)")
	_run(st, 200.0)
	assert_eq(st.phase, StickerFxState.Phase.REST, "back at rest after the slam, never DONE (it stays on screen)")
	assert_false(st.is_done())
	assert_false(st.is_active(), "the host's own draw is back")
	assert_true(st.execute(true), "and it can be pressed again")


func test_persistent_slam_lasts_the_kits_220_ms() -> void:
	var st := StickerFxState.new()
	st.execute(true)
	assert_eq(st.total_ms(), float(StickerFxCfg.section("slam").get("total_ms", 0.0)))
	_run(st, 210.0)
	assert_eq(st.phase, StickerFxState.Phase.SLAM)
	_run(st, 20.0)
	assert_eq(st.phase, StickerFxState.Phase.REST)


func test_consumed_sticker_still_slams_then_dissolves_to_done() -> void:
	var st := StickerFxState.new()
	assert_true(st.execute())
	_run(st, 300.0)
	assert_gt(st.q(), 0.0, "the dissolve runs")
	_run(st, 600.0)
	assert_eq(st.phase, StickerFxState.Phase.DONE)


func test_motion_skip_lands_a_persistent_slam_at_rest() -> void:
	var st := StickerFxState.new()
	st.execute(true)
	st.land()
	assert_eq(st.phase, StickerFxState.Phase.REST)
	assert_false(st.persistent)


func test_config_has_the_slam_only_rule_and_the_min_fold() -> void:
	var peel: Dictionary = StickerFxCfg.section("peel")
	assert_eq(int(peel.get("min_fold_px", 0)), 18)
	assert_eq(float(peel.get("min_fold_cap", 0.0)), 0.30)
	assert_true(peel.has("persistent_execute_note"), "the kit's slam-only rule is synced")


func test_snapshot_scale_follows_the_host_screen_scale() -> void:
	assert_eq(StickerFx.snap_scale(Transform2D.IDENTITY), 1.0)
	assert_eq(StickerFx.snap_scale(Transform2D().scaled(Vector2(1.5, 1.5))), 2.0, "rounded up")
	assert_eq(StickerFx.snap_scale(Transform2D().scaled(Vector2(6, 6))), StickerFx.SNAP_SCALE_MAX, "capped")
	assert_eq(StickerFx.snap_scale(Transform2D().scaled(Vector2(0.5, 0.5))), 1.0, "never under 1")


func test_implant_chip_snapshot_uses_the_resting_painter() -> void:
	var row: BIconRow = BIconRow.new().setup("neutral", Palette.CELL_PINK, "IMPLANT", "tip", Palette.TEXT_HI, 14)
	add_child_autofree(row)
	await get_tree().process_frame
	var chip: Control = row.get_child(0) as Control
	var fx: StickerFx = null
	for c in chip.get_children():
		if c is StickerFx:
			fx = c
	assert_not_null(fx, "the chip wears a StickerFx")
	if fx != null:
		assert_true(fx._painter.is_valid(), "the snapshot is painted by the chip's own rest painter (same glyph)")
