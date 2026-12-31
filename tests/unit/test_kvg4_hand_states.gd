extends GutTest
## An unplayable hand card fades but for its cost (a material); picked / hovered cards are lifted (shadow, no rim);
## the SEND IT BLOCK / PATCH stickers carry the wheel's own type icon from the kit.


func _card(playable: bool, picked: bool) -> FwHandCard:
	var c := FwHandCard.new()
	add_child_autofree(c)
	c.setup(0, "X", "X", 1, "KIND_NOW", PackedStringArray(), picked, playable, null)
	return c


func test_unplayable_is_faded_by_its_material() -> void:
	var c: FwHandCard = _card(false, false)
	assert_true(c.is_muted())
	assert_eq(c.modulate.a, 1.0, "not as a whole: the cost stays")
	assert_false(_card(true, false).is_muted())
	assert_false(_card(false, true).is_muted(), "a picked card shows in colour")


func test_a_card_that_is_too_dear_is_not_picked() -> void:
	var ctl := FwFightController.start("purge", 1)
	assert_false(ctl.short_of(0))
	ctl.state.energy = 0
	assert_true(ctl.short_of(0))


func test_lift_is_picked_or_hovered() -> void:
	var c: FwHandCard = _card(true, false)
	assert_false(c.is_lifted())
	c.set_hovered(true)
	assert_true(c.is_lifted())
	assert_true(_card(true, true).is_lifted())


func test_block_and_patch_icons_exist_in_the_kit() -> void:
	for k: String in FwSenditStickerArt.ICONS:
		assert_not_null(FwKit.icon(String(FwSenditStickerArt.ICONS[k])), k)
