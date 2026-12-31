extends GutTest
## M11HQ (HQ8): the DOSSIER's talents page lists every talent once with its family (the wheel kit's four, OTHER for an untagged one),
## grouped by family, in the kit's look at a readable size; no label is clipped; the rule text is the hover post-it only. HQ9: the
## workshop has no RECRUIT tab (the flow test checks the doors).


func after_all() -> void:
	# the kit's static caches would hold textures at exit (the runner flags an exit leak on a lone run)
	TalentWheelLook._textures.clear()
	TalentWheelLook._imgs.clear()
	TalentWheelLook._composed.clear()
	BView.free_buried()


func _dossier() -> BDossierScreen:
	var g: BCampaignSession = BCampaignSession.new_campaign(4)
	var d := BDossierScreen.new()
	add_child_autofree(d)
	d.setup(g)
	return d


func test_every_talent_once_with_a_family_grouped() -> void:
	var d := _dossier()
	var rs: Array = d.rows(BDossierScreen.KIND_TALENTS)
	var seen: Dictionary = {}
	var last: int = 0
	for r in rs:
		var id: String = String(r["id"])
		assert_false(seen.has(id), "%s once" % id)
		seen[id] = true
		var fi: int = BDossierScreen.FAMILY_ORDER.find(String(r["family"]))
		assert_gte(fi, 0, "%s has a family (%s)" % [id, r["family"]])
		assert_gte(fi, last, "%s: grouped by family" % id)
		last = fi
	for id in d.gs.RK.talents:
		assert_true(seen.has(String(id)), "the raid talent %s is listed" % id)
	var keys: Dictionary = {}  # FWB43: 73 kit talents; most are raid talents (listed under their own id), the rest come from the kit
	for id in seen:
		keys[PerkArt.key_of(String(id))] = true
	for key in TalentWheelLook.talents():
		assert_true(keys.has(key), "the kit talent %s is listed" % key)
		assert_eq(BDossierScreen.talent_family("b_talent_" + key.to_lower()), TalentWheelLook.family_of(key), "%s keeps the kit's family" % key)


func test_talent_cells_are_readable_and_nothing_is_clipped() -> void:
	var d := _dossier()
	for r in d.rows(BDossierScreen.KIND_TALENTS):
		d.gs.archive.mark("talents", String(r["id"]), BArchiveLog.OWNED)
	assert_true(d.show_kind(BDossierScreen.KIND_TALENTS))
	await get_tree().process_frame
	var cells: int = 0
	for n in d.find_children("Entry_*", "Control", true, false):
		var cell := n as Control
		var tc: Control = cell.find_child("Talent_*", true, false) as Control
		assert_not_null(tc, "%s is a talent cell" % cell.name)
		if tc == null:
			continue
		cells += 1
		for l in tc.find_children("*", "Label", true, false):
			var lab := l as Label
			assert_false(lab.text.contains("..."), "no cut text: %s" % lab.text)
			var fnt: Font = lab.get_theme_font("font")
			var fpx: int = lab.get_theme_font_size("font_size")
			assert_lte(fnt.get_string_size(lab.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fpx).x, cell.size.x - 8.0 + 0.5, "one line within the cell: %s" % lab.text)
			assert_lte(lab.size.y, fnt.get_string_size("X", HORIZONTAL_ALIGNMENT_LEFT, -1, fpx).y * 1.5, "no wrapped line: %s" % lab.text)
			assert_gte(lab.get_theme_font_size("font_size"), BDossierScreen.TALENT_FAMILY_PX, "readable: %s" % lab.text)
			assert_lte(lab.position.x + lab.size.x, cell.size.x + 0.5, "inside the cell (x): %s" % lab.text)
			assert_lte(lab.position.y + lab.size.y, cell.size.y + 0.5, "inside the cell (y): %s" % lab.text)
			assert_lte(lab.get_minimum_size().x, lab.size.x + 0.5, "not clipped: %s" % lab.text)
	assert_gt(cells, 0, "the page shows talent cells")
	assert_null(d.find_child("RulePostIt", true, false), "the rule shows on hover only")
