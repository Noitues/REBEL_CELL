extends GutTest
## SC4e: card rules text on a reward card (keyword tags resolved, never an ellipsis), the top bar's credits note, the
## shop's PATCH wording.

const SIZE := Vector2(200, 270)


func _label(card: BRewardCard) -> Label:
	return card.get_node("Face/Effect") as Label


func test_plain_resolves_tags() -> void:
	var g: Dictionary = {"NEXT": ["next to yours", "x"]}
	assert_eq(BCardText.plain("[TAKE|Take] an EXPOSED corp segment [NEXT] with 7 or less.", g),
		"Take an EXPOSED corp segment next to yours with 7 or less.")
	assert_eq(BCardText.plain("no tags", g), "no tags")
	assert_eq(BCardText.plain("a [ZZZ] b", g), "a ZZZ b", "an unknown tag shows its key")


func test_every_card_face_has_no_markup_and_no_truncation() -> void:
	var C: TakeoverContent = TakeoverContent.shared()
	var keys: Array = C.cards.keys()
	keys.sort()
	var bad: Array[String] = []
	var checked: int = 0
	for k in keys:
		for up in 3:
			var d: BCardData = C.card(k)
			var card := BRewardCard.new().setup(k, up, d, SIZE)
			add_child_autofree(card)
			var txt: String = _label(card).text
			checked += 1
			for ch in ["[", "|", "]"]:
				if txt.contains(ch):
					bad.append("%s+%d markup: %s" % [k, up, txt])
			var lab: Label = _label(card)
			lab.size = lab.size  # layout at the tile's size
			if lab.get_line_count() > lab.get_visible_line_count():
				bad.append("%s+%d truncated (%d of %d lines)" % [k, up, lab.get_visible_line_count(), lab.get_line_count()])
			assert_eq(card.tooltip_text, txt, "tooltip = the same resolved text")
	for line in bad:
		gut.p(line)
	assert_gt(checked, 30, "cards were checked")
	assert_eq(bad, [], "markup or truncation")


func test_status_unbanked_note() -> void:
	var gs: BCampaignSession = BCampaignSession.new_campaign(2)
	assert_eq(BGame.status_unbanked(gs.c), "", "no street, no note")
	var st := StreetState.new()
	st.unb_credits = 10
	gs.c.street = st
	assert_string_contains(BGame.status_unbanked(gs.c), "10")
	assert_eq(gs.c.purse(), gs.c.credits + 10)
