extends GutTest
## PNA1 (designer notebook references 2026-11-25, NB1-NB6): the ROSTER and ARCHIVE covers (a style each, typed lines only on a big
## book), the ARCHIVE's spreads show every entry of a kind exactly once (nothing lost between the pages), the ROSTER book's crew
## page and operative spread (a click opens the spread, BACK returns, ESC closes), and the talent circuit marking the taken ones.


func _session() -> BCampaignSession:
	var g := BCampaignSession.new_campaign(2)
	g.move("op:" + g.cr.op_classes[0])
	g.move("op:" + g.cr.op_classes[1])
	g.move("start")
	return g


func test_covers_have_a_style_each_and_lines_only_when_big() -> void:
	assert_ne(NotebookCoverArt.words(NotebookCoverArt.STYLE_ROSTER), NotebookCoverArt.words(NotebookCoverArt.STYLE_ARCHIVE), "own words per style")
	var nb := ClosedNotebook.new("ARCHIVE", NotebookCoverArt.STYLE_ARCHIVE)
	add_child_autofree(nb)
	nb.set_lines(PackedStringArray(["A", "B"]))
	assert_false(nb.shows_lines(), "a small book prints no lines")
	nb.fit(Vector2(400.0, 440.0), 1.0)
	assert_true(nb.shows_lines(), "a big book prints them")
	assert_eq(nb.style, NotebookCoverArt.STYLE_ARCHIVE)


func test_archive_spreads_show_every_entry_once() -> void:
	var g := _session()
	var d := BDossierScreen.new()
	add_child_autofree(d)
	d.setup(g)
	for k in BDossierScreen.KINDS:
		d.show_kind(k)
		var shown: int = 0
		for s in d.spreads(k):
			d.turn_to(s)
			assert_eq(d.spread, s, "%s spread %d reached" % [k, s])
			for ch in d._book.left_page.get_children():
				shown += 1 if String(ch.name).begins_with("Entry_") else 0
			for ch in d._book.right_page.get_children():
				shown += 1 if String(ch.name).begins_with("Entry_") else 0
		assert_eq(shown, d.rows(k).size(), "%s: every entry on exactly one page" % k)
	BView.free_buried()


func test_archive_rule_post_it_follows_the_pick() -> void:
	var g := _session()
	var d := BDossierScreen.new()
	add_child_autofree(d)
	d.setup(g)
	d.show_kind(BDossierScreen.KIND_TALENTS)
	d.pick(0)
	assert_not_null(d.find_child("RulePostIt", true, false), "the picked entry's rule is on a post-it")
	BView.free_buried()


func test_roster_book_opens_an_operative_and_goes_back() -> void:
	var g := _session()
	var host := Control.new()
	host.size = Vector2(1280, 720)
	add_child_autofree(host)
	var rb := BRosterBook.new().setup(g)
	host.add_child(rb)
	var picked: Array[int] = []
	rb.picked.connect(func(id: int) -> void: picked.append(id))
	var closed: Array[int] = [0]
	rb.closed.connect(func() -> void: closed[0] += 1)
	assert_eq(rb.op_id, -1, "the crew page first")
	var first: int = g.c.crew[0].id
	assert_true(rb.open_op(first))
	assert_eq(rb.op_id, first)
	assert_eq(picked, [first])
	# PTT2b: the live rule shows the talent sticker wheel; the pen circuit is the prototype's (wheel off) page
	var talents_at: String = "Wheel" if g.wheel_on() else "Circuit"
	assert_not_null(rb.find_child(talents_at, true, false), "the spread carries the talent %s" % talents_at)
	assert_false(rb.open_op(-5), "an unknown operative opens nothing")
	assert_true(rb.back(), "BACK from a spread goes to the crew page")
	assert_eq(rb.op_id, -1)
	assert_false(rb.back(), "BACK on the crew page closes the book")
	assert_eq(closed[0], 1)
	BView.free_buried()


func test_circuit_marks_the_taken_talents() -> void:
	var g := _session()
	var o: BOperativeState = g.c.crew[0]
	var own: String = ""
	var ids: Array = g.RK.talents.keys()
	IdSort.sort_ids(ids)
	for id in ids:
		if (g.RK.talents[id] as BTalentData).class_id == o.cls:
			own = String(id)
			break
	var rb := BRosterBook.new().setup(g)
	add_child_autofree(rb)
	var before: Array = rb.circuit_groups(o)
	for grp in before:
		for lf in grp["leaves"]:
			assert_false(bool(lf["taken"]), "nothing taken yet")
	if own == "":
		return
	o.tal.append(own)
	var after: Array = rb.circuit_groups(o)
	var taken: int = 0
	for grp in after:
		for lf in grp["leaves"]:
			taken += 1 if bool(lf["taken"]) else 0
	assert_eq(taken, 1, "the one talent the operative has is lit")
	assert_true(bool(after[0]["leaves"][0]["taken"]), "taken ones come first in their hub")
	BView.free_buried()


## PRS3: a SELL press alone never sells; SELL on the post-it does; ESC and KEEP keep.
func test_sell_press_asks_first() -> void:
	var g := _session()
	var host := Control.new()
	host.size = Vector2(1280, 720)
	add_child_autofree(host)
	var rb := BRosterBook.new().setup(g)
	host.add_child(rb)
	var moves: Array[String] = []
	rb.intent.connect(func(m: String) -> void: moves.append(m))
	var id: int = g.c.crew[0].id
	var sell: VerbSticker = rb.find_child("Move_sell_%d" % id, true, false) as VerbSticker
	assert_not_null(sell)
	if sell == null or sell.disabled:
		return
	sell.pressed.emit()
	assert_eq(moves.size(), 0, "a press alone never sells")
	var cf: BSellConfirm = rb.find_child("SellConfirm", true, false) as BSellConfirm
	assert_not_null(cf, "the confirm opens")
	cf.keep()
	assert_eq(moves.size(), 0, "KEEP keeps")
	sell.pressed.emit()
	cf = rb.find_child("SellConfirm", true, false) as BSellConfirm
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	cf._unhandled_key_input(esc)
	assert_eq(moves.size(), 0, "ESC keeps")
	sell.pressed.emit()
	cf = rb.find_child("SellConfirm", true, false) as BSellConfirm
	assert_not_null(cf)
	cf.accept()
	assert_eq(moves, ["sell:%d" % id], "press + confirm sends the sell move")
	BView.free_buried()


func test_nb1w_covers_are_prewarmed_and_chips_are_big_enough() -> void:
	assert_gt(ClosedNotebook.prewarm("ROSTER", NotebookCoverArt.STYLE_ROSTER, NotebookLook.shared().closed_size), 0, "the generator's motifs are painted ahead")
	assert_gt(BGame.fight_cover_size().x, 0.0)
	assert_gte(BDossierScreen.CHIP_DIE, 88.0, "so is an archive one")
	var nb := ClosedNotebook.new("ROSTER")
	add_child_autofree(nb)
	assert_not_null(nb.get_node_or_null("FontWarm"), "the cover's graffiti title has its font warm-up")
