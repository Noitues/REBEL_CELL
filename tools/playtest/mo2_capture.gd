extends Node
## MO2 evidence driver (dev tool, windowed only through tools/run_windowed.py): plays one non-fight screen's motion for a Movie Maker
## capture. `--shot=route|loot|event|title|setup` (user arg). It lives on the root so it outlives the scene changes it makes
## (the route's fight entry). Movie Maker writes the frames; this only drives the screen with the same calls a click makes.
## Not game code.

const NETRUN := "res://scenes/netrun_map/netrun_scene.tscn"
const HQ := "res://scenes/hq/hq_scene.tscn"
const TITLE := "res://scenes/menu/title_scene.tscn"
const SLOT := "mo2_capture"
const SEED := 7
const SETTLE := 40
const WAIT_CAP := 1800
const EVENT := &"ev_wellness_kiosk"

var _shot := "route"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			_shot = a.substr(7)
	Motion.force_live = true
	RunManager.save_slot = SLOT
	AudioDirector.muted = true
	DisplayServer.window_set_size(Vector2i(1280, 720))
	var root := get_tree().root
	get_parent().remove_child.call_deferred(self)
	root.add_child.call_deferred(self)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _wait_for(cond: Callable) -> void:
	for i in WAIT_CAP:
		if cond.call():
			return
		await get_tree().process_frame


func _scene() -> Node:
	return get_tree().current_scene


func _to(path: String) -> void:
	get_tree().change_scene_to_file(path)
	await _frames(3)


func _run() -> void:
	await _frames(6)
	RunManager.delete_save()
	RunManager.reset()
	RunManager.focus_corp_override = &"solace"
	match _shot:
		"title":
			await _to(TITLE)
			await _frames(120)
		"setup":
			await _to(HQ)
			await _frames(3)
			_scene().show_start()
			await _frames(120)
		"route":
			RunManager.new_campaign(SEED, &"solace")
			RunManager.scene_switching_enabled = true
			await _to(NETRUN)
			_scene().start_run(1)
			await _wait_for(func() -> bool: return _scene().arrival_ready())
			await _frames(SETTLE)
			var s := RunManager.netrun
			var opts := s.available_nodes()
			var page: Node = _scene()
			page.select_route_node(opts[0])
			await _frames(30)
			page.confirm_route_node()
			await _frames(150)
		"route2":
			# a later move: the run already stands on its first room (set by hand), so the token has a room to leave
			RunManager.new_campaign(SEED, &"solace")
			RunManager.scene_switching_enabled = true
			await _to(NETRUN)
			_scene().start_run(1)
			await _wait_for(func() -> bool: return _scene().arrival_ready())
			await _frames(SETTLE)
			var s4 := RunManager.netrun
			var first: StringName = s4.available_nodes()[0]
			s4.run.current_node_id = first
			s4.run.visited.append(first)
			var pg: Node = _scene()
			pg._show_current()
			await _frames(SETTLE + 20)
			var nxt := s4.available_nodes()
			pg.select_route_node(nxt[0])
			await _frames(30)
			pg.confirm_route_node()
			await _frames(110)
		"loot":
			await _netrun_page()
			var s2 := RunManager.netrun
			DemoSetup.offer_loot(s2, ["twist", "jam", "cache"], "card")
			_scene()._show_current()
			await _frames(SETTLE + 40)
			var page2: Node = _scene()
			page2.open_reward(0)
			await _frames(SETTLE + 40)
			var st: Control = page2._page_item("Stickers", 1)
			if st != null:
				var m := InputEventMouseMotion.new()
				m.position = st.get_global_rect().get_center()
				m.global_position = m.position
				get_viewport().push_input(m)
				await _frames(50)
			page2.choose_reward(1)
			await _frames(100)
		"event":
			await _netrun_page()
			var s3 := RunManager.netrun
			DemoSetup.open_event(s3, EVENT)
			_scene()._show_current()
			await _frames(SETTLE + 40)
			Typing.finish_all(get_tree())
			await _frames(10)
			_scene().choose_event(0)
			await _frames(100)
	get_tree().quit()


func _netrun_page() -> void:
	RunManager.new_campaign(SEED, &"solace")
	RunManager.scene_switching_enabled = false
	await _to(NETRUN)
	_scene().start_run(1)
	await _frames(SETTLE)
