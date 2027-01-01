extends GutTest
## RAR5 (designer 2026-12-12): no sticker path draws a rarity corner word; the RAR4 halo alone carries the tier.

const PATHS: Array[String] = [
	"res://scripts/ui/b_reward/b_reward_sticker.gd",
	"res://scripts/ui/b_reward/notebook/notebook_chip.gd",
	"res://scripts/ui/b_hq/b_dossier_screen.gd",
]
const WORDS: Array[String] = ["UNCOMMON", "EPIC", "UNIQUE", "rarity_tag", "chip_tag_px"]


func test_no_sticker_path_draws_a_rarity_word() -> void:
	for p in PATHS:
		var src: String = FileAccess.get_file_as_string(p)
		assert_ne(src, "", "readable: %s" % p)
		for w in WORDS:
			assert_false(src.contains(w), "%s must not draw '%s'" % [p, w])
		assert_false(src.contains("rarity.to_upper()"), "%s must not print the rarity word" % p)


func test_sticker_has_no_tag_method_but_keeps_its_halo_tier() -> void:
	var st := BRewardSticker.new()
	autofree(st)
	assert_false(st.has_method("_draw_rarity_tag"), "the corner tag is gone")
	assert_true(st.has_method("halo_tier"), "the halo tier stays")
