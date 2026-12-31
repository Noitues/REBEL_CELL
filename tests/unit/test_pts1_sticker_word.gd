extends GutTest
## PTS1 CB5: the player word PAYLOAD is STICKER everywhere (case kept), and the shipped English column has none left.


func test_word_is_converted_with_case_kept() -> void:
	assert_eq(TextDb.sticker_word("PAYLOADS"), "STICKERS")
	assert_eq(TextDb.sticker_word("Payload pick: 1 payload, 2 payloads."), "Sticker pick: 1 sticker, 2 stickers.")
	assert_eq(TextDb.sticker_word("a POWER payload can appear"), "a POWER sticker can appear")
	assert_eq(TextDb.sticker_word("no such word here"), "no such word here")


func test_english_column_has_no_payload() -> void:
	var f := FileAccess.open("res://assets/text/strings.csv", FileAccess.READ)
	assert_not_null(f)
	if f == null:
		return
	f.get_csv_line()
	var hits: Array[String] = []
	while not f.eof_reached():
		var line := f.get_csv_line()
		if line.size() > 1 and line[1].to_lower().contains("payload"):
			hits.append(line[0])
	assert_eq(hits, [] as Array[String], "player text says sticker, never payload")
