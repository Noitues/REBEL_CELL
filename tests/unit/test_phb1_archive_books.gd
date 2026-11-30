extends GutTest
## PHB1 (designer 2026-11-28): the ARCHIVE's seen / owned marks and incident reports (BArchiveLog: derived from the campaign, raise
## only, saved and merged back), the dossier's masking of an unmet entry and its look-up page, the dock's open / close and the
## right-click tag.


func _session() -> BCampaignSession:
	var g := BCampaignSession.new_campaign(2)
	g.move("op:" + g.cr.op_classes[0])
	g.move("op:" + g.cr.op_classes[1])
	g.move("start")
	return g


func _unmet_implant(g: BCampaignSession) -> String:
	var ids: Array = g.K.implants.keys()
	IdSort.sort_ids(ids)
	for k in ids:
		if g.archive.status(BArchiveLog.K_IMPLANTS, String(k)) == BArchiveLog.UNKNOWN:
			return String(k)
	return ""


func test_the_crew_is_owned_and_an_unmet_implant_is_unknown() -> void:
	var g: BCampaignSession = _session()
	for o in g.c.crew:
		assert_eq(g.archive.status(BArchiveLog.K_OPERATIVES, o.cls), BArchiveLog.OWNED, "a crew member's class is owned")
		for cs in o.deck:
			assert_eq(g.archive.status(BArchiveLog.K_STICKERS, cs.k), BArchiveLog.OWNED, "a sticker of the deck is owned")
	assert_ne(_unmet_implant(g), "", "some implant was never met")


func test_marks_only_rise_and_survive_a_snapshot() -> void:
	var a := BArchiveLog.new()
	a.mark(BArchiveLog.K_WEAPONS, "w1", BArchiveLog.OWNED)
	a.mark(BArchiveLog.K_WEAPONS, "w1", BArchiveLog.SEEN)
	assert_eq(a.status(BArchiveLog.K_WEAPONS, "w1"), BArchiveLog.OWNED, "a mark never goes down")
	a.add_report("s1", "SITE ONE")
	a.add_report("s1", "SITE ONE")
	a.add_report("s2", "SITE TWO")
	assert_eq(a.reports.size(), 2, "one document per site, in order")
	var b := BArchiveLog.new()
	b.merge_dict(JSON.parse_string(JSON.stringify(a.to_dict())))
	assert_eq(b.status(BArchiveLog.K_WEAPONS, "w1"), BArchiveLog.OWNED, "the snapshot round trips through JSON")
	assert_eq(b.reports.size(), 2)
	assert_eq(String(b.reports[1]["name"]), "SITE TWO")
	b.merge_dict(null)
	b.merge_dict({})
	assert_eq(b.reports.size(), 2, "an old save without the key leaves it alone")


func test_a_save_carries_the_archive_and_an_old_save_loads() -> void:
	var g: BCampaignSession = _session()
	var imp: String = _unmet_implant(g)
	g.archive.mark(BArchiveLog.K_IMPLANTS, imp, BArchiveLog.SEEN)
	g.archive.add_report("hq_x", "A SITE")
	var sv: Dictionary = JSON.parse_string(JSON.stringify(BCampaignSave.save(g)))
	var r: Variant = BCampaignSave.load_save(sv)
	assert_true(r is BCampaignSession, "the save loads")
	assert_eq((r as BCampaignSession).archive.status(BArchiveLog.K_IMPLANTS, imp), BArchiveLog.SEEN, "a mark the replay would not find is kept")
	assert_eq((r as BCampaignSession).archive.reports.size(), 1)
	sv.erase("archive")
	var old: Variant = BCampaignSave.load_save(sv)
	assert_true(old is BCampaignSession, "a save from before PHB1 loads")
	assert_eq((old as BCampaignSession).archive.status(BArchiveLog.K_IMPLANTS, imp), BArchiveLog.UNKNOWN, "and shows what its replay met")


func test_the_dossier_hides_an_unmet_entry_and_looks_one_up() -> void:
	var g: BCampaignSession = _session()
	var imp: String = _unmet_implant(g)
	var d := BDossierScreen.new()
	d.embedded = true
	d.size = Vector2(1280, 720)
	add_child_autofree(d)
	d.setup(g)
	assert_true(d.open_entry(BDossierScreen.KIND_IMPLANTS, imp), "the page of an implant opens")
	assert_eq(d.section, BDossierScreen.SEC_FILES)
	assert_eq(d.kind, BDossierScreen.KIND_IMPLANTS)
	assert_eq(String(d.rows(d.kind)[d.picked]["id"]), imp, "the looked-up entry is the picked one")
	var cell: Node = d.find_child("Entry_%d" % d.picked, true, false)
	assert_not_null(cell)
	assert_not_null(cell.find_child("Unknown", true, false), "an entry the cell has not met is a silhouette")
	assert_eq(ArchiveLookup.find(cell), PackedStringArray([BDossierScreen.KIND_IMPLANTS, imp]), "an entry is tagged for the look-up")
	g.archive.mark(BArchiveLog.K_IMPLANTS, imp, BArchiveLog.OWNED)
	d.refresh()
	assert_null(d.find_child("Entry_%d" % d.picked, true, false).find_child("Unknown", true, false), "met: shown")
	assert_false(d.open_entry("nope", "x"), "no such kind")
	for sec in BDossierScreen.SECTIONS:
		assert_true(d.show_section(sec), "section " + sec)
	assert_not_null(d.find_child("NoReports", true, false), "no document taken: said so")
	g.archive.add_report("s1", "SITE ONE")
	d.refresh()
	assert_not_null(d.find_child("Report_0", true, false), "a taken document is listed")
	for k in BDossierScreen.KINDS:
		assert_gt(d.rows(k).size(), 0, k + " has entries")
	await wait_frames(2)
	BView.free_buried()


func test_the_dock_opens_and_closes_a_book_and_looks_up() -> void:
	var g: BCampaignSession = _session()
	var host := Control.new()
	host.size = Vector2(1280, 720)
	add_child_autofree(host)
	var books := BHudBooks.new()
	host.add_child(books)
	books.set_session(g)
	assert_true(books.visible)
	assert_true(books.open_roster(), "ROSTER opens")
	assert_eq(books.open_id, BHudBooks.ROSTER)
	assert_false(books.open_archive(), "one book at a time")
	books.close_now()
	assert_eq(books.open_id, &"")
	assert_true(books.lookup(BDossierScreen.KIND_STICKERS, String(g.c.crew[0].deck[0].k)), "a look-up opens the ARCHIVE")
	assert_eq(books.open_id, BHudBooks.ARCHIVE)
	assert_eq(books.dossier.kind, BDossierScreen.KIND_STICKERS)
	books.close_now()
	books.set_session(null)
	assert_false(books.visible, "no campaign, no books")
	assert_false(books.open_roster())
	await wait_frames(2)
	BView.free_buried()


## PT5a: each open book wears a CLOSE sticker that closes it.
func test_an_open_book_has_a_close_sticker_that_closes_it() -> void:
	var g: BCampaignSession = _session()
	var host := Control.new()
	host.size = Vector2(1280, 720)
	add_child_autofree(host)
	var books := BHudBooks.new()
	host.add_child(books)
	books.set_session(g)
	for which in [BHudBooks.ROSTER, BHudBooks.ARCHIVE]:
		assert_true(books.open_roster() if which == BHudBooks.ROSTER else books.open_archive())
		await wait_frames(2)
		books.complete_motion()
		var cs: Node = books.get_node_or_null("CloseSticker")
		assert_not_null(cs, "%s wears a CLOSE sticker" % which)
		(cs as VerbSticker).pressed.emit()
		books.complete_motion()
		assert_eq(books.open_id, &"", "CLOSE shuts the %s" % which)
		assert_null(books.get_node_or_null("CloseSticker"))
	BView.free_buried()
