extends GutTest
## ART-0 S0 (DECISIONS "Art direction — ART-0 names pass, part 1 + saves folder", ruling 5):
## a run from source saves under the project's git-ignored `saves/` folder (with a
## `.gdignore`), an exported build under `user://saves`; finished combats once wrote replays
## (v2 port S10: the wheel replay tests are gone); a save of another version is refused
## through the "can't load" path. GUT runs keep their own per-process folders.

const SaveServiceScript := preload("res://scripts/autoload/save_service.gd")

var _saves: Node
var _cfg: CampaignConfigData
## This run's own scratch folders (by process id).
var _src: String = "user://gut_saves_src_%d" % OS.get_process_id()
var _replays: String = "user://gut_replays_%d" % OS.get_process_id()


func before_each() -> void:
	_cfg = CombatFixture.config()
	_saves = autofree(SaveServiceScript.new())


func after_each() -> void:
	SaveServiceScript._remove_tree(_src)
	SaveServiceScript._remove_tree(_replays)


func test_a_run_from_source_saves_in_the_project_folder_and_an_export_in_user() -> void:
	assert_eq(_cfg.save_dir_source, "res://saves", "the project's own folder (git ignores /saves/)")
	assert_eq(_cfg.save_dir_export, "user://saves")
	assert_eq(SaveServiceScript.base_dir_for(_cfg, true), _cfg.save_dir_source, "source run")
	assert_eq(SaveServiceScript.base_dir_for(_cfg, false), _cfg.save_dir_export, "exported build")
	assert_true(SaveServiceScript.is_source_run(), "the suite runs from source")
	assert_eq(_saves.root_dir, _cfg.save_dir_source, "so its root is the project folder")
	# A GUT run keeps its per-process folder (outside the project).
	assert_true(String(_saves.save_dir).begins_with(_cfg.save_dir_export), "a test run never writes into the project")
	assert_true(FileAccess.get_file_as_string("res://.gitignore").contains("/saves/"), "git ignores the folder")


func test_the_source_folder_gets_a_gdignore_when_it_is_made() -> void:
	var svc: Node = autofree(SaveServiceScript.new())
	var cfg: CampaignConfigData = _cfg.duplicate()
	cfg.save_dir_source = _src
	svc.config = cfg
	assert_eq(svc.save_dict(_src.path_join("x.json"), {"k": 1}), OK)
	assert_true(FileAccess.file_exists(_src.path_join(SaveServiceScript.GDIGNORE_FILE)), "Godot never imports the saves")
	assert_false(FileAccess.file_exists(_replays.path_join(SaveServiceScript.GDIGNORE_FILE)), "only under the source folder")


func test_a_save_of_an_older_version_is_refused_without_a_crash() -> void:
	assert_eq(SaveServiceScript.SAVE_VERSION, 5, "N8 bumped it to 3 (status stacks), N12 to 4 (slot sizes), NA-12 to 5 (city seed); nothing before v2 migrates")
	assert_eq(_saves._migrations.keys(), [2, 3, 4], "the v2 -> v3 step (N8), v3 -> v4 (N12) and v4 -> v5 (NA-12)")
	var slot := "gut_old_%d" % OS.get_process_id()
	var path := SaveService.campaign_path(slot)
	assert_eq(SaveService.ensure_dir(path.get_base_dir()), OK)
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": 1, "corporation_id": "solace", "campaign": {"heat": 5}}))
	f.close()
	assert_eq(SaveService.load_dict(path), {}, "refused")
	assert_push_error("no migration from version 1")
	assert_eq(RunManager.slot_summary(slot), {}, "the title screen shows it as empty")
	assert_push_error("no migration from version 1")
	var before := RunManager.save_slot
	RunManager.save_slot = slot
	assert_false(RunManager.resume(), "and CONTINUE can't load it")
	assert_push_error("no migration from version 1")
	RunManager.save_slot = before
	SaveService.delete_save(path)
