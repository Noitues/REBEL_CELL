extends GutTest
## Designer ruling 2026-10-13: what the player reads is US English, says STICKER and Integrity and never the older words for them. Read are the text
## fields of all content and every string in the views that has a space in it.

const BRITISH := "\\b(anticlockwise|armour\\w*|authoris\\w*|unauthoris\\w*|centre\\w*|colour\\w*|defence\\w*|favour\\w*|grey\\w*|harbour\\w*|kilometre\\w*|labelled|licence\\w*|litres?|metres?|monetis\\w*|neighbour\\w*|organis\\w*|practising|prioritis\\w*|recognis\\w*|rumour\\w*|sterilis\\w*|theatre\\w*|behaviour\\w*|honour\\w*|travelled|cancelled|programme\\w*)\\b"
const OLD := "\\b(payloads?|run health|run hp)\\b"
const FIELD := "(?m)^\"?(?:display_name|letterhead_name|description|text|text_old|text_full|title|premise|label|result_text|warning_text|phase_line|event_text|text_netrun|text_raid)\"?(?: =|:) \"((?:[^\"\\\\]|\\\\.)*)\""


func test_the_content_is_us_english_and_uses_our_words() -> void:
	var fields := RegEx.create_from_string(FIELD)
	var wrong := RegEx.create_from_string("(?i)" + BRITISH + "|" + OLD)
	var hits: Array[String] = []
	var read := 0
	for path in _files("res://content"):
		for m in fields.search_all(FileAccess.get_file_as_string(path)):
			read += 1
			if wrong.search(m.get_string(1)) != null:
				hits.append("%s: %s" % [path.get_file(), m.get_string(1)])
	assert_gt(read, 100, "content has words")
	assert_eq(hits, [] as Array[String])


func _files(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".tres"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_files(dir.path_join(d)))
	return out
