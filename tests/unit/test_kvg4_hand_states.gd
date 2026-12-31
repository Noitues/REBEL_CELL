extends GutTest
## KVG4: an unplayable hand card is the kit's mute grey (a material, no alpha fade); picked / hovered cards are lifted (shadow, no rim);
## the SEND IT BLOCK / PATCH stickers carry the wheel's own type icon from the kit.


func _card(playable: bool, picked: bool) -> FwHandCard:
	var c := FwHandCard.new()
	add_child_autofree(c)
	c.setup(0, "X", "X", 1, "KIND_NOW", PackedStringArray(), picked, playable, null)
	return c


func test_unplayable_is_muted_not_faded() -> void:
	var c: FwHandCard = _card(false, false)
	assert_true(c.is_muted())
	assert_eq(c.modulate.a, 1.0, "no alpha fade")
	assert_false(_card(true, false).is_muted())
	assert_false(_card(false, true).is_muted(), "a picked card shows in colour")


func test_lift_is_picked_or_hovered() -> void:
	var c: FwHandCard = _card(true, false)
	assert_false(c.is_lifted())
	c.set_hovered(true)
	assert_true(c.is_lifted())
	assert_true(_card(true, true).is_lifted())


func test_block_and_patch_icons_exist_in_the_kit() -> void:
	for k: String in FwSenditStickerArt.ICONS:
		assert_not_null(FwKit.icon(String(FwSenditStickerArt.ICONS[k])), k)
