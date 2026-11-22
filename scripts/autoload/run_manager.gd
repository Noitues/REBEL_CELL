extends Node
## RunManager autoload: the content context (config + lookup), the ProfileState, the save-slot paths and the
## scene-change gate. G5B (2026-11-21): the old campaign / netrun owner (CampaignState, NetrunSession, the raid
## and tide fights, the jack links) retired with the old shell; Campaign B keeps its own state (BCampaignSession,
## BCampaignSave) and only reads the context and the profile from here (TECH_SPEC §3, §8).

const DEFAULT_SLOT := "current"
## Save slots whose name starts with this keep a private profile (the GUT tests use it).
const TEST_SLOT_PREFIX := "gut_"
## The `--demo-*` screenshot shortcuts' slots ("demo"): private profile too, so a capture
## never bumps the player's campaign count or unlocks (H20).
const DEMO_SLOT_PREFIX := "demo"
const DEFAULT_CORPORATION := &"solace"

var profile: ProfileState = ProfileState.new()
var resolver: GameContext = null  # the content + config context
## Save slot name; tests use their own so they never touch a player's save.
var save_slot: String = DEFAULT_SLOT
## Tests switch this off so scene changes never replace the test runner.
var scene_switching_enabled: bool = true

var profile_state: RefCounted:
	get:
		return profile


func _ready() -> void:
	if resolver == null and ContentRegistry.config != null:
		resolver = _make_context()
	load_profile()


func save_path() -> String:
	return SaveService.campaign_path(save_slot)


## The profile file: one for every campaign slot (GDD 3.4: unlocks carry across
## campaigns). Test and demo slots (is_private_slot) keep a private profile so tests and
## screenshot runs never touch the player's.
func profile_path() -> String:
	return _slot_profile_path(save_slot) if is_private_slot(save_slot) else SaveService.profile_path()


## Slots with their own profile file: the GUT tests' and the `--demo-*` shortcuts'.
static func is_private_slot(slot: String) -> bool:
	return slot.begins_with(TEST_SLOT_PREFIX) or slot.begins_with(DEMO_SLOT_PREFIX)


func _slot_profile_path(slot: String) -> String:
	return SaveService.save_dir.path_join("profile_%s.json" % slot)


func has_save() -> bool:
	return SaveService.has_save(save_path())


## Reloads the profile (files stay).
func reset() -> void:
	load_profile()


func config() -> CampaignConfigData:
	_ensure_resolver()
	return resolver.config


func lookup() -> ContentLookup:
	_ensure_resolver()
	return resolver.lookup


func delete_slot(slot: String) -> void:
	SaveService.delete_save(SaveService.campaign_path(slot))


## Closing the window releases the jack-in prewarm and the city views' async builds before shutdown (exit crash 139).
func _exit_tree() -> void:
	CityPrewarm.finish_all()
	CityView3D.finish_jobs()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_profile()


func quit_game() -> void:
	save_profile()
	if scene_switching_enabled:
		get_tree().quit()


func save_profile() -> Error:
	return SaveService.save_dict(profile_path(), {"profile": profile.to_dict()})


func load_profile() -> void:
	load_profile_from(profile_path(), _slot_profile_path(save_slot))


## Loads the profile at `path`, or `legacy` (a per-slot profile from before H12) when
## `path` is missing, or a fresh profile.
func load_profile_from(path: String, legacy: String) -> void:
	if not SaveService.has_save(path) and SaveService.has_save(legacy):
		path = legacy
	if SaveService.has_save(path):
		var data := SaveService.load_dict(path)
		profile = ProfileState.from_dict(data.get("profile", {}))
	else:
		profile = ProfileState.new()


## Deletes the slot's campaign (and a test slot's private profile; the shared profile stays).
func delete_save() -> void:
	SaveService.delete_save(save_path())
	if is_private_slot(save_slot):
		SaveService.delete_save(profile_path())


# --- Scenes ----------------------------------------------------------------------------------

func change_scene(scene_path: String) -> void:
	# ANIM-R1 M1: one scene change per frame (two presses in one frame ask once).
	if scene_switching_enabled and _changed_frame == Engine.get_process_frames():
		return
	_changed_frame = Engine.get_process_frames()
	SignalBus.scene_change_requested.emit(scene_path)
	if scene_switching_enabled:
		get_tree().change_scene_to_file(scene_path)


## The process frame the last scene change was asked on (ANIM-R1 M1).
var _changed_frame: int = -1


## ANIM-R1 M1: true while a scene change is under way: every scene-changing action does nothing then.
func scene_change_pending() -> bool:
	return Fx.transitioning()


func _ensure_resolver() -> void:
	if resolver == null:
		resolver = _make_context()


## The game context (the registry content and config).
static func _make_context() -> GameContext:
	return GameContext.new(ContentRegistry.config, ContentLookup.new().add_registry(ContentRegistry))
