extends Control
## Films the netrun's room edges as the game plays them today (docs/storyboards/transitions, group "rooms"), in the real netrun
## scene: street, a room of `--kind`, its press, the page, and back to the street. The run stands one block before that room.
## User args: --kind=router|elite|server_rack|mainframe|rest|workshop|cache|terminal  --seed=<n> (campaign, default 1)
## --hold=<seconds on the page>  --push=<0..1> (a still at each share of a camera push into the room, for the boards; no press)
## Prints "ROOMS <what> <seconds>" at every change, so a film's frames can be found. Dev tool: it moves its own demo run only.

const SCENE := "res://scenes/netrun_map/netrun_scene.tscn"
const KINDS := {"router": RC.InfilNodeType.ROUTER, "elite": RC.InfilNodeType.ROUTER, "server_rack": RC.InfilNodeType.SERVER_RACK,
	"mainframe": RC.InfilNodeType.MAINFRAME, "rest": RC.InfilNodeType.REST, "workshop": RC.InfilNodeType.WORKSHOP,
	"cache": RC.InfilNodeType.CACHE, "terminal": RC.InfilNodeType.TERMINAL}
## Seconds on the street before the pick, between the pick and the press, and after the way back.
const REST_S := 0.75
const PICK_S := 0.75
const AFTER_S := 1.75

var _args: Dictionary = {}
var _net: Control
var _t := 0.0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and a.contains("="):
			var kv := a.trim_prefix("--").split("=", true, 1)
			_args[kv[0]] = kv[1]
	AudioDirector.muted = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	RunManager.save_slot = "lab_rooms"
	RunManager.scene_switching_enabled = false
	RunManager.delete_save()
	_play.call_deferred()


func _process(delta: float) -> void:
	_t += delta


func _mark(what: String) -> void:
	print("ROOMS %s %.3f frame %d wall %d ms" % [what, _t, Engine.get_frames_drawn(), Time.get_ticks_msec()])


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


## Puts the run one step before the first room of the wanted kind; false when the run has none.
func _stand_before(s: NetrunSession, kind: String) -> StringName:
	if kind == "workshop":  # none below tier 2: the demo run's first rest room becomes one
		for n in s.run.map.all_nodes():
			if int(n["type"]) == RC.InfilNodeType.REST:
				n["type"] = RC.InfilNodeType.WORKSHOP
				break
	for n in s.run.map.all_nodes():
		if int(n["type"]) != int(KINDS[kind]) or (kind == "elite") != bool(n["elite"]) and kind != "server_rack":
			continue
		for p in s.run.map.all_nodes():
			if (p.get("next", []) as Array).has(n["id"]):
				var at := StringName(p["id"])
				s.run.current_node_id = at
				if not s.run.visited.has(at):
					s.run.visited.append(at)
				return StringName(n["id"])
	return &""


func _play() -> void:
	var kind := String(_args.get("kind", "router"))
	_net = load(SCENE).instantiate()
	add_child(_net)
	var target := &""
	for i in 40:
		_net.new_campaign(int(_args.get("seed", "1")) + i)
		if RunManager.start_run() == null:
			continue
		target = _stand_before(RunManager.netrun, kind)
		if target != &"":
			_mark("seed %d room %s" % [int(_args.get("seed", "1")) + i, target])
			break
	if target == &"":
		_mark("no room of kind " + kind)
		get_tree().quit(1)
		return
	_net._show_current()
	var view: StreetRouteView = _net.street_view
	while view != null and not view.rig.is_prepared():
		await get_tree().process_frame
	_mark("street")
	await _wait(REST_S)
	view.select(String(target))
	_mark("pick")
	await _wait(PICK_S)
	if _args.has("push"):
		await _push(view, String(target))
		get_tree().quit()
		return
	_mark("press")
	_net.confirm_route_node()
	_mark("page")
	await _wait(float(_args.get("hold", "2.5")))
	_leave()
	_mark("leave")
	if RunManager.netrun.run.phase == RunState.Phase.REWARD:
		await _wait(1.5)
		while RunManager.netrun.run.phase == RunState.Phase.REWARD:
			_net.skip_reward()
		_mark("reward left")
	view = _net.street_view
	while view != null and is_instance_valid(view) and not view.rig.is_prepared():
		await get_tree().process_frame
	_mark("street again")
	await _wait(AFTER_S)
	_mark("end")
	RunManager.delete_save()
	get_tree().quit()


## Leaves the room the way its page does; a fight is played out at once (its end is D1, not filmed here).
func _leave() -> void:
	var s := RunManager.netrun
	match s.run.phase:
		RunState.Phase.COMBAT:
			for i in 80:
				if not s.in_combat():
					break
				s.combat.state.enemies[0].hp = mini(s.combat.state.enemies[0].hp, 1)
				s.combat_action(CombatAction.end_turn())
			_net._show_current()
		RunState.Phase.SHOP:
			_net.leave_shop()
		RunState.Phase.REST:
			_net._node_step(s.leave_rest())
		RunState.Phase.WORKSHOP:
			_net._node_step(s.leave_workshop())
		RunState.Phase.EVENT:
			_net.choose_event(0)


## Stills of the camera going into room `id`: the board's proposal, on the real street. Each prints the back wall's corners (px), where
## the door stands, so that the boards can draw the page through it.
func _push(view: StreetRouteView, id: String) -> void:
	var dir := String(_args.get("out", "user://rooms_push"))
	DirAccess.make_dir_recursive_absolute(dir)
	var room: Dictionary = view.data.rooms()[id]
	var f := StreetRoomKit.frame_of(room)
	var from := view.rig.pose
	var into: Vector2 = f["t"]
	var wall: Vector2 = Vector2(f["origin"]) + into * float(f["depth"])
	var to := NetrunPose.make([wall.x, wall.y, (float(f["z0"]) + float(f["z1"])) * 0.5], NetrunCameraRig.unwrap_yaw(NetrunCameraRig.yaw_of_nrm([into.x, into.y]), from.yaw), 0.0, 40.0, from.lens)
	while to.dist > 0.6 and not _covers(view.rig, room, to):
		to.dist *= 0.95
	for k: float in [0.0, 0.4, 0.7, 0.9]:
		view.rig.set_pose(from.mix(to, k))
		view.overlay.visible = k < 0.2
		_net._set_entry_ui(1.0 if k < 0.2 else 0.0)
		(view.get_node("ViewToggle") as Control).visible = k < 0.2
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s_%03d.png" % [dir, _args["kind"], int(k * 100.0)])
		_mark("wall %s %d %s" % [_args["kind"], int(k * 100.0), _wall_px(view.rig, room, view.rig.pose)])


## The back wall of `room` in screen px under pose `at`.
func _wall_px(rig: RouteRig, room: Dictionary, at: NetrunPose) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q: Array in room["back"]:
		out.append(rig.to_screen([q[0], q[1], float(q[2]) + float(room.get("ground_z", 0.0))], at))
	return out


## True when the back wall fills the whole screen under pose `at`.
func _covers(rig: RouteRig, room: Dictionary, at: NetrunPose) -> bool:
	var pts := _wall_px(rig, room, at)
	var r := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		r = r.expand(p)
	return r.encloses(Rect2(Vector2.ZERO, rig.size))
