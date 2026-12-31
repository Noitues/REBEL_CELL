extends GutTest
## Slice S8b flow test (CP-001.1): the Campaign B menu on a real seeded session: NEW CAMPAIGN emits the seed shown,
## SAVE then LOAD hands up a session with the same digest, a save of an older format and a missing save are refused
## in words, RESTART THIS FIGHT appears inside a fight and hands up the fight from its first move, QUIT and RESUME
## emit; the title menu (no session) offers no save; the panel fits 1280 x 720 at text 1.0.

const SCENE := "res://scenes/b/b_menu.tscn"
const VIEW := Vector2(1280, 720)
const PATH := "user://s8b_menu_flow_test.save"
const GOLDEN := "res://tools/proto_web/export/golden_port/campaigns/01_seed2_won.json"

var got: Array = []


func after_each() -> void:
	BView.free_buried()
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func _moves() -> Array:
	return (JSON.parse_string(FileAccess.get_file_as_string(GOLDEN)) as Dictionary)["moves"]


func _session(n: int) -> BCampaignSession:
	var g := BCampaignSession.new_campaign(2)
	for m in _moves().slice(0, n):
		g.move(String(m))
	return g


func _mount(g: BCampaignSession) -> BMenuScreen:
	var s := (load(SCENE) as PackedScene).instantiate() as BMenuScreen
	s.save_path = PATH
	var holder := Control.new()
	holder.size = VIEW
	add_child_autofree(holder)
	holder.add_child(s)
	s.setup(g)
	got.clear()
	s.loaded.connect(func(x: BCampaignSession) -> void: got.append(x))
	return s


func _press(s: BMenuScreen, id: String) -> void:
	assert_true(s.buttons.has(id), "the menu has %s" % id)
	if s.buttons.has(id):
		(s.buttons[id] as Button).pressed.emit()


func test_save_load_and_refusals() -> void:
	var g := _session(60)
	var s := _mount(g)
	_press(s, "load")
	assert_true(s.note_refused and s.note == tr("No save found."), s.note)
	_press(s, "save")
	assert_false(s.note_refused, "saved: %s" % s.note)
	_press(s, "load")
	assert_eq(got.size(), 1, "the loaded session is handed up")
	if got.size() == 1:
		assert_eq(RaidDigest.canon(BRaidState.normalize((got[0] as BCampaignSession).digest())), RaidDigest.canon(BRaidState.normalize(g.digest())), "same campaign")
	var d: Dictionary = BCampaignSave.save(g)
	d["version"] = BCampaignSave.MIGRATE_FROM - 1  # SY28: format 7 now migrates; older than MIGRATE_FROM is refused
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string(BCampaignSave.to_text(d))
	f.close()
	_press(s, "load")
	assert_eq(got.size(), 1, "an old save is not handed up")
	assert_true(s.note_refused and s.note.contains("older version"), "the refusal in words: %s" % s.note)


func test_new_campaign_restart_quit_and_resume() -> void:
	var mv: Array = _moves()
	var g := _session(mv.find("end", 10))
	assert_eq(g.c.screen, BCampaignState.SCREEN_FIGHT, "inside the first fight")
	var s := _mount(g)
	watch_signals(s)
	await get_tree().process_frame
	var view := Rect2(Vector2.ZERO, VIEW)
	for k in ["resume", "new", "save", "load", "quit", "restart"]:
		assert_true(s.buttons.has(k) and view.encloses((s.buttons[k] as Button).get_global_rect()), "%s inside the screen" % k)
	assert_eq(int(s.seed_box.value), g.c.seed, "the field shows the campaign seed, as the header chip does")
	s.seed_box.value = 4242
	_press(s, "new")
	assert_signal_emitted_with_parameters(s, "new_campaign", [4242])
	_press(s, "replay")
	assert_signal_emitted_with_parameters(s, "new_campaign", [g.c.seed])
	_press(s, "restart")
	assert_eq(got.size(), 1, "the restarted fight is handed up")
	if got.size() == 1:
		var r: BCampaignSession = got[0]
		assert_eq(r.c.screen, BCampaignState.SCREEN_FIGHT, "back at the start of the fight")
		assert_eq(r.inputs.size(), g.restart_at, "replayed up to the fight's first move")
	_press(s, "resume")
	assert_signal_emitted(s, "closed")
	_press(s, "quit")
	assert_signal_emitted(s, "quit_requested")


func test_title_menu_without_a_campaign() -> void:
	var s := _mount(null)
	assert_false(s.buttons.has("save") or s.buttons.has("resume") or s.buttons.has("restart"), "nothing to save or resume")
	assert_true(s.buttons.has("new") and s.buttons.has("load") and s.buttons.has("quit"))
	assert_eq(int(s.seed_box.value), 1)
