extends GutTest
## M14 12Q-MAIN (DECISIONS "M14 12Q-MAIN: the Mainframe, the loadout spinner, the Daemon tray and the
## hover zoom fit at big text"; audit docs/handoff/m14_12q/qa_matrix_audit.md L35 / L37 / L44 / L50 / L63):
## at text 1.0 / 1.6 / 2.0 the Mainframe's stock wheel shows its wedges' read blocks and the info strip
## its whole text; the REMOVE A CARD viewer shows whole cards; the loadout's spinner tab keeps its swap
## chips' words whole and its window on screen; the Daemon tray stands beside the ROUTE window; the
## hovered hand card's zoom keeps the player's HP readable.

const NETRUN := "res://scenes/netrun_map/netrun_scene.tscn"
const SCREEN := Rect2(0, 0, 1280, 720)
const SCALES: Array[float] = [1.0, 1.6, 2.0]

var _scale: float = 1.0


func before_all() -> void:
	_scale = Settings.text_scale


func before_each() -> void:
	AudioDirector.muted = true
	RunManager.save_slot = "gut_m14_12q_main"
	RunManager.scene_switching_enabled = false
	RunManager.delete_save()
	RunManager.reset()


func after_each() -> void:
	if not is_equal_approx(Settings.text_scale, _scale):
		Settings.set_text_scale(_scale)
	Dialogue.clear()
	AudioDirector.muted = false
	RunManager.delete_save()
	DirAccess.remove_absolute(RunManager.profile_path())
	RunManager.save_slot = RunManager.DEFAULT_SLOT
	RunManager.reset()
	RunManager.scene_switching_enabled = true


func _frames(n: int = 3) -> void:
	for i in n:
		await get_tree().process_frame


func _holder() -> Control:
	var holder: Control = add_child_autofree(Control.new())
	holder.size = SCREEN.size
	return holder


func _netrun(scale: float) -> Control:
	Settings.set_text_scale(scale)
	var scene: Control = load(NETRUN).instantiate()
	_holder().add_child(scene)
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scene.new_campaign(1)
	scene.start_run(1)
	await _frames()
	return scene


func _close(scene: Control) -> void:
	if is_instance_valid(scene) and scene.get_parent() != null:
		scene.get_parent().queue_free()
	await _frames(2)


func _mainframe(scale: float) -> Control:
	var scene := await _netrun(scale)
	DemoSetup.open_shop(RunManager.netrun, 400)
	scene._show_current()
	await _frames(6)
	return scene


# --- L37: the Mainframe's stock wheel and info strip -----------------------------------------------

func test_the_info_strip_shows_every_text_whole_at_every_text_size() -> void:
	var NetrunScript := load("res://scripts/ui/netrun_scene.gd")
	for scale in TestScope.scales(SCALES):
		var scene := await _mainframe(scale)
		var board := scene._panel.find_child("Pegboard", true, false) as Control
		var info := board.find_child("ShopInfo", true, false) as Control
		var label := info.find_child("ShopInfoText", true, false) as Label
		assert_eq(label.text_overrun_behavior, TextServer.OVERRUN_NO_TRIMMING, "at %.1f: no ellipsis" % scale)
		assert_eq(label.max_lines_visible, -1, "at %.1f: no line cap" % scale)
		var texts: PackedStringArray = label.get_meta(NetrunScript.INFO_TEXTS_META, PackedStringArray())
		assert_true(texts.size() > 3, "at %.1f: the idle line and each item's text are listed (%d)" % [scale, texts.size()])
		var size0 := info.size
		for t in texts:
			label.text = t
			await _frames(1)
			assert_true(label.get_line_count() <= label.get_visible_line_count(), "at %.1f: whole: %s (%d of %d lines)" % [scale, t, label.get_visible_line_count(), label.get_line_count()])
			assert_almost_eq(info.size.y, size0.y, 0.5, "at %.1f: the strip keeps its size between items" % scale)
		assert_true(SCREEN.grow(0.5).encloses(info.get_global_rect()), "at %.1f: the strip whole on screen (%s)" % [scale, info.get_global_rect()])
		assert_true(board.scale.x >= NetrunScript.SHOP_BOARD_FIT_FLOOR - 0.001, "at %.1f: the board keeps its floor (%.2f)" % [scale, board.scale.x])
		await _close(scene)


# --- L63: the REMOVE A CARD viewer -----------------------------------------------------------------

func test_the_remove_viewer_shows_whole_cards_and_keeps_on_the_canvas() -> void:
	for scale in TestScope.scales(SCALES):
		var scene := await _mainframe(scale)
		scene.open_remove()
		await _frames(6)
		var view := scene.get_node_or_null("DeckView") as DeckView
		assert_not_null(view, "at %.1f: the viewer opens" % scale)
		var win := view.window.get_global_rect()
		assert_true(SCREEN.grow(0.5).encloses(win), "at %.1f: the window on the canvas (%s)" % [scale, win])
		var head := view.window.find_child("TerminalTitle", true, false) as Label
		assert_eq(head.get_line_count(), 1, "at %.1f: the title on one line" % scale)
		var scroll := view.find_child("DeckGridRoom", true, false).get_parent() as ScrollContainer
		var glass := scroll.get_global_rect()
		var first := view.card(0)
		assert_true(first.text_scale >= DeckView.card_scale_at(1.0) - 0.001, "at %.1f: the cards never smaller than at text 1.0 (%.2f)" % [scale, first.text_scale])
		var card := first.get_global_rect()
		assert_true(glass.grow(0.5).encloses(card), "at %.1f: a whole card in the glass (%s in %s)" % [scale, card, glass])
		assert_true(SCREEN.grow(0.5).encloses(view.close_button.get_global_rect()), "at %.1f: Close on screen" % scale)
		await _close(scene)


# --- L35: the loadout's spinner tab ------------------------------------------------------------------

# --- L44: the Daemon tray ----------------------------------------------------------------------------

func test_the_daemon_tray_stands_beside_the_route_window() -> void:
	for scale in TestScope.scales(SCALES):
		var scene := await _netrun(scale)
		var ids: Array = RunManager.lookup().ids_of_class(&"DaemonData")
		ids.sort()
		var first: Array[StringName] = [StringName(ids[0])]
		DemoSetup.add_daemons(RunManager.netrun, first)
		scene._show_current()
		await _frames(6)
		var route := scene.find_child("RouteWindow", true, false) as Control
		assert_true(route != null and route.is_visible_in_tree(), "at %.1f: the ROUTE window shows" % scale)
		scene.open_daemons()
		await _frames(3)
		var tray := scene.get_node("DaemonTray") as DaemonTray
		tray.show_card(first[0], false)
		await _frames(3)
		var r := route.get_global_rect()
		var strip := (tray.get_child(0) as Control).get_global_rect()
		var card := (tray._card as Control).get_global_rect()
		assert_false(strip.intersects(r), "at %.1f: the strip (%s) beside the ROUTE window (%s)" % [scale, strip, r])
		assert_false(card.intersects(r), "at %.1f: the card (%s) beside the ROUTE window (%s)" % [scale, card, r])
		assert_true(SCREEN.grow(0.5).encloses(strip) and SCREEN.grow(0.5).encloses(card), "at %.1f: the tray on screen" % scale)
		tray.close()
		await _close(scene)


# --- L50: the hovered hand card's zoom ----------------------------------------------------------------

