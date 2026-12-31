extends GutTest
## The HQ integrity platter (designer 2026-11-17, HQ "Disk Map", concept alt_A2_int_c): one wedge per point of max
## integrity, the first `integrity` intact, the next REPAIR wedge marked only while the platter is not whole, no word
## of the old damage name anywhere it shows or is built from, its look loads, and the same inputs draw the same platter.

const VIEW := Vector2(480, 480)
const SOURCES: Array[String] = [
	"res://scripts/ui/b_hq/hq_platter.gd",
	"res://scripts/ui/b_hq/hq_platter_look.gd",
	"res://shaders/b_hq/hq_platter.gdshader",
	"res://content/config/hq_platter_look.tres",
]


func _platter(hp: int, hp_max: int, next: bool) -> HqPlatter:
	var p: HqPlatter = add_child_autofree(HqPlatter.new())
	p.size = VIEW
	p.show_integrity(hp, hp_max, next)
	return p


func test_the_look_loads_with_ordered_radii() -> void:
	var L := HqPlatterLook.shared()
	assert_not_null(L, "content/config/hq_platter_look.tres loads as HqPlatterLook")
	assert_true(L.r_hub < L.r_in and L.r_in < L.r_out and L.r_out < L.rim_in and L.rim_in < L.rim_out and L.rim_out <= L.bezel,
		"hub, wedge band, rim channel and bezel nest outward")
	assert_true(L.max_wedges >= 20, "the campaign's 20 integrity fits")
	assert_true(L.min_side > 0.0 and L.glitch_rate > 0.0 and L.hub_font_share > 0.0, "sizes and rates are positive")
	var names: Array[StringName] = []
	for u in HqPlatter.SHADER.get_shader_uniform_list():
		names.append(StringName(u["name"]))
	for k: String in L.shader_params():
		assert_true(names.has(StringName(k)), "the shader has the look's uniform %s" % k)


func test_wedge_count_is_max_and_intact_is_integrity() -> void:
	for c in [[8, 20], [20, 20], [0, 20], [3, 5], [0, 1]]:
		var p := _platter(c[0], c[1], true)
		assert_eq(p.wedge_count(), c[1], "%d wedges for max %d" % [c[1], c[1]])
		assert_eq(p.intact_count(), c[0], "%d intact for integrity %d" % [c[0], c[0]])
		var states := p.wedge_states()
		assert_eq(states.size(), c[1])
		assert_eq(states.count(HqPlatter.Wedge.INTACT), c[0], "intact wedges = integrity (%d / %d)" % [c[0], c[1]])
		for i in c[0]:
			assert_eq(states[i], HqPlatter.Wedge.INTACT, "the intact wedges come first, clockwise")
		var mat := p.shader_params()
		assert_eq(int(mat["n"]), c[1], "the shader draws max wedges")
		assert_eq(int(mat["intact"]), c[0], "and lights integrity of them")


func test_out_of_range_integrity_is_clamped() -> void:
	var p := _platter(25, 20, true)
	assert_eq(p.intact_count(), 20, "over max reads whole")
	p.show_integrity(-3, 20, true)
	assert_eq(p.intact_count(), 0, "under 0 reads empty")
	p.show_integrity(4, 999, false)
	assert_eq(p.wedge_count(), HqPlatterLook.shared().max_wedges, "the wedge count is capped by the look")


func test_the_next_repair_wedge_is_marked_only_below_max() -> void:
	var p := _platter(8, 20, true)
	assert_eq(p.next_index(), 8, "the first damaged wedge is next")
	assert_eq(p.wedge_states().count(HqPlatter.Wedge.NEXT), 1, "exactly one wedge is marked")
	assert_eq(p.wedge_state(8), HqPlatter.Wedge.NEXT)
	assert_eq(p.wedge_states().count(HqPlatter.Wedge.DAMAGED), 11, "the rest are damaged")
	assert_eq(int(p.shader_params()["next"]), 8, "the shader marks it")
	p.show_integrity(20, 20, true)
	assert_eq(p.next_index(), -1, "a whole platter marks nothing")
	assert_eq(p.wedge_states().count(HqPlatter.Wedge.NEXT), 0)
	assert_eq(int(p.shader_params()["next"]), -1)
	p.show_integrity(8, 20, false)
	assert_eq(p.next_index(), -1, "no mark when the caller says no repair is next")
	p.show_integrity(0, 20, true)
	assert_eq(p.next_index(), 0, "at 0 the first wedge is next")
	assert_eq(p.wedge_states().count(HqPlatter.Wedge.DAMAGED), 19)


func test_no_text_names_the_damage() -> void:
	var bad := RegEx.create_from_string("(?i)" + "cor" + "rupt")
	for c in [[8, 20], [20, 20], [0, 20]]:
		var p := _platter(c[0], c[1], true)
		for t in p.texts():
			assert_null(bad.search(t), "the platter shows no damage word: %s" % t)
		for n: Node in p.find_children("*", "Label", true, false):
			assert_null(bad.search((n as Label).text), "no label names it")
		assert_null(bad.search(UiTip.noted(p)), "nor its tooltip")
	for path in SOURCES:
		assert_null(bad.search(FileAccess.get_file_as_string(path)), "%s never uses the word" % path)


func test_the_same_inputs_draw_the_same_platter() -> void:
	var a := _platter(8, 20, true)
	var b := _platter(8, 20, true)
	assert_eq(a.wedge_states(), b.wedge_states(), "the same states")
	assert_eq(a.shader_params(), b.shader_params(), "the same shader parameters")
	for i in 20:
		assert_eq(a.wedge_seed(i), b.wedge_seed(i), "wedge %d's seed is fixed" % i)
		assert_eq(a.wedge_seed(i), HqPlatterLook.shared().mark_seed + i * HqPlatterLook.shared().seed_step, "seeded by its index")
		if i > 0:
			assert_ne(a.wedge_seed(i), a.wedge_seed(i - 1), "each wedge has its own marks")
	a.show_integrity(3, 20, false)
	a.show_integrity(8, 20, true)
	assert_eq(a.shader_params(), b.shader_params(), "showing again lands on the same platter")


func test_colours_are_palette_tokens_and_none_is_red() -> void:
	var p := _platter(8, 20, true)
	var m := p.shader_params()
	assert_eq(m["col_glitch"], Palette.CELL_PINK, "glitch flecks are the Cell's pink (damage)")
	assert_eq(m["col_next"], Palette.CELL_ACID, "the next REPAIR wedge is lime")
	assert_eq(m["col_intact"], PaletteSkins.chrome(Palette.NET_CYAN), "intact wedges are the skin's cyan")
	for k: String in m:
		if k.begins_with("col_"):
			for red: Color in [Palette.HARM, Palette.PENCIL_THREAT, Palette.CORP_REBEL_CELL, Palette.END_STAMP_RED]:
				assert_ne(Color(m[k], 1.0), red, "%s is no red" % k)


func test_the_disc_is_a_centred_square_and_the_hub_shows_root() -> void:
	var p := _platter(8, 20, true)
	p.size = Vector2(600, 400)
	var disc := p.find_child("PlatterDisc", false, false) as ColorRect
	assert_eq(disc.size, Vector2(400, 400), "the largest square")
	assert_eq(disc.position, Vector2(100, 0), "centred")
	assert_eq(p.texts(), PackedStringArray(["/root"]), "the hub names the root partition")
	p.show_integrity(0, 0, true)
	assert_eq(p.wedge_count(), 0)
	assert_false((p.find_child("PlatterHub", false, false) as Label).visible, "no hub word without a platter")
