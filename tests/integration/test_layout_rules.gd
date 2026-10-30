extends GutTest
## Style rules (M4 acceptance): the Grid and HQ screens follow STYLE_GUIDE component rules that can be checked
## automatically (v2 port S10: the combat scene and the wheel timing tests are gone).

const HQ := "res://scenes/hq/hq_scene.tscn"


func before_each() -> void:
	AudioDirector.muted = true
	RunManager.save_slot = "gut_test"
	RunManager.scene_switching_enabled = false
	RunManager.delete_save()
	RunManager.reset()


func after_each() -> void:
	AudioDirector.muted = false
	RunManager.delete_save()
	RunManager.reset()
	RunManager.save_slot = RunManager.DEFAULT_SLOT
	RunManager.scene_switching_enabled = true


## Instantiates `path` inside a 1280x720 holder (the design canvas, TECH_SPEC 10).
func _open(path: String) -> Control:
	var holder: Control = add_child_autofree(Control.new())
	holder.size = Vector2(1280, 720)
	var scene: Control = load(path).instantiate()
	holder.add_child(scene)
	return scene


func _layout(_scene: Control) -> void:
	await wait_process_frames(2)


func test_hq_is_a_cyberdeck_and_the_grid_is_wireframe() -> void:
	# HQ-B (b) (designer, direction B): the HQ is the raid-band 3D city (wireframe world), the
	# Grid page folded into it; the crew are hand cards (photo prints), JACK IN the pink sticker.
	var hq := _open(HQ)
	await _layout(hq)
	hq.new_campaign(2)
	assert_false(hq.background.visible, "no cyberdeck room: the HQ is the city")
	assert_true(hq.wireframe.visible, "the HQ is the wireframe city")
	assert_not_null(hq._panel, "HQ panel")
	var found_poster := false
	var found_card := false
	var found_sticker := false
	for n in _descendants(hq._panel):
		found_poster = found_poster or n is HeatPoster
		found_card = found_card or n is CrewHandCard
		found_sticker = found_sticker or (n is VerbSticker and n.name == "Launch")
	# HQ-B (Q1): no WANTED poster: Heat is the top bar's gauge, its first slot.
	assert_false(found_poster, "no wanted poster on the page")
	assert_true(hq.hud.heat_gauge.is_visible_in_tree() and hq.hud.heat_gauge.get_index() == hq.hud.menu_button.get_index() + 2, "the HEAT gauge first after the Menu button and its chip (D-UX3)")
	assert_true(found_card, "the crew as hand cards")
	assert_true(found_sticker, "JACK IN sticker")
	hq.show_grid()
	assert_eq(hq.panel_name, "hq", "the Grid is the HQ")
	assert_true(hq.wireframe.visible, "the Grid is wireframe")
	assert_false(hq.background.visible)
	# H20: the plan note and the Site list gave way to the picked Site's card.
	# B4 (review section c): a corporate Site's card is its decrypted holo file; the Cell's own
	# nodes keep their terminal.
	var picked: Node = hq._panel.find_child("SelectedSite", true, false)
	assert_true(picked is SiteHoloCard or picked is TerminalWindow, "the selected Site's card in the card column")


func _descendants(node: Node) -> Array[Node]:
	var out: Array[Node] = []
	for c in node.get_children():
		out.append(c)
		out.append_array(_descendants(c))
	return out




func test_system_log_strip_shows_only_when_toggled_in_options() -> void:
	var was: bool = Settings.system_log
	Settings.system_log = false
	var scene := _open(HQ)
	await _layout(scene)
	assert_false(scene._log.is_visible_in_tree(), "log strip hidden by default")
	Settings.set_system_log(true)
	assert_true(scene._log.is_visible_in_tree(), "log strip shown when turned on")
	Settings.set_system_log(was)
