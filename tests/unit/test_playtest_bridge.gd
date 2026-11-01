extends GutTest
## A1 (action mode, designer 2026-10-30): the PlaytestBridge lists what a player could press on a screen and runs a control's own
## activation path without a mouse. One flow test per screen type: a Waves fight (card, SET chip, END TURN) and the route page
## (a room), each checked against the state change a real click makes; the command-file plumbing; a disabled control is refused.

const NETRUN := "res://scenes/netrun_map/netrun_scene.tscn"
const WAVES := "res://scenes/waves/waves_scene.tscn"
const SCREEN := Vector2(1280, 720)
const BRIDGE_DIR := "user://gut_playtest_bridge"

var _bridge: PlaytestBridge
var _gut_layer: CanvasLayer
var _gut_layer_was: bool = true


func before_all() -> void:
	# A leftover Waves fight scene from an earlier script covers the bridge's controls (ORDER-DEPENDENT, 2026-11-01).
	await StrayScene.clear(get_tree())


func before_each() -> void:
	AudioDirector.muted = true
	RunManager.save_slot = "gut_playtest_bridge"
	RunManager.scene_switching_enabled = false
	RunManager.delete_save()
	RunManager.reset()
	RunManager.focus_corp_override = &"solace"
	_bridge = add_child_autofree(PlaytestBridge.new())
	_gut_layer = get_tree().root.find_child("GutLayer", true, false) as CanvasLayer
	if _gut_layer != null:
		_gut_layer_was = _gut_layer.visible
		_gut_layer.visible = false  # GUT's own output panel would cover the page


func after_each() -> void:
	# An invoke settles over frames after it answers: let it end while its page and the bridge still exist, so its error is
	# not charged to the next script in the shard (test_parity_netrun failed ORDER-DEPENDENT behind this one, 2026-11-01).
	await _frames(PlaytestBridge.SETTLE_FRAMES + PlaytestBridge.POLL_FRAMES)
	if _gut_layer != null and is_instance_valid(_gut_layer):
		_gut_layer.visible = _gut_layer_was
	RunManager.focus_corp_override = &""
	RunManager.delete_save()
	DirAccess.remove_absolute(RunManager.profile_path())
	RunManager.save_slot = RunManager.DEFAULT_SLOT
	RunManager.reset()
	RunManager.scene_switching_enabled = true
	AudioDirector.muted = false
	for f in ["command.json", "result.json", "actions.json"]:
		DirAccess.remove_absolute(BRIDGE_DIR.path_join(f))


func _frames(n: int = 3) -> void:
	for i in n:
		await get_tree().process_frame


func _mount(path: String) -> Control:
	var holder: Control = add_child_autofree(Control.new())
	holder.size = SCREEN
	var scene: Control = load(path).instantiate()
	holder.add_child(scene)
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	return scene


func _fight_page() -> WavesScene:
	RunManager.new_campaign(1, &"solace")
	var netrun_page: Control = await _mount(NETRUN)
	netrun_page.start_run(1)
	await get_tree().process_frame
	var s := RunManager.netrun
	for id in s.available_nodes():
		if int(s.run.map.get_node(id)["type"]) == RC.InfilNodeType.ROUTER:
			netrun_page.enter_node(id)
			break
	netrun_page.get_parent().queue_free()
	await get_tree().process_frame
	return await _mount(WAVES) as WavesScene


func _find(rows: Array[Dictionary], kind: String, needle: String) -> Dictionary:
	for r in rows:
		if String(r["kind"]) == kind and String(r["label"]).containsn(needle):
			return r
	return {}


func test_a_fight_lists_its_controls_and_acting_equals_clicking() -> void:
	var page := await _fight_page()
	await _frames(4)
	var f: WavesFight = page.fight
	var rows := _bridge.scan()
	var end := _find(rows, "button", "END TURN")
	assert_false(end.is_empty(), "END TURN is listed")
	assert_true(String(end["id"]).begins_with("end_turn"), "its id is label plus index")
	assert_gt((end["rect"] as Rect2).size.x, 0.0, "with the rect it is drawn at")
	var chip := _find(rows, "set_chip", "SET NEXT")
	assert_false(chip.is_empty(), "the SET chips are listed")
	var card: Dictionary = {}
	for r in rows:
		if String(r["kind"]) in ["toggle", "button"] and String(r["label"]).contains("RAM") and bool(r["enabled"]):
			card = r
			break
	assert_false(card.is_empty(), "a playable hand card is listed")
	# SET: the chip that is not the printed one picks its value, as a click does.
	var picked := false
	for r in rows:
		if String(r["kind"]) == "set_chip":
			var res := await _bridge.invoke(String(r["id"]))
			assert_true(res["ok"], "the SET chip was invoked: %s" % str(res))
			if f.end_set != -1:
				picked = true
				assert_true(res["reacted"], "and the screen reacted")
				break
	assert_true(picked, "a SET value was picked through the bridge")
	# A card: arming it is what clicking the card does.
	var res2 := await _bridge.invoke(String(card["id"]))
	assert_true(res2["ok"], "the card was invoked")
	assert_gte(f.armed, 0, "the card is armed")
	assert_true(res2["reacted"], "and the screen reacted")
	# END TURN advances the turn.
	var turn_before: int = f.session.state.turn
	var rows2 := _bridge.scan()
	var end2 := _find(rows2, "button", "END TURN")
	var res3 := await _bridge.invoke(String(end2["id"]))
	assert_true(res3["ok"], "END TURN was invoked")
	assert_gt(f.session.state.turn, turn_before, "the turn ended")
	assert_true(res3["reacted"], "and the screen reacted")


func test_a_disabled_control_is_listed_but_not_invoked() -> void:
	var holder: Control = add_child_autofree(Control.new())
	holder.size = SCREEN
	var b := Button.new()
	b.text = "BUY"
	b.disabled = true
	b.tooltip_text = "Not enough money"
	b.position = Vector2(100, 100)
	b.size = Vector2(120, 40)
	holder.add_child(b)
	var hits := [0]
	b.pressed.connect(func() -> void: hits[0] += 1)
	await _frames(2)
	var rows := _bridge.scan()
	var row := _find(rows, "button", "BUY")
	assert_false(row.is_empty(), "the disabled button is listed")
	assert_false(row["enabled"], "as disabled")
	var res := await _bridge.invoke(String(row["id"]))
	assert_false(res["ok"], "it is not invoked")
	assert_eq(res["blocked_reason"], "Not enough money", "with the reason printed on it")
	assert_eq(hits[0], 0, "and nothing fired")


func test_a_control_under_a_modal_is_covered() -> void:
	var holder: Control = add_child_autofree(Control.new())
	holder.size = SCREEN
	var b := Button.new()
	b.text = "GO"
	b.position = Vector2(100, 100)
	b.size = Vector2(120, 40)
	holder.add_child(b)
	b.pressed.connect(func() -> void: pass)
	var wall := ColorRect.new()
	wall.name = "Wall"
	wall.size = SCREEN
	holder.add_child(wall)
	await _frames(2)
	var row := _find(_bridge.scan(), "button", "GO")
	assert_false(row["enabled"], "a button behind a full-screen modal is not pressable")
	assert_string_contains(String(row["reason"]), "Wall", "and says what covers it")


func test_a_button_nothing_listens_to_is_inert() -> void:
	var holder: Control = add_child_autofree(Control.new())
	holder.size = SCREEN
	var b := Button.new()
	b.text = "TRUST NO ONE"
	b.size = Vector2(120, 40)
	holder.add_child(b)
	await _frames(2)
	var rows := _bridge.scan()
	assert_false(_find(rows, "inert", "TRUST NO ONE").is_empty(), "a sticker built as a Button with no handler is marked inert")
	assert_true(_find(rows, "button", "TRUST NO ONE").is_empty(), "and is not offered as a control")


func test_the_route_page_lists_rooms_and_picking_one_selects_it() -> void:
	RunManager.new_campaign(1, &"solace")
	var scene: Control = await _mount(NETRUN)
	scene.start_run(1)
	await _frames(6)
	var sv: StreetRouteView = scene.street_view
	sv.rig.complete_move()
	await _frames(2)
	var rows := _bridge.scan()
	var room := _find(rows, "room", "room")
	assert_false(room.is_empty(), "the rooms are listed")
	var res := await _bridge.invoke(String(room["id"]))
	assert_true(res["ok"], "the room was invoked")
	assert_ne(sv.selected_id, "", "the room is selected, as a click selects it")
	assert_true(res["reacted"], "and the screen reacted")


func test_commands_arrive_by_file_and_answers_leave_by_file() -> void:
	DirAccess.make_dir_recursive_absolute(BRIDGE_DIR)
	var b: PlaytestBridge = add_child_autofree(PlaytestBridge.new())
	b.dir = BRIDGE_DIR
	var holder: Control = add_child_autofree(Control.new())
	var btn := Button.new()
	btn.text = "PING"
	btn.size = Vector2(100, 30)
	holder.add_child(btn)
	var hits := [0]
	btn.pressed.connect(func() -> void: hits[0] += 1)
	await _frames(2)
	var f := FileAccess.open(BRIDGE_DIR.path_join("command.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"seq": 1, "op": "scan"}))
	f.close()
	await BoundedWait.until(get_tree(), func() -> bool: return FileAccess.file_exists(BRIDGE_DIR.path_join("result.json")), 2.0, 60)
	var res: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(BRIDGE_DIR.path_join("result.json")))
	assert_eq(int(res["seq"]), 1, "the answer names the command")
	var ping := ""
	for a in res["actions"]:
		if String(a["label"]) == "PING":
			ping = String(a["id"])
	assert_ne(ping, "", "the scan lists the button")
	f = FileAccess.open(BRIDGE_DIR.path_join("command.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"seq": 2, "op": "do", "id": ping}))
	f.close()
	await BoundedWait.until(get_tree(), func() -> bool: return hits[0] > 0, 2.0, 60)
	assert_eq(hits[0], 1, "do pressed it once")
