extends Control
## Films the doors of the joined game with saves of its own: the title and what leads from it and back. Only presses a player has.
##   bash tools/cloud/render.sh <out.avi> 20 res://tools/transition_lab/b_doors_lab.tscn -- new | city | run | room | slots | lost | won | next | again

const DIR := "user://doors_lab"
const SEED := 2
const LOOK := 1.2
const LONGEST := 90.0

var game := BGame.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	BJumpDriver.enable()
	var at := ProjectSettings.globalize_path(DIR)
	DirAccess.make_dir_recursive_absolute(at)
	for f in DirAccess.get_files_at(at):
		DirAccess.remove_absolute(at.path_join(f))
	var what := "new"
	for a in OS.get_cmdline_user_args():
		if has_method("_" + a):
			what = a
	game.slots = BSaveSlots.new(DIR)
	game.save_path = game.slots.path_of(1)
	game.session_log_on = false
	var saves := {"new": [""], "slots": ["netrun", "end", ""], "city": ["map"], "run": ["netrun"], "room": ["fight"], "lost": ["end"], "won": ["end"], "next": ["end"], "again": ["fight"]}
	for i in saves[what].size():
		if saves[what][i] != "":
			_put(i + 1, saves[what][i], 0 if what == "won" else 99)
	add_child(game)
	game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await _wait(LOOK * 2.0)
	await call("_" + what)
	await _wait(LOOK * 2.0)
	get_tree().quit()


## The save of a campaign its pilot has played to `screen`; `lose_boss`: how often the boss wins.
func _put(slot: int, screen: String, lose_boss: int) -> void:
	var bot := BCampaignBot.new()
	bot.enable()
	bot.lose_boss = lose_boss
	bot.gs = BCampaignSession.new_campaign(SEED)
	for i in BJumpDriver.MAX_MOVES:
		if bot.gs.c.screen == screen:
			break
		bot.gs.move(bot.next_move(""))
	BSaveFile.write_atomic(game.slots.path_of(slot), BCampaignSave.to_text(BCampaignSave.save(bot.gs)))


func _title() -> BTitleView:
	return game.view as BTitleView


func _new() -> void:
	(_title().verbs[BTitleView.VERB_OVERTHROW] as VerbSticker).pressed.emit()
	await _until(func() -> bool: return _title().page_name == BTitleView.NEW)
	await _wait(LOOK * 2.0)
	_title().choices.start.pressed.emit()
	await _flown()


func _breach() -> void:
	(_title().verbs[BTitleView.VERB_BREACH] as VerbSticker).pressed.emit()
	await _flown()
	await _wait(LOOK * 2.0)


func _home() -> void:
	WorldPanels.first_of(&"leave").call()
	await _flown()


func _city() -> void:
	await _breach()
	await _home()


func _run() -> void:
	await _breach()
	await _home()


func _room() -> void:
	await _breach()
	await _wait(LOOK * 2.0)
	await _home()


func _slots() -> void:
	_title().show_slots()
	await _wait(LOOK * 3.0)
	_title().confirm_delete(2)
	await _wait(LOOK * 2.0)
	_title()._confirm.decline()
	await _wait(LOOK)
	_title().load_slot(1)
	await _flown()


func _lost() -> void:
	_title().show_slots()
	await _wait(LOOK)
	_title().load_slot(1)
	await _until(func() -> bool: return game.view is BEndPage and (game.view as BEndPage).view.file != null)
	await _wait(LOOK * 6.0)
	(game.view as BEndPage).title_pressed.emit()
	await _flown()


func _won() -> void:
	await _lost()


func _next() -> void:
	_title().load_slot(1)
	await _until(func() -> bool: return game.view is BEndPage and (game.view as BEndPage).view.file != null)
	await _wait(LOOK * 5.0)
	(game.view as BEndPage).new_pressed.emit()
	await _flown()
	await _until(func() -> bool: return _title().page_name == BTitleView.NEW)


func _again() -> void:
	await _breach()
	await _wait(LOOK * 2.0)
	WorldPanels.first_of(&"restart_campaign").call()
	await _until(func() -> bool: return not game.loading())
	await _flown()


func _flown() -> void:
	await _until(func() -> bool: return RunBridge.under_way() != null)
	await _until(func() -> bool: return RunBridge.under_way() == null)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _until(there: Callable) -> void:
	var t := 0.0
	while not there.call() and t < LONGEST:
		t += get_process_delta_time()
		await get_tree().process_frame
