extends Control
## Lab of how a run ends (group runend), with the street kept alive behind it from the start:
##   bash tools/cloud/render.sh <out.avi> 12 --quit-after <N> res://tools/transition_lab/runend_lab.tscn -- --edge=D4_taken
## User args: --edge=<id> (D4_taken; W3, W3_map, W4: the same in the World's street; R3, R3_map, R4: from inside the room; both with --site=<id> --room=r<step>_<lane>); --seed=<n> the campaign's city (1); --stills=<t,t,..> --out=<dir>: PNGs of those seconds
## instead of the film. The film holds HOLD seconds before the edge and stays at its end.

const SETTLE := 14
const HOLD := 0.5
const READ := 0.8
const EDGES := {"D4_taken": RunEndStage.TAKEN, "D3": RunEndStage.DOWN, "D3_map": RunEndStage.DOWN_STREET,
	"R3": RunEndStage.DOWN, "R3_map": RunEndStage.DOWN_STREET, "R4": RunEndStage.TAKEN,
	"W3": RunEndStage.DOWN, "W3_map": RunEndStage.DOWN_STREET, "W4": RunEndStage.TAKEN,
	"H5_last": LastLightsStage.LAST, "H5_stop": LastLightsStage.STOP}
## The lost of the H5 fixture, first to last; the run's own runner is the newest.
const LOST := [["VESPER", &"ghost"], ["ROOK", &"breaker"], ["MOTH", &"ghost"], ["JAX", &"breaker"]]
## The site whose street the last run of H5 ended in, and how far along it (metres).
const FELL_AT := 1
const FELL_ALONG := 40.0
const LIVING := [["DRIFT", &"breaker"], ["HEX", &"ghost"], ["ONYX", &"breaker"]]

var street: StreetRouteView = null
var stage: RunEndStage = null
var lights: LastLightsStage = null
var world: World = null
var campaign := CityLabCampaign.new()
var _args: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and a.contains("="):
			var kv := a.trim_prefix("--").split("=", true, 1)
			_args[kv[0]] = kv[1]
	RunManager.save_slot = "lab_runend"
	RunManager.new_campaign(int(_args.get("seed", "1")))
	var s := RunManager.start_run()
	if String(_args.get("edge", "")).left(1) in ["H", "W", "R"]:  # stands in the World, not in today's street
		await get_tree().process_frame
		_start(s)
		return
	var data := StreetRouteView.build_data(s, RunManager.corporation)
	if data.error != "":
		push_error("runend lab: %s" % data.error)
		get_tree().quit(1)
		return
	var walked := _walk(data)
	street = StreetRouteView.new()
	add_child(street)
	street.setup(data, CityModel.shared(CityView3D.CONFIG, CityPlan.current_seed()), walked[-1], walked, [])
	street.ready_to_show.connect(_start.bind(s), CONNECT_ONE_SHOT)


## A walk from the street to the TARGET, always the first way.
func _walk(data: StreetRouteData) -> Array:
	var out: Array = []
	var at := ""
	while true:
		var next := NetrunPoseBuilder.successors(data.run_graph, at)
		if next.is_empty():
			return out
		at = String(next[0])
		out.append(at)
	return out


func _start(s: NetrunSession) -> void:
	for i in SETTLE:
		await get_tree().process_frame
	var op := s.run.operative
	var cfg := RunManager.config()
	var edge: StringName = EDGES[String(_args.get("edge", "D4_taken"))]
	if edge == LastLightsStage.LAST or edge == LastLightsStage.STOP:
		await _h5(edge, op)
		return
	var fight: Control = null
	if edge == RunEndStage.DOWN:
		fight = await _fight(s)
	stage = RunEndStage.new()
	add_child(stage)
	var loot: Control = null
	if edge == RunEndStage.TAKEN:
		loot = await _loot(s)
	var place: EndPlace = null
	if String(_args["edge"]).left(1) in ["W", "R"]:
		await _open_world(true)
		var id := String(_args.get("room", "r2_1"))
		place = EndWorld.new(world, id, _stand_in.bind(id, edge) if String(_args["edge"]).begins_with("R") else Callable())
	else:
		place = EndStreet.new(street, String(street.run_state()["current"]))
	stage.setup(edge, place, {"class_id": op.class_id, "id": op.id, "name": op.name},
		{"from": 6, "to": 14, "max": cfg.heat_max, "marks": [25, 50, 75]}, tr(RunManager.corporation.display_name), loot)
	if fight != null:
		stage.photo_due.connect(func() -> void: stage.lay_fight(fight, ImageTexture.create_from_image(get_viewport().get_texture().get_image()), fight.call(&"hub_box") as Rect2))
	if _args.has("stills"):
		await _stills(fight)
		return
	await get_tree().create_timer(HOLD).timeout
	print("RUNEND start frame %d" % Engine.get_process_frames())
	if fight != null:
		_lose(fight)
		_press_on.call_deferred()
	stage.rested.connect(_end_film)
	stage.play()


## The end of a campaign over the lab's small campaign (six districts ours).
func _h5(edge: StringName, op: OperativeState) -> void:
	var people: Array[Dictionary] = []
	for who: Array in (LOST if edge == LastLightsStage.LAST else LIVING):
		people.append({"name": who[0], "class_id": who[1], "id": StringName(String(who[0]).to_lower())})
	var paper: Control = null
	if edge == LastLightsStage.LAST:
		var newest := {"class_id": op.class_id, "id": op.id, "name": op.name}
		people.append(newest)
	if edge == LastLightsStage.STOP:
		paper = Control.new()
		paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var sheet := PaperSheet.new()
		paper.add_child(sheet)
		sheet.position = Vector2(size.x * 0.2, size.y * 0.06)
		sheet.size = Vector2(size.x * 0.6, size.y)
	await _open_world(edge == LastLightsStage.LAST)  # the last runner fell in the street
	lights = LastLightsStage.new()
	add_child(lights)
	lights.setup(edge, LastGround.new(world, campaign.model(), RunEndLookData.shipped()), people, paper)
	for i in SETTLE:
		await get_tree().process_frame
	if _args.has("stills"):
		await _stills(null)
		return
	await get_tree().create_timer(HOLD).timeout
	print("RUNEND start frame %d" % Engine.get_process_frames())
	lights.rested.connect(_end_film)
	lights.play()


## The one city, over it or (`in_street`) in the street of the run.
func _open_world(in_street: bool) -> void:
	world = World.of_session()
	world.lend(self)
	world.open(CityLabCampaign.CITY, CityLabCampaign.MAP, campaign.from, campaign.to, size)
	world.set_places(campaign.model())
	world.keep_home(world.at(CityViewModel.HOME))
	world.finish_home()
	if in_street:
		world.prepare_street(int(_args.get("site", str(FELL_AT))), int(_args.get("seed", "1")))
		while not world.street.is_done():
			await get_tree().process_frame
		world.show_from(world.street_pose(FELL_ALONG))


## The hall behind bay `id`, with the camera in it.
func _stand_in(id: String, edge: StringName) -> WorldRoom:
	var hall := WorldRoom.behind(world.street, id, String(_args.get("kind", RoomMaterial.FIGHT_KIND)), false, "solace")
	hall.open_in(world)
	hall.set_light(1.0, 0.0)
	if edge == RunEndStage.TAKEN:
		hall.set_door(1.0)
	world.show_from(hall.ring_pose(size.x / size.y))
	return hall


## The last fight's loot, one sticker taken: the sheet the run leaves behind.
func _loot(s: NetrunSession) -> Control:
	var sheet := LootSheet.new("LOOT SHEET // TARGET // PICK 1 OF 3", "", "x1 CARD TO DECK // UNPICKED STICKERS FALL OFF", 1.0)
	for id: StringName in [&"twist", &"jam", &"cache"]:
		var card := s.lookup.get_content(id) as CardData
		var sticker := ZineCard.new(TextDb.t(card, "display_name"), card.ram_cost, FaceText.offer_text(card), sheet.row.get_child_count())
		sticker.with_card(card)
		sticker.fit_whole = true
		sticker.custom_minimum_size = Vector2(150, 216)
		sticker.modulate.a = 0.0 if id == &"jam" else 1.0
		sheet.row.add_child(sticker)
	stage.add_child(sheet)
	await get_tree().process_frame
	await get_tree().process_frame
	sheet.reset_size()
	sheet.position = (size - sheet.size) * 0.5
	return sheet


## The film stays on the end state for a moment, then stops.
func _end_film() -> void:
	await get_tree().create_timer(READ * 1.5).timeout
	if stage != null and stage.verb != null:  # the way home begins: here only the press itself is seen
		stage.verb.pressed.emit()
		if world != null:  # up out of the street in the same city; the photo and the Heat line stay
			var up := world.ascend(_over_the_city())
			await get_tree().create_timer(world.numbers.up_seconds).timeout
			print("RUNEND up ", up != null)
		await get_tree().create_timer(READ).timeout
	print("RUNEND end frame %d" % Engine.get_process_frames())
	get_tree().quit()


## The city view's own stand.
func _over_the_city() -> WorldPose:
	var now := world.shown()
	world.stand(world.rest(campaign.model()))
	var rest := world.shown()
	world.show_from(now)
	return rest


## The player reads the lost fight for a moment, then goes on.
func _press_on() -> void:
	while not stage.waiting():
		await get_tree().process_frame
	await get_tree().create_timer(READ).timeout
	stage.go_on()


## The fight as it stands once it is lost: no HP, the wheel draining.
func _lose(fight: Control) -> void:
	var st: CombatState = fight.get(&"engine").state()
	st.player.hp = 0
	st.outcome = CombatState.Outcome.DEFEAT
	fight.call(&"_refresh", st)
	fight.call(&"_sync_over", true)
	(fight.get(&"_player_view") as WheelView).play_flatline()


## A real fight over the street, one hit from its end.
func _fight(s: NetrunSession) -> Control:
	for id in s.available_nodes():
		if int(s.run.map.get_node(id).get("type", -1)) == RC.InfilNodeType.ROUTER:
			s.enter_node(id)
			break
	var scene := (load("res://scenes/combat/combat_scene.tscn") as PackedScene).instantiate() as Control
	scene.set(&"auto_start", false)
	add_child(scene)
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scene.call(&"attach_netrun", s)
	scene.call(&"leave_down_to_run")
	for i in SETTLE:
		await get_tree().process_frame
	return scene


func _stills(fight: Control) -> void:
	var dir := String(_args.get("out", "user://runend"))
	DirAccess.make_dir_recursive_absolute(dir)
	if lights == null and stage.edge == RunEndStage.DOWN:
		_lose(fight)
		for i in 8:
			await get_tree().process_frame
		stage.photo_due.emit()
	for tok in String(_args["stills"]).split(","):
		if lights != null:
			lights.seek(float(tok))
		else:
			stage.seek(float(tok))
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [dir, _args.get("edge", "D4_taken"), tok])
	get_tree().quit()
