extends GutTest
## STFX1 (art NF43, standing rule): the sticker state machine (hover peel corner rule, select lift, execute slam + dissolve, disabled),
## the shard layout (deterministic per sticker), the multi-piece body, MotionSkip's end state, and no outline anywhere in the kit.

const KIT_FILES: Array[String] = [
	"res://scripts/ui/kit/sticker_fx/sticker_fx.gd", "res://scripts/ui/kit/sticker_fx/sticker_fx_state.gd",
	"res://scripts/ui/kit/sticker_fx/sticker_bits.gd", "res://scripts/ui/kit/sticker_fx/sticker_peel_bake.gd",
	"res://shaders/ui/sticker_peel.gdshader", "res://shaders/ui/sticker_dissolve.gdshader",
]


func _card(w: int = 288, h: int = 288) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	img.fill_rect(Rect2i(10, 10, w - 20, h - 20), Color(0.8, 0.3, 0.2, 1.0))
	return img


func _run(st: StickerFxState, ms: float) -> void:
	var left: float = ms
	while left > 0.0:
		st.step(minf(left, 10.0))
		left -= 10.0


# --- hover: the corner rule -------------------------------------------------------------------------------------------

func test_corner_latches_on_enter_by_half_and_never_bottom() -> void:
	var st := StickerFxState.new()
	st.hover_enter(0.8)
	assert_eq(st.corner, StickerFxState.CORNER_TR, "right half: top-right")
	st.hover_exit()
	st.hover_enter(0.2)
	assert_eq(st.corner, StickerFxState.CORNER_TL, "left half: top-left")
	assert_true(st.corner == -1.0 or st.corner == 1.0, "only the two top corners exist")


func test_corner_is_latched_until_exit_and_focus_is_top_right() -> void:
	var st := StickerFxState.new()
	st.hover_enter(0.1)
	st.hover_enter(0.9)   # a move inside does not re-latch
	assert_eq(st.corner, StickerFxState.CORNER_TL)
	var k := StickerFxState.new()
	k.focus_enter()
	assert_eq(k.corner, StickerFxState.CORNER_TR, "keyboard focus: top-right")


func test_peel_times_150_in_120_back() -> void:
	var st := StickerFxState.new()
	st.hover_enter(0.9)
	_run(st, 150.0)
	assert_almost_eq(st.peel, 1.0, 0.001, "full peel after 150 ms")
	st.hover_exit()
	_run(st, 60.0)
	assert_between(st.peel, 0.01, 0.99, "halfway back")
	_run(st, 60.0)
	assert_almost_eq(st.peel, 0.0, 0.001, "flat after 120 ms")


# --- select / drag: lift ----------------------------------------------------------------------------------------------

func test_lift_scale_tilt_and_drag_peel() -> void:
	var st := StickerFxState.new()
	st.hover_enter(0.9)
	_run(st, 150.0)
	st.set_lifted(true)
	_run(st, 200.0)
	var pose: Dictionary = st.pose()
	assert_almost_eq((pose["scale"] as Vector2).x, 1.06, 0.001)
	assert_almost_eq(float(pose["tilt_deg"]), -2.2, 0.001)
	assert_almost_eq((pose["offset"] as Vector2).y, -6.0, 0.001)
	assert_almost_eq(st.peel, 0.12, 0.001, "the corner keeps breathing at the drag value")
	st.set_lifted(false)
	_run(st, 140.0)
	assert_almost_eq(st.lift_k, 0.0, 0.001)


func test_disabled_never_lifts_or_peels() -> void:
	var st := StickerFxState.new()
	st.set_disabled(true)
	st.hover_enter(0.9)
	st.set_lifted(true)
	_run(st, 300.0)
	assert_false(st.lifted)
	assert_almost_eq(st.peel, 0.0, 0.0001)
	assert_almost_eq(st.lift_k, 0.0, 0.0001)
	assert_false(st.execute(), "a disabled sticker does not execute")


# --- execute: slam + dissolve -----------------------------------------------------------------------------------------

func test_execute_slams_then_dissolves_in_650() -> void:
	var st := StickerFxState.new()
	st.set_lifted(true)
	_run(st, 200.0)
	assert_true(st.execute())
	_run(st, 80.0)
	assert_eq(st.q(), 0.0, "the dissolve has not started at 80 ms")
	_run(st, 100.0)   # 180 ms
	assert_gt(st.q(), 0.0, "the dissolve starts 130 ms in")
	assert_lt(st.q(), 0.2)
	_run(st, 100.0)   # 280 ms: the slam (220 ms) is over
	assert_eq((st.pose()["scale"] as Vector2), Vector2.ONE, "slam is over at 220 ms")
	_run(st, 400.0)
	assert_eq(st.phase, StickerFxState.Phase.DONE)
	assert_almost_eq(st.q(), 1.0, 0.0001)


func test_slam_squash_numbers() -> void:
	var st := StickerFxState.new()
	assert_true(st.execute())
	_run(st, 160.0)
	var sc: Vector2 = st.pose()["scale"] as Vector2
	assert_almost_eq(sc.x, 1.08, 0.01)
	assert_almost_eq(sc.y, 0.9, 0.01)
	assert_eq(st.dust(Vector2(100, 100)).size(), 9, "nine dust puffs")


func test_a_refused_drop_returns_and_does_not_dissolve() -> void:
	var st := StickerFxState.new()
	st.set_lifted(true)
	_run(st, 200.0)
	st.refuse()
	_run(st, 200.0)
	assert_eq(st.phase, StickerFxState.Phase.REST)
	assert_eq(st.q(), 0.0)
	assert_almost_eq(st.lift_k, 0.0, 0.001)


func test_motion_skip_lands_the_end_state() -> void:
	var st := StickerFxState.new()
	st.execute()
	_run(st, 30.0)
	st.land()
	assert_eq(st.phase, StickerFxState.Phase.DONE)
	assert_almost_eq(st.q(), 1.0, 0.0001)
	assert_false(st.is_animating())


func test_reduce_motion_is_a_fade() -> void:
	var st := StickerFxState.new()
	st.reduce_motion = true
	st.hover_enter(0.9)
	assert_almost_eq(st.peel, 0.5, 0.001, "reduce motion: the peel at 0.5, snapped")
	st.hover_exit()
	st.set_lifted(true)
	assert_eq(float(st.pose()["tilt_deg"]), 0.0, "scale only, no tilt")
	st.execute()
	assert_almost_eq(st.total_ms(), 120.0, 0.001)
	assert_eq(st.dust(Vector2(100, 100)).size(), 0, "no dust")


# --- shards, body -----------------------------------------------------------------------------------------------------

func test_hash_matches_the_kit_formula() -> void:
	var v: float = sin(3.0 * 12.9898 + 5.0 * 78.233) * 43758.5453
	assert_almost_eq(StickerFxCfg.hash_ik(3, 5), v - floorf(v), 0.000001)
	for i in 50:
		var h: float = StickerFxCfg.hash_ik(i, 3)
		assert_true(h >= 0.0 and h < 1.0)


func test_shard_layout_is_deterministic_and_within_budget() -> void:
	var a: Dictionary = StickerBits.bake_data(_card())
	var b: Dictionary = StickerBits.bake_data(_card())
	assert_eq(StickerBits.layout_hash(_card()), StickerBits.layout_hash(_card()), "the same sticker bakes the same shards")
	assert_eq(a["verts"], b["verts"])
	assert_gt(int(a["count"]), 100)
	assert_lte(int(a["count"]), 300, "<= 300 bits per sticker")
	assert_ne(StickerBits.layout_hash(_card()), StickerBits.layout_hash(_card(200, 288)), "another sticker, another layout")


func test_transparent_triangles_are_culled() -> void:
	var empty := Image.create(288, 288, false, Image.FORMAT_RGBA8)
	assert_eq(int(StickerBits.bake_data(empty)["count"]), 0)
	var half := Image.create(288, 288, false, Image.FORMAT_RGBA8)
	half.fill(Color(0, 0, 0, 0))
	half.fill_rect(Rect2i(0, 0, 144, 288), Color.WHITE)
	assert_lt(int(StickerBits.bake_data(half)["count"]), int(StickerBits.bake_data(_card())["count"]))


func test_multi_piece_sticker_peels_as_one_body() -> void:
	var img := Image.create(200, 100, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	img.fill_rect(Rect2i(0, 0, 160, 100), Color.WHITE)          # the body
	img.fill_rect(Rect2i(170, 40, 8, 8), Color.WHITE)           # a chip beyond the body bbox: stays
	var info: Dictionary = StickerPeelBake.analyze(img, StickerFxState.CORNER_TR)
	assert_eq((info["body"] as Array).size(), 1, "one body piece")
	assert_almost_eq(float(info["piece_min"]), 100.0, 6.0, "sized to the body bbox, not the whole rect")
	var anchor: Vector2 = info["anchor"] as Vector2
	assert_gt(anchor.x, 140.0, "the anchor is on the top-right of the body")
	assert_lt(anchor.y, 12.0)
	var stays: int = 0
	for k: Variant in (info["ride"] as Dictionary):
		if float((info["ride"] as Dictionary)[k]) >= StickerPeelBake.STAY_T:
			stays += 1
	assert_eq(stays, 1, "the chip beyond the body does not peel alone")


func test_small_bit_inside_the_body_rides_whole() -> void:
	var img := Image.create(200, 100, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	img.fill_rect(Rect2i(0, 0, 200, 100), Color.WHITE)
	img.fill_rect(Rect2i(90, 30, 40, 40), Color(0, 0, 0, 0))    # a hole ...
	img.fill_rect(Rect2i(100, 40, 8, 8), Color.WHITE)           # ... with a bit floating in it
	var info: Dictionary = StickerPeelBake.analyze(img, StickerFxState.CORNER_TR)
	var rides: int = 0
	for k: Variant in (info["ride"] as Dictionary):
		var t: float = float((info["ride"] as Dictionary)[k])
		if t >= 0.0 and t < StickerPeelBake.STAY_T:
			rides += 1
	assert_eq(rides, 1, "the bit inside the body bbox rides with it")


func test_grid_quad_is_at_least_32_and_ordered_from_the_fold() -> void:
	var img: Image = _card()
	var info: Dictionary = StickerPeelBake.analyze(img, StickerFxState.CORNER_TR)
	var mesh: ArrayMesh = StickerPeelBake.grid_mesh(img, StickerFxState.CORNER_TR, Vector2(288, 288), info)
	assert_gte(StickerPeelBake.GRID, 32)
	var arr: Array = mesh.surface_get_arrays(0)
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	assert_eq(idx.size(), StickerPeelBake.GRID * StickerPeelBake.GRID * 6)
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var d: Vector2 = StickerPeelBake.fold_dir(StickerFxState.CORNER_TR)
	var first: float = (uv[idx[0]] * 288.0 - (info["anchor"] as Vector2)).dot(d)
	var last: float = (uv[idx[idx.size() - 1]] * 288.0 - (info["anchor"] as Vector2)).dot(d)
	assert_gt(first, last, "the far cells are painted first, the corner's last")


# --- no outline -------------------------------------------------------------------------------------------------------

func test_no_outline_in_the_kit() -> void:
	for p in KIT_FILES:
		var txt: String = FileAccess.get_file_as_string(p)
		for bad in ["draw_polyline", "draw_arc", "draw_style_box", "border_color", "StickerCorner", "HOVER_CURL", "CELL_ACID"]:
			assert_false(txt.contains(bad), "%s has no %s" % [p, bad])


## A picked card is made and lifted before its row takes it in.
func test_lifted_before_it_is_in_the_tree_it_shows_once_it_is() -> void:
	var host := Control.new()
	host.size = Vector2(96, 96)
	var fx := StickerFx.attach(host)
	fx.set_texture(ImageTexture.create_from_image(_card(96, 96)), Rect2(Vector2.ZERO, host.size))
	fx.set_lifted(true)
	add_child_autofree(host)
	assert_true(fx.visible)
	assert_almost_eq(fx._stage.position, host.size * 0.5 + (fx.state.pose()["offset"] as Vector2), Vector2.ONE * 0.5, "it lies where the card is")
