extends GutTest
## The row of cards that can be burned in a raid. Found by the mouse that plays: a card frees itself once it has burned out, and the row still asked it
## in every frame until the board showed what came next.


func test_a_card_that_has_burned_out_is_out_of_the_row() -> void:
	var row := RaidBurnRow.new()
	row.size = Vector2(1280, 720)
	add_child_autofree(row)
	row.show_cards(RaidBoardBook.new(), ["A", "B"], true)
	var c: RaidBurnCard = row.cards["A"]
	c.burn_seconds = 0.01
	watch_signals(row)
	c.pressed.emit()
	assert_true(c.ready_to_burn, "the first press lifts it")
	c._pressed()
	assert_signal_emitted_with_parameters(row, "burned", ["A"])
	assert_true(row.cards.has("A"), "it burns in its place")
	var which: WeakRef = weakref(c)
	c = null
	assert_true(await BoundedWait.until(get_tree(), func() -> bool: return which.get_ref() == null, 5.0), "it burns out")
	assert_eq(row.cards.keys(), ["B"])
	row.put_back()
	row.show_cards(RaidBoardBook.new(), ["B"], false)
	assert_eq(row.cards.keys(), ["B"], "the other one stays")
