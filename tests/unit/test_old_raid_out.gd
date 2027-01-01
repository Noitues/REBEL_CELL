extends GutTest
## With the switch of the raid upgrades on (`BCampaignSession.old_raid_out`), nothing that only served the old raid is shown or offered. Off, as
## shipped, all is as it was.

const DATA := preload("res://content/config/raid_b_after.tres")
const SEEDS := 12


func after_each() -> void:
	BView.free_buried()


func _campaign(out: bool, seed_number: int = 2) -> BCampaignSession:
	var gs := BCampaignSession.new_campaign(seed_number)
	gs.netrun_fight = FwSeamConfigData.FIGHT_FOUR_WEDGE
	gs.old_raid_out = out
	return gs


func _crewed(out: bool, seed_number: int = 2) -> BCampaignSession:
	var gs := _campaign(out, seed_number)
	gs.move("op:GUNNER")
	gs.move("op:FIXER")
	gs.move("start")
	return gs


## Every word written below `from`.
func _words(from: Node) -> String:
	var out := PackedStringArray()
	for l: Label in from.find_children("*", "Label", true, false):
		out.append(l.text)
	return "\n".join(out)


func test_the_talents_left_out_are_those_that_do_nothing() -> void:
	var map := FwCampaignMapData.shipped()
	var fights := FwContent.shared()
	var pays: Dictionary = (load("res://content/config/b_cell_config.tres") as BCellConfigData).bench_talents
	var silent := PackedStringArray()
	for id: String in TalentWheel2.cfg().w2_talents:
		var row: FwPerkData = fights.perks[map.talents[id]]
		var in_fight := row.state == FwPerkData.STATE_FIGHT or row.kind == "SIGNATURE" or not row.adds_card.is_empty()
		# on the bench: credits and repairs count, experience no longer gives a level (`BLevels`)
		var on_bench := String((pays.get(id, {}) as Dictionary).get("effect", "")) in [BCellConfigData.BENCH_CREDITS, BCellConfigData.BENCH_REPAIR]
		if not in_fight and not on_bench and TalentW2Text.raid(id).is_empty():
			silent.append(id)
	silent.sort()
	assert_eq(silent, DATA.talents_out)


func test_the_draws_stay_and_only_silent_talents_go() -> void:
	var gone := 0
	for n in SEEDS:
		var was := _crewed(false, n + 1)
		var now := _crewed(true, n + 1)
		assert_eq(now.c.orng.get_state(), was.c.orng.get_state(), "the same dice for the crew")
		for i in was.c.crew.size():
			var id := was.c.crew[i].id
			assert_eq(now.c.crew[i].traits, was.c.crew[i].traits, "traits are drawn as before")
			for level in range(1, 5):
				was.c.crew[i].lv = level
				now.c.crew[i].lv = level
				var before := was.levels.offer(id)
				var after := now.levels.offer(id)
				assert_eq(after.size(), before.size())
				var names := after.map(func(e: Dictionary) -> String: return e["k"])
				for silent in DATA.talents_out:
					assert_false(names.has(silent))
					gone += 1 if before.any(func(e: Dictionary) -> bool: return e["k"] == silent) else 0
	assert_gt(gone, 0, "the switch had something to take away")


func test_the_pages_say_nothing_of_traits_and_weapons() -> void:
	for out: bool in [false, true]:
		var gs := _campaign(out)
		var first: BOperativeState = gs.c.cand[0]
		var trait_word: String = ContentText.t(gs.RK.traits[first.traits[0]], "display_name").to_upper()
		var weapon_word: String = ContentText.t(gs.RK.weapons[first.starters[0]], "display_name").to_upper()
		var start: BStartPairs = add_child_autofree(BStartPairs.new().setup(gs))
		assert_eq(_words(start).contains(trait_word), not out, "START: " + trait_word)
		assert_eq(_words(start).contains(weapon_word), not out, "START: " + weapon_word)
		gs = _crewed(out)
		var book: BRosterBook = add_child_autofree(BRosterBook.new())
		book.setup(gs)
		for old: String in ["WEAPONS", "TRAITS"]:  # with the old raid they stand there only where the wheel leaves room
			assert_false(out and _words(book).contains(old), "ROSTER, the crew: " + old)
		assert_eq(book.find_children("Job_*", "", true, false).size() == gs.c.crew.size() * 2, out, "ROSTER, both jobs of everybody in their place")
		var verbs := book.find_children("Verbs_*", "Control", true, false)
		book.call("_point_at", gs.c.crew[-1].id)
		assert_eq(verbs.filter(func(v: Control) -> bool: return v.visible).size(), 1, "BENCH and SELL only on the one under the pointer")
		book.open_op(gs.c.crew[0].id)
		assert_eq(book.find_children("Tag", "", true, false).size() > 0, not out, "ROSTER, their traits")
		assert_eq(_words(book).contains("WEAPONS"), not out, "ROSTER, their weapons")
		var archive: BDossierScreen = add_child_autofree(BDossierScreen.new())
		archive.embedded = true
		archive.gs = gs
		archive.refresh()
		for kind: String in [BDossierScreen.KIND_TRAITS, BDossierScreen.KIND_WEAPONS]:
			assert_eq(archive.find_child("Kind_" + kind.to_upper(), true, false) != null, not out, "ARCHIVE " + kind)
			assert_eq(archive.show_kind(kind), not out)
		assert_eq(archive.open_entry(BDossierScreen.KIND_WEAPONS, gs.RK.weapons.keys()[0]), not out)
		var silent := archive.rows(BDossierScreen.KIND_TALENTS).filter(func(r: Dictionary) -> bool: return String(r["name"]) in ["FAST LEARNER", "TRAINER"])
		assert_eq(silent.size(), 0 if out else 2, "ARCHIVE, talents")
		archive.show_section(BDossierScreen.SEC_CELL)
		assert_eq(_words(archive).contains("ARMORY"), not out)
		BView.free_buried()  # the pages turned away: in the game BGame does it


func test_the_classes_say_what_they_bring_to_the_raid_of_today() -> void:
	var rules: RaidBData = load(RaidBData.CONFIG_PATH)
	for cls: BClassData in TakeoverContent.shared().classes.values():
		for trap in rules.class_of(cls.proto_id).brings:
			assert_string_contains(cls.raid_role_text, String(rules.trap_titles[trap]).trim_suffix("S"))


func test_somebody_new_shows_both_jobs_and_which_one_nobody_does() -> void:
	for out: bool in [false, true]:
		var gs := _crewed(out)
		for cls: String in [gs.c.crew[0].cls, "SAPPER"]:  # one like ours, one of a kind we do not have
			gs.c.nr = [{"kind": "op", "id": cls, "price": 12, "roll": gs.roll_set(PackedStringArray([cls]))[0]}]
			var page: BNetrunRewardView = add_child_autofree(BNetrunRewardView.new())
			page.refresh(gs)
			assert_eq(page.find_children("Job_*", "", true, false).size(), 2 if out else 0)
			var raid := page.find_child("Job_RAID", true, false) as JobPrint
			if out:
				assert_eq(raid.nobody_of(gs), cls == "SAPPER", "%s in a raid" % cls)
			if cls == "SAPPER":
				assert_eq(page.find_child("Lack", true, false) != null, out, "the note is there where it is so")
	BView.free_buried()


func test_the_archive_shows_what_a_class_does_and_an_empty_frame_for_one_not_met() -> void:
	var gs := _crewed(true)
	var ours := gs.c.crew[0].cls
	gs.archive.mark(BArchiveLog.K_OPERATIVES, ours, BArchiveLog.OWNED)
	var page: BDossierScreen = add_child_autofree(BDossierScreen.new())
	page.embedded = true
	page.setup(gs)
	page.show_section(BDossierScreen.SEC_FILES)
	page.show_kind(BDossierScreen.KIND_OPERATIVES)
	var classes := page.rows(BDossierScreen.KIND_OPERATIVES)
	for i in classes.size():
		var id := String(classes[i]["id"])
		var cell := page.find_child("Entry_%d" % i, true, false)
		assert_not_null(cell, id + " is on the open pages")
		var met := page.status_of(BDossierScreen.KIND_OPERATIVES, id) != BArchiveLog.UNKNOWN
		var fights := cell.find_children("*", "JobPrint", true, false).filter(func(j: JobPrint) -> bool: return j.job == JobPrint.FIGHT)
		assert_eq(fights.size(), JobPrint.fights_of(id).size() if met else 0, id)
		assert_eq(cell.find_child("Unknown", true, false) == null, met, id)
	assert_true(JobPrint.fights_of(ours).has(JobPrint.fight_of(gs, gs.c.crew[0])), "ours is one of them")


## The mouse that plays read "RESONANCE / CT_STATIC / NECRO" for a next level, and BRINGS TO A RAID with nothing under it.
func test_the_roster_says_no_inner_name_and_what_everybody_brings() -> void:
	var inner := RegEx.create_from_string("[A-Z0-9]+_[A-Z0-9_]+")
	var gs := _crewed(true)
	for cls: String in TakeoverContent.shared().classes:
		if not gs.c.crew.any(func(o: BOperativeState) -> bool: return o.cls == cls):
			gs.add_op(cls, gs.roll_set(PackedStringArray([cls]))[0])
	var talents := TalentWheel2.cfg().w2_talents.keys()
	for i in gs.c.crew.size():
		gs.c.crew[i].offers = [talents.slice(i * 3, i * 3 + 3).map(func(k: String) -> Dictionary: return {"k": k})]
	var book: BRosterBook = add_child_autofree(BRosterBook.new())
	book.setup(gs)
	for o: BOperativeState in gs.c.crew:
		book.open_op(o.id)
		await get_tree().process_frame
		assert_null(inner.search(_words(book)), "%s: %s" % [o.cls, _words(book)])
		var cards := book.find_children("Brings_*", "Control", true, false).size() + book.find_children("Job_RAID", "Control", true, false).filter(
			func(n: Node) -> bool: return not n.is_queued_for_deletion()).size()
		assert_gt(cards, 0, "%s brings something" % o.cls)
		book.back()


func test_a_repair_says_how_much_it_gives() -> void:
	for hurt: int in [2, 9]:  # less than a repair gives, and more
		var gs := _crewed(true)
		gs.c.hq_hp = gs.c.hq_max - hurt
		gs.c.credits = 100
		gs.c.nr = [{"kind": "upg", "id": "repair", "price": 8}]
		gs.c.screen = BCampaignState.SCREEN_NRWARD
		var page: BNetrunRewardView = add_child_autofree(BNetrunRewardView.new())
		page.refresh(gs)
		var said := (page.find_child("Much", true, false) as Label).text
		var before := gs.c.hq_hp
		assert_true(gs.move("nr:take:0")["ok"])
		assert_eq(said, "+%d" % (gs.c.hq_hp - before))
	BView.free_buried()
