extends GutTest
## TITLE1: the Campaign B title reads its save chip and PROFILE from the save's own digest (BTitleSummary: pure; a foreign,
## older or broken file gives {}), and the one flow test of the screen: BREACH needs a save, SIMULATE is disabled (no
## tutorial in the slice), the MORE rows with no screen are disabled and carry no key hint, OVERTHROW starts the seed.

const SCENE := "res://scenes/b/b_game.tscn"
const SAVE := "user://gut_title1.save"
const SEED := 11

var game: BGame = null


func before_each() -> void:
	_rm()
	game = add_child_autofree(load(SCENE).instantiate())
	game.save_path = SAVE
	game.show_title()


func after_each() -> void:
	_rm()


func _rm() -> void:
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))


func _save_text() -> String:
	var gs: BCampaignSession = BCampaignSession.new_campaign(SEED, null, null, BCitySource.maker())
	return BCampaignSave.to_text(BCampaignSave.save(gs))


func test_summary_reads_the_digest() -> void:
	var s: Dictionary = BTitleSummary.of_text(_save_text())
	assert_eq(int(s["seed"]), SEED)
	assert_eq(int(s["heat"]), 0)
	assert_eq(int(s["raids"]), 0)
	assert_gt(int(s["hq_max"]), 0, "the HQ integrity comes from the digest")


func test_summary_refuses_what_is_not_a_save_of_this_build() -> void:
	assert_eq(BTitleSummary.of_text("[]"), {})
	assert_eq(BTitleSummary.of_text("{\"kind\": \"other\"}"), {})
	var d: Dictionary = BCampaignSave.from_text(_save_text())
	d["version"] = BCampaignSave.MIGRATE_FROM - 1  # SY28: format 7 now migrates; older than MIGRATE_FROM is refused
	assert_eq(BTitleSummary.of_text(BCampaignSave.to_text(d)), {}, "an older save shows as no save")
	assert_eq(BTitleSummary.of_file("user://gut_title1_missing.save"), {})


func test_claimed_sites_are_counted_by_state() -> void:
	assert_eq(BTitleSummary.claimed_in("a:claimed:0,b:open:0,c:claimed:1,d:locked:0"), 2)
	assert_eq(BTitleSummary.claimed_in(""), 0)


func test_title_without_a_save() -> void:
	var t: Control = game.view
	assert_eq(t.get_script().resource_path, "res://scripts/ui/b/b_title_view.gd")
	assert_true((t.get("verbs")[&"breach"] as Button).disabled, "BREACH needs a save")
	assert_eq((t.get("verbs") as Dictionary).keys(), [&"breach", &"overthrow"], "two verbs: the tutorial is dropped")
	assert_false((t.get("verbs")[&"overthrow"] as Button).disabled)
	assert_eq(t.call("live_more_rows"), PackedStringArray(["logs", "options", "quit"]), "only the rows with a screen are live")
	for id in ["codex", "stats"]:
		assert_false((t.get("more_rows") as Dictionary).has(id), "%s has no screen in Campaign B: no row (OPTS1)" % id)
	assert_null(t.find_child("ProfileTags", true, false), "no save, no profile")
	assert_null(t.find_child("SaveLine", true, false), "no save, no line under BREACH")
	assert_null(t.find_child("NewCampaign", true, false), "stickers alone: no CRT chip beside OVERTHROW")
	assert_false(t.call("press_continue"), "no save to continue")


func test_title_with_a_save_continues_it() -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	f.store_string(_save_text())
	f.close()
	game.show_title()
	var t: Control = game.view
	assert_false((t.get("verbs")[&"breach"] as Button).disabled)
	assert_not_null(t.find_child("ProfileTags", true, false), "the profile of the save")
	assert_null(t.find_child("SaveLine", true, false), "only a slot is named there, this save lies in none")
	assert_null(t.find_child("Continue", true, false), "stickers alone: no CRT chip beside BREACH")
	t.call("confirm_quit")
	var q := t.get("_confirm") as ConfirmDialog
	assert_true(q.yes_button is VerbSticker and q.no_button is VerbSticker, "the quit dialog is two stickers")
	q.queue_free()
	t.set("_confirm", null)
	assert_true(t.call("press_continue"))
	assert_eq(game.gs.c.seed, SEED)


func test_overthrow_starts_the_seed_that_is_chosen() -> void:
	var t := game.view as BTitleView
	t.press_new()
	assert_eq(t.page_name, BTitleView.NEW)
	t.choices.city_seed.step(SEED - 1 - t.choices.city_seed.index)
	t.choices.start.pressed.emit()
	assert_eq(game.gs.c.seed, SEED)


func test_a_campaign_that_cannot_be_taken_up_says_why_on_its_own_paper() -> void:
	var t := game.view as BTitleView
	t.refused[2] = "This save cannot be loaded."
	t.show_slots()
	var page := t.find_child("SlotsPage", true, false) as SlotsPage
	var said := page.files.map(func(f: SlotFile) -> String: return String(f.summary.get("unreadable", "")))
	assert_eq(said[1], "This save cannot be loaded.")
	assert_eq(said[0], "")
	assert_null(page.files[1].load_button, "it cannot be pressed again")
	assert_not_null(page.files[1].delete_button)
	assert_eq((page.files[1].find_child("Says", true, false) as Label).text, "This save cannot be loaded.")


func test_the_page_of_choices_opens_once() -> void:
	var t := game.view as BTitleView
	t.press_new()
	t._leave()  # START pressed while the camera is still landing
	t._open_choices()  # and now it lands
	assert_eq(t.page_name, BTitleView.FLIGHT, "it does not come back over the campaign that begins")
	t.show_main()
	t.press_new()
	assert_eq(t.page_name, BTitleView.NEW, "the next time it opens again")
