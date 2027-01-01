extends GutTest
## A unique is told as the four-wedge fight plays it, wherever the campaign shows it.


func _uniques() -> Array[BCardData]:
	var out: Array[BCardData] = []
	var k := TakeoverContent.shared()
	var ids := k.cards.keys()
	IdSort.sort_ids(ids)
	for id: String in ids:
		if k.card(id).unique:
			out.append(k.card(id))
	return out


func test_every_unique_has_its_rule_its_price_and_its_card() -> void:
	assert_gt(_uniques().size(), 0)
	for d in _uniques():
		var row := UniqueCard.perk_of(d.proto_id)
		assert_not_null(row, d.proto_id)
		if row == null:
			continue
		assert_eq(row.display_name, d.display_name, d.proto_id)
		assert_ne(row.line, "", d.proto_id)
		assert_ne(row.cost_line, "", d.proto_id)
		assert_eq(BCardText.of(d), "%s COST: %s" % [row.line, row.cost_line])
		assert_eq(StickerSheet.card_text(d, 0), BCardText.of(d), "the deck's page")
		if row.card != "":
			assert_true(FwContent.shared().cards.has(row.card), row.card)


func test_other_stickers_keep_their_words() -> void:
	for d: BCardData in TakeoverContent.shared().cards.values():
		if not d.unique:
			assert_eq(UniqueCard.text_of(d.proto_id), "", d.proto_id)
			assert_eq(UniqueCard.card_of(d.proto_id), "", d.proto_id)


func test_its_sticker_is_the_card_of_the_fight() -> void:
	for d in _uniques():
		var st := BRewardSticker.new().setup(d.proto_id, 0, d, Vector2(120, 120))
		add_child_autofree(st)
		var card := UniqueCard.card_of(d.proto_id)
		assert_same(st.fw_data, FwContent.shared().cards.get(card), d.proto_id)
