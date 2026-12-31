extends GutTest
## Merge of the visual/UI pass into main (DECISIONS "Merge: visual pass + H17-H19"): the docked subtitle pages long
## lines; the pause menu keeps its click-eating backdrop on the terminal panel; the new Options switches persist.
## (v2 port S10: the combat-scene sticker and wheel-clearance tests are gone with the wheel scene.)

var _text_scale_before: float = 1.0
var _legend_before: bool = true
var _log_before: bool = false
var _pad_before: bool = false

const LONG_LINE := "Runner, the compliance office has flagged your cell for audit. Keep the needle off the NULL slice, bank the Rack before the auditors land, and do not let the Heat climb past the next threshold or the whole district locks down for a week."


func before_all() -> void:
	_text_scale_before = Settings.text_scale
	_legend_before = Settings.map_legend
	_log_before = Settings.system_log


func before_each() -> void:
	AudioDirector.muted = true
	RunManager.save_slot = "gut_test_visual_merge"
	RunManager.scene_switching_enabled = false
	RunManager.delete_save()
	RunManager.reset()
	# The key hints are keyboard hints (a pad left active by an earlier script shows R3).
	_pad_before = Settings.pad_active
	Settings.set_pad_active(false)


func after_each() -> void:
	Settings.set_pad_active(_pad_before)
	if not is_equal_approx(Settings.text_scale, _text_scale_before):
		Settings.set_text_scale(_text_scale_before)
	if Settings.map_legend != _legend_before:
		Settings.set_map_legend(_legend_before)
	if Settings.system_log != _log_before:
		Settings.set_system_log(_log_before)
	Settings.reset_keybinds()
	Dialogue.clear()
	AudioDirector.muted = false
	RunManager.delete_save()
	DirAccess.remove_absolute(RunManager.profile_path())
	RunManager.save_slot = RunManager.DEFAULT_SLOT
	RunManager.reset()
	RunManager.scene_switching_enabled = true


func _frames(n: int = 4) -> void:
	for i in n:
		await get_tree().process_frame


## H20: the default dock (the old bottom bar moved to the top band) pages long lines to
## the lines that fit, so it never grows over a control.
func test_the_default_dock_pages_to_the_lines_that_fit() -> void:
	Dialogue.dock_bottom()
	assert_true(Dialogue.dock_lines >= 1, "paged")
	assert_true(Dialogue.pages_of(LONG_LINE).size() >= 2, "a long line is shown in pages")


func test_the_pause_menu_keeps_its_backdrop_behind_the_notebook() -> void:
	var menu: PauseMenu = add_child_autofree(PauseMenu.new())
	await _frames(2)
	var backdrop := menu.get_node("Backdrop") as ColorRect
	assert_not_null(backdrop, "H17 backdrop")
	assert_eq(backdrop.mouse_filter, Control.MOUSE_FILTER_STOP)
	assert_true(menu.get_children().any(func(c: Node) -> bool: return c is NotebookBook), "the menu is a page of the book (designer 31 Dec)")
	assert_false(menu.get_children().any(func(c: Node) -> bool: return c is CrtWindow), "no blue box")


func test_map_legend_and_system_log_round_trip() -> void:
	Settings.set_map_legend(not _legend_before)
	Settings.set_system_log(not _log_before)
	var d := Settings.to_dict()
	assert_eq(d["map_legend"], not _legend_before)
	assert_eq(d["system_log"], not _log_before)
	Settings.from_dict({})
	assert_true(Settings.map_legend, "default on")
	assert_false(Settings.system_log, "default off")
	Settings.from_dict(d)
	assert_eq(Settings.map_legend, not _legend_before)
	assert_eq(Settings.system_log, not _log_before)
