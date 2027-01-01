extends GutTest
## FWB17: the card filter passes (FwCardTex): the zine toner rect becomes a tile image, the newsprint ground replaces the dark ground, and a
## wax group is split out with its card-local transform.


func _layer(card: String, role: String) -> String:
	return FileAccess.get_file_as_string("%s/vector/%s/%s.svg" % [FwKit.KIT_DIR, card, role])


func test_zine_toner_and_ground_become_images() -> void:
	var raw: String = _layer("VIRUS", "zine")
	assert_true(raw.contains("filter=\"url(#f11tn"))
	var out: String = FwCardTex.zine_svg(raw, "VIRUS")
	assert_false(out.contains("filter=\"url(#f11tn"), "the toner rect is gone")
	assert_false(out.contains("fill=\"#0d0e12\"/>"), "the flat ground is the newsprint tile")
	assert_true(out.contains("<image "))


func test_other_layers_untouched() -> void:
	var raw: String = _layer("FORTIFY", "title")
	assert_eq(FwCardTex.zine_svg(raw, "FORTIFY"), raw)


func test_wax_group_split_with_transform() -> void:
	var raw: String = _layer("FORTIFY", "numbers")
	var w: Dictionary = FwCardTex.wax_split(raw)
	assert_false(w.is_empty())
	assert_false(String(w["rest"]).contains("stroke=\"#1f3c96\""), "the digit strokes leave the base layer")
	assert_true(String(w["iso"]).contains("stroke=\"#1f3c96\""))
	var m: Transform2D = w["m"]
	assert_gt(m.get_scale().x, 0.0)
	assert_true(FwCardTex.wax_split(_layer("FORTIFY", "title")).is_empty(), "an empty wax group is not split")


func test_tile_phase_differs_per_card() -> void:
	assert_ne(FwCardTex._phase("VIRUS", 0), FwCardTex._phase("DRAIN", 0))
	assert_eq(FwCardTex._phase("VIRUS", 0), FwCardTex._phase("VIRUS", 0))
