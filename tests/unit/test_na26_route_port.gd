extends GutTest
## NA-26: the street route is the netrun's route page; GRID VIEW is the zoom-out (designer D6): up from the street to the World's city and
## back down, with no game state changed (on the fallback page still the City Grid page with its ROUTE VIEW); a run whose street cannot be derived falls back to the
## transit list page. Headless.

const NETRUN := "res://scenes/netrun_map/netrun_scene.tscn"
const SCRIPT := preload("res://scripts/ui/netrun_scene.gd")

var _scene: Control = null


func before_each() -> void:
	Motion.force_live = false
	AudioDirector.muted = true
	RunManager.save_slot = "gut_na26_port"
	RunManager.scene_switching_enabled = false
	RunManager.delete_save()
	RunManager.reset()
	CityBakeCache.shutdown()
	var holder: Control = add_child_autofree(Control.new())
	holder.size = Vector2(1280, 720)
	_scene = load(NETRUN).instantiate()
	holder.add_child(_scene)
	_scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	RunManager.new_campaign(1)


func after_each() -> void:
	SCRIPT.force_street_error = ""
	CityBakeCache.shutdown()
	AudioDirector.muted = false
	RunManager.delete_save()
	DirAccess.remove_absolute(RunManager.profile_path())
	RunManager.save_slot = RunManager.DEFAULT_SLOT
	RunManager.reset()
	RunManager.scene_switching_enabled = true


func test_zoom_out_to_the_grid_and_back_changes_no_state() -> void:
	_scene.start_run(1)
	await get_tree().process_frame
	assert_not_null(_scene.street_view, "the street page")
	while not _scene.street_view.rig.is_prepared() or _scene.street_view.entry_active:
		await get_tree().process_frame
	var s := RunManager.netrun
	var before := s.state_hash()
	var campaign_before := RunManager.campaign.state_hash()
	var zoom := _scene._panel.find_child("GridZoom", true, false) as Button
	assert_not_null(zoom, "GRID VIEW is on the street page")
	zoom.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	var up: RunCityLook = _scene.city_look
	assert_not_null(up, "up over the city")
	assert_not_null(_scene.street_view, "the street stays where it is: one city, one camera")
	assert_null(_scene.city_overlay, "no page of its own")
	up.go_back()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_null(_scene.city_look, "down again")
	assert_not_null(_scene.street_view, "back on the street")
	assert_eq(s.state_hash(), before, "the zoom is a view: the run is unchanged")
	assert_eq(RunManager.campaign.state_hash(), campaign_before)
	assert_eq(_scene.street_view.run_state()["options"].size(), s.available_nodes().size(), "the same choices")


func test_without_a_street_the_transit_page_lists_the_choices_and_zooms_too() -> void:
	SCRIPT.force_street_error = "test seam: no street"
	_scene.start_run(1)
	await get_tree().process_frame
	assert_null(_scene.street_view)
	assert_null(_scene.city_overlay, "no 2D route map on the fallback page")
	var buttons: Array = _scene._route_buttons
	assert_eq(buttons.size(), RunManager.netrun.available_nodes().size(), "one list row per choice")
	var zoom := _scene._panel.find_child("GridZoom", true, false) as Button
	zoom.pressed.emit()
	await get_tree().process_frame
	assert_true(_scene.city_overlay is CityMapOverlay, "GRID VIEW works from the fallback too")
	var back := _scene._panel.find_child("GridZoom", true, false) as Button
	assert_eq(back.text, "ROUTE VIEW", "the same button zooms back")
