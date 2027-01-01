extends GutTest
## TOOLS2 (alpha audit S7): every move head a Campaign B screen can issue is named in MovesB.HEADS, so a screen that gains a move the
## testers' listing lacks fails here. The heads are read from the screens' scripts (intent.emit, the move meta of a sticker, the move
## argument of a row, chip or sticker builder).

const UI_DIR := "res://scripts/ui"
const PATTERN := "(?:intent\\.emit\\(|set_meta\\(\"move\",\\s*|_row_button\\([^\\n]*?,\\s*|move_chip\\([^\\n]*?,\\s*|move_sticker\\([^\\n]*?,\\s*)\"([a-z_0-9]+)(?::|\")"
## A move put together by a function of a page and sent by its caller (TalentPickPanel): still sent.
const BUILT := "return \"([a-z_0-9]+):%"


func _scripts(dir: String, out: Array[String]) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		_scripts(dir.path_join(d), out)


func test_every_move_head_the_screens_emit_is_listed_in_moves_b() -> void:
	var files: Array[String] = []
	_scripts(UI_DIR, files)
	var re := RegEx.create_from_string(PATTERN)
	var built := RegEx.create_from_string(BUILT)
	var found: Dictionary = {}
	var made: Dictionary = {}
	for f in files:
		var txt: String = FileAccess.get_file_as_string(f)
		for m in re.search_all(txt):
			found[m.get_string(1)] = f
		for m in built.search_all(txt):
			made[m.get_string(1)] = f
	assert_gt(found.size(), 10, "the scan found the screens' moves")
	var heads: Array = found.keys()
	IdSort.sort_ids(heads)
	for h in heads:
		assert_true(MovesB.HEADS.has(h), "move head '%s' (%s) is not named in MovesB.HEADS: list it for the testers" % [h, found[h]])
	for h in MovesB.HEADS:
		assert_true(found.has(h) or made.has(h) or h in ["round", "talent"],  # these two are put together before they are sent
			 "MovesB.HEADS names '%s' but no screen emits it any more" % h)


func test_the_four_wedge_fight_moves_are_the_adapters() -> void:
	for m in [FwStreetAdapter.MOVE_SEND, FwStreetAdapter.play_move(0, 1), FwStreetAdapter.assist_move("GUNNER", 2)]:
		assert_true(FwStreetAdapter.is_move(m), m)
