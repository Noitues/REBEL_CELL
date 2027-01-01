extends GutTest
## Slice S3: the Takeover operation registry (one handler per op id, registered by id) and every handler
## ported so far, one test each (rule 6). Handlers still to port are listed in docs/handoff/STATE_rules.md.


func _fight() -> TakeoverState:
	var C := TakeoverContent.shared()
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/b_golden_fights/inputs.json"))
	var keys: Array = (j["fights"] as Dictionary).keys()
	keys.sort()
	var q := TakeoverFightRequest.from_fixture(j["fights"][keys[0]])
	return TakeoverSetup.new_fight(TakeoverSetup.fight_config(q, C), q.seed, q.deck, C)


func test_registry_has_one_handler_per_op_and_every_id_is_in_the_vocabulary() -> void:
	var reg: Dictionary = TakeoverEffects.registry()
	var vocab: BOpVocabularyData = load(BOpData.VOCABULARY_PATH)
	assert_gt(reg.size(), 0, "handlers are registered")
	for id in reg.keys():
		assert_true(vocab.ops.has(id), "handler %s is a vocabulary operation" % id)
		assert_eq((reg[id] as TakeoverOpHandler).op_id(), id)


func test_mark_marks_the_selected_corp_segments_but_not_sealed_or_ours() -> void:
	var s := _fight()
	var x := TakeoverOpContext.make(s, TakeoverContent.shared())
	s.marks.clear()
	var corp: Array = TakeoverEffects.select({"sel": "corp_weakest"}, x)
	s.sealed = [corp[0]]
	TakeoverEffects.run(s, [{"op": "mark", "sel": "corp_weakest", "n_sel": 2}], x)
	assert_false(s.marks.has(corp[0]), "a sealed segment is not marked")
	assert_true(s.marks.has(corp[1]), "the second weakest is marked")
	x.target = 0
	TakeoverEffects.run(s, [{"op": "mark", "sel": "target"}], x)
	assert_false(s.marks.has(0), "your own segment is never marked")


func test_weakest_selector_orders_by_integrity_then_index() -> void:
	var s := _fight()
	var x := TakeoverOpContext.make(s, TakeoverContent.shared())
	for i in s.segs.size():
		s.segs[i].hp = 5
	s.segs[7].hp = 2
	var got: Array = TakeoverEffects.select({"sel": "corp_weakest"}, x)
	assert_eq(got[0], 7)
	assert_true(got[1] < got[2], "ties by index")


func test_amounts_levers_tiers_and_sums() -> void:
	var C := TakeoverContent.shared()
	assert_eq(TakeoverAmt.static_int(3, C), 3)
	assert_eq(TakeoverAmt.static_int({"lv": "flipHp", "add": 1, "mul": 2}, C), C.lv("flipHp") * 2 + 1)
	assert_eq(int(TakeoverAmt.value([2, 3, 4], null, C, 1)), 3)
	assert_eq(int(TakeoverAmt.value({"sum": [1, 2, 3], "cap": 5}, null, C, 0)), 5)
