extends GutTest
## SY35 (prototype PGA2 Q5): the engine reads card TAGS, never card names, for TWIN (breach), U_KEY (splice), BACKDOOR (backdoor_ok), GYROSTAB (nudge),
## LONGNUDGE / SNAPNUDGE (spin), ROOTACCESS / SNARE (disabler) and SHAPED / CLUSTERPACK (aoe). Each tag selects exactly the cards the old name read selected
## (the sets below are the page's old tables), and BCardData.tags equals ops_tags apart from the ops-only `answer` marker.

const OLD_SETS: Dictionary = {
	"disabler": ["SCRAMBLE", "DISARM", "SPOOF", "LOCKDOWN", "STALL", "SIGNALLOSS", "FLATLINE"],
	"breach": ["BREACH"], "splice": ["SPLICE"], "nudge": ["NUDGE"], "spin": ["CALIBRATE", "NUDGE"]}


func _cards_with(C: TakeoverContent, tag: String) -> Array:
	var out: Array = []
	for k in C.cards.keys():
		if TagReads.card_has(C.cards[k], tag):
			out.append(String(k))
	out.sort()
	return out


func test_tags_are_the_ops_tags_without_the_answer_marker() -> void:
	var C: TakeoverContent = TakeoverContent.shared()
	for k in C.cards.keys():
		var d: BCardData = C.cards[k]
		var want: Array = []
		for t in d.ops_tags:
			if t != TakeoverEffects.TAG_ANSWER:
				want.append(t)
		var have: Array = Array(d.tags)
		want.sort()
		have.sort()
		assert_eq(have, want, "%s: tags = ops tags" % k)


func test_a_tag_selects_the_cards_the_name_read_selected() -> void:
	var C: TakeoverContent = TakeoverContent.shared()
	for tag in OLD_SETS.keys():
		var got: Array = _cards_with(C, String(tag))
		for old in OLD_SETS[tag]:
			assert_true(got.has(old), "%s carries tag %s" % [old, tag])
	assert_gt(_cards_with(C, "aoe").size(), 0, "the aoe tag (keyword AREA) selects the area cards")
	assert_gt(_cards_with(C, "backdoor_ok").size(), 0)


func test_the_engine_never_reads_ops_tags_but_for_the_answer_marker() -> void:
	for f in ["res://scripts/core/takeover_session.gd", "res://scripts/core/takeover_hooks.gd", "res://scripts/core/takeover_effects/takeover_effects.gd"]:
		var src: String = FileAccess.get_file_as_string(f)
		for line in src.split("\n"):
			if line.contains("ops_tags") and not line.strip_edges().begins_with("##"):
				assert_true(line.contains("TAG_ANSWER"), "%s reads ops_tags only for the answer marker: %s" % [f.get_file(), line.strip_edges()])
