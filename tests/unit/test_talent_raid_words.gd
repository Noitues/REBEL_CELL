extends GutTest
## The pages of the campaign say what a talent does on a netrun and in the raid we play, not in the one before it.

const RULES := preload("res://content/config/raid_b.tres")
## Said by nothing in the raid of today.
const OF_OLD := ["weapon", "barricade", "kills", "splash", "armor", "tick"]


func test_every_talent_says_what_the_raid_does_with_it() -> void:
	for t in RULES.talents:
		assert_ne(TalentW2Text.raid(t.id), "", t.id)
	for id in RULES.minors:
		assert_false(TalentW2Text.raid(id).contains("{"), id)
	for id: String in TalentWheel2.cfg().w2_talents:
		for word: String in OF_OLD:
			assert_false(TalentW2Text.raid(id).contains(word), "%s: %s" % [id, TalentW2Text.raid(id)])
	assert_eq(TalentW2Text.raid("SIGNAL"), "JAM holds 5 steps longer where they are posted.")
	assert_ne(TalentW2Text.raid("PACK"), "", "one for the whole crew")
	assert_eq(TalentW2Text.raid("COMBO"), "", "does nothing there")


func test_roster_and_archive_say_it() -> void:
	var gs := BCampaignSession.new_campaign(2)
	gs.move("op:GUNNER")
	gs.move("op:FIXER")
	gs.move("start")
	var want := TalentW2Text.raid("VETHANDS")
	var book: BRosterBook = autofree(BRosterBook.new())
	book.setup(gs)
	var gunner: BOperativeState = gs.c.crew.filter(func(o: BOperativeState) -> bool: return o.cls == "GUNNER")[0]
	var leaves: Array = book.circuit_groups(gunner)[0]["leaves"]
	assert_true(leaves.any(func(l: Dictionary) -> bool: return String(l["tip"]).contains(want)), "ROSTER")
	var archive: BDossierScreen = autofree(BDossierScreen.new())
	archive.gs = gs
	var rows := archive.rows(BDossierScreen.KIND_TALENTS)
	assert_true(rows.any(func(r: Dictionary) -> bool: return String(r["text"]).contains(want)), "ARCHIVE")
	assert_true(rows.any(func(r: Dictionary) -> bool: return String(r["text"]).contains(TalentW2Text.raid("AFTER"))), "one that only the wheel has")


func test_a_cross_trained_one_says_the_card_it_puts_in_the_deck() -> void:
	var fights := FwContent.shared()
	var map := FwCampaignMapData.shipped()
	var seen := 0
	for id: String in TalentWheel2.cfg().w2_talents:
		if TalentWheel2.cross_of(id) == "":
			continue
		var card: String = (fights.perks[map.talents[id]] as FwPerkData).adds_card
		assert_eq(TalentW2Text.netrun(id), "Puts one %s in your deck." % fights.cards[card].display_name, id)
		seen += 1
	assert_eq(seen, 12)
