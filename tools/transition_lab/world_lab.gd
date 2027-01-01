extends Control
## The World (docs/storyboards/WORLD.md) from the title over the city down into the street before a real place, and back. A frame depends only on the edge
## and the time.
##   bash tools/cloud/render.sh <out.avi> 12 res://tools/transition_lab/world_lab.tscn -- --edge=down|up|title|on     [--site=<id>] [--stretch=0..2]
##   --edge=up --seconds=2.2: the way up in another time
##   --edge=jack: the real city view: a place, a person, JACK IN, down, and up again
##   --first: the first round, only our HQ is ours     --life=0..1: how much light burns on their ground
##   ... world_lab.tscn -- --out=<dir> --stills=down:0.0,down:3.0,run:0,title:0     (single frames)     --measure     (what it costs on this machine)

const LONG := {"raid": 1.8, "down": 9.6, "up": 4.0, "title": 3.2, "on": 3.0}
const RAIDED := 6
const THEIRS := CityViewModel.THEIRS
const MEASURED := ["title:0", "core:0", "city:0", "down:2.5", "down:4.0", "down:5.2", "down:7.0", "run:0"]
const FRAMES := 180

var world := World.of_session()
var campaign := CityLabCampaign.new()
var board: RaidBoardView
var raid_from: HeldPose
var raid_end: HeldPose
var site := 1
var stretch := 0
var picked: WorldPose
var rest: WorldPose
var before: WorldPose
var on: WorldPose
var title: WorldPose
var core: WorldPose
var up := 0.0  # seconds of the way up, when it is not the World's own
var _edge := ""
var _t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var arg := {}
	for a in OS.get_cmdline_user_args():
		var q := a.trim_prefix("--").split("=")
		arg[q[0]] = q[1] if q.size() > 1 else ""
	await get_tree().process_frame
	world.lend(self)
	site = int(arg.get("site", "1"))
	stretch = int(arg.get("stretch", "0"))
	up = float(arg.get("seconds", "0"))
	if arg.has("life"):  # their ground's own light, to compare
		world.look = world.look.duplicate()
		world.look.their_life = float(arg["life"])
	if arg.has("first"):  # the first round of a campaign: only our HQ is ours
		campaign.ours = [CityViewModel.HOME]
		campaign.free = [1, 2, 3, 4, 8]
		campaign.tier_open = 1
	if not site in campaign.free:
		campaign.free.append(site)
	campaign.ours.erase(site)
	var t := Time.get_ticks_msec()
	world.open(CityLabCampaign.CITY, CityLabCampaign.MAP, campaign.from, campaign.to, size)
	world.set_places(campaign.model())
	print("TOOK city ms ", Time.get_ticks_msec() - t)
	world.keep_home(world.at(CityViewModel.HOME))
	world.finish_home()
	t = Time.get_ticks_msec()
	world.prepare_street(site, 7, {}, stretch)
	while not world.has_street(site, stretch):
		await get_tree().process_frame
	print("TOOK street ms ", Time.get_ticks_msec() - t, " longest piece ", world.street.longest, " ", world.street.fronts.summary, " columns ", world.street.plan.columns, " missing ", WorldShaders.missing)
	_facts()
	_poses()
	if arg.has("raid"):
		_raid_in()
	if arg.get("edge", "") == "jack":
		await _jack()
		return
	if arg.has("measure"):
		await _measure()
		return
	if arg.has("stills"):
		for s: String in (arg["stills"] as String).split(","):
			_show(s)
			for i in 3:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var to := (arg["out"] as String).path_join(s.replace(":", "_") + ".png")
			get_viewport().get_texture().get_image().save_png(to)
			print("STILL ", to, _counts())
		get_tree().quit()
		return
	_edge = arg.get("edge", "down")
	show_at(_edge, 0.0)


## A recorded raid (6) in the World, as F2 brings it.
func _raid_in() -> void:
	var fix := "res://tools/raid_board_lab/fixtures/"
	var model := RaidBoardModel.read(fix + "raid_works.json", RaidBoardCity.read(fix + "city.json"), RaidBoardBook.read(fix + "book.json"))
	var t := Time.get_ticks_msec()
	CityMeshes.of_session().prepare_near("works", model)
	var near := CityMeshes.of_session().borrow_near("works")
	print("TOOK raid near ms ", Time.get_ticks_msec() - t)
	t = Time.get_ticks_msec()
	board = RaidBoardView.new()
	add_child(board)
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	board.open(model, 0, false, [], near)
	raid_end = HeldPose.of(board.stage.camera, _held())
	world.open_raid(board.stage, near)
	print("TOOK raid in the World ms ", Time.get_ticks_msec() - t, " missing ", WorldShaders.missing)
	world.show_from(rest)
	raid_from = HeldPose.of(world.camera, _held())
	world.lend(board)


func _held() -> Vector3:
	var p := world.at(RAIDED)
	return Vector3(p.x, 0, p.y) * world.look.metre


func _jack() -> void:
	campaign.ours.erase(site)
	world.drop_street()
	var view := CityView.new(world)
	add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	view.open(CityLabCampaign.CITY, CityLabCampaign.MAP, campaign.from, campaign.to, campaign.model())
	var way := CityRunWay.new(view, world, func(_site: int) -> int: return 7)
	add_child(way)
	view.jack_in.connect(func(id: int, _who: int, _photo: Rect2, _coin: Vector2) -> void: way.down(id))
	await _wait(0.5)
	print("JACK picked ", view.pick_site(site))
	await _wait(1.6)
	print("JACK sent ", view.send_person(view.model.at_hand()[0]))
	await _wait(1.4)
	print("JACK goes ", view.go())
	await way.arrived
	print("JACK arrived ", world.has_street(site, stretch))
	await _wait(1.2)
	way.up()
	await way.returned
	print("JACK returned, view awake ", view.visible, " ", view.modulate.a)
	await _wait(1.0)
	get_tree().quit()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _show(s: String) -> void:
	var q := s.split(":")
	show_at(q[0], float(q[1]))


func _counts() -> String:
	var rid := world._view.get_viewport_rid()
	var kind := RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE
	return " draws %d tris %d video MB %d" % [RenderingServer.viewport_get_render_info(rid, kind, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
		RenderingServer.viewport_get_render_info(rid, kind, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576]


## Every stand for a while, as fast as it goes: what a frame costs the graphics card and the processor.
func _measure() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var rid := world._view.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	print("MEASURED on ", RenderingServer.get_video_adapter_name(), " at ", world._view.size)
	var frames := 6 if RenderingServer.get_video_adapter_name().contains("llvmpipe") else FRAMES
	for s: String in MEASURED:
		_show(s)
		for i in 5:
			await get_tree().process_frame
		var gpu := PackedFloat32Array()
		var start := Time.get_ticks_usec()
		for i in frames:
			await get_tree().process_frame
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		var whole := (Time.get_ticks_usec() - start) / 1000.0 / frames
		IdSort.sort_ids(gpu)
		print("MEASURED %-9s frame %7.2f ms, card middle %7.2f ms, worst %7.2f ms,%s" % [s, whole, gpu[gpu.size() / 2], gpu[-1], _counts()])
	get_tree().quit()


func _facts() -> void:
	var m := campaign.model()
	var state := {}
	for id: int in m.sites:
		state[id] = Vector4(1.0 if id in m.ours else 0.0, 0.0, 0.0 if id in m.ours or id in m.near else 1.0, 0.0)
	world.set_ground(state)
	var at := world.at(site)
	world.set_spots([Vector4(at.x, at.y, world.look.lamp_reach, world.look.lamp_rest)])


func _poses() -> void:
	var r := world.rest(campaign.model())
	rest = _slant(r)
	picked = _slant(world.leaned(r, site))
	before = world.first_pose()
	on = world.street_pose(78.0)
	on.yaw -= 2.0
	var there := world.at(THEIRS)
	title = _seen(Vector3(900, 150, -200), Vector3(there.x, 420, there.y), Vector2(0.6, 0.42))
	core = _seen(Vector3(-1000, 330, -500), Vector3(there.x, 380, there.y), Vector2(0.73, 0.49))


func _slant(p: Vector3) -> WorldPose:
	return WorldPose.new(Vector3(p.x, 0, p.y) * world.look.metre, world.look.yaw_deg, world.look.pitch_deg, p.z * world.look.metre, 0.0)


## From `eye` (metres, y up) with `at` standing at `on_screen` (0 to 1): the stands of group "doors" (doors_takes.md 1).
func _seen(eye: Vector3, at: Vector3, on_screen: Vector2) -> WorldPose:
	var k := tan(deg_to_rad(25.0))
	var d := at - eye
	var yaw := atan2(-d.z, d.x) + atan((on_screen.x - 0.5) * 2.0 * k)
	var pitch := asin(-d.y / d.length()) + atan((0.5 - on_screen.y) * 2.0 * k * 9.0 / 16.0)
	var way := Vector3(cos(yaw) * cos(pitch), -sin(pitch), -sin(yaw) * cos(pitch))
	return WorldPose.new((eye + way * d.length()) * world.look.metre, rad_to_deg(yaw), rad_to_deg(pitch), 2.0 * d.length() * k * world.look.metre, 50.0)


func show_at(edge: String, t: float) -> void:
	var n := world.numbers
	match edge:
		"down":
			if t > 7.0:
				world.show_from(before.mix(on, smoothstep(0.0, 1.0, (t - 7.0) / 2.6)))
			else:
				world.show_from(picked.mix(before, smoothstep(0.0, 1.0, (t - 0.6) / n.down_first)))
		"up":
			world.show_from(before.mix(picked, smoothstep(0.0, 1.0, (t - 0.3) / (up if up > 0.0 else n.up_seconds))))
		"on":
			world.show_from(before.mix(on, smoothstep(0.0, 1.0, (t - 0.2) / 2.6)))
		"title":
			world.show_from(title.mix(rest, smoothstep(0.0, 1.0, (t - 0.5) / 2.0)))
		"run":
			world.show_from(world.run_pose())
		"stand":  # t: metres along the street
			world.show_from(world.street_pose(t))
		"fallen":  # t 0: dark but for the corporation's name; 1: ours has climbed the house
			world.show_from(before)
			world.set_dark(1.0)
			var id := "r2_1"
			var names: Variant = world.street.signs_with("SOLACE", id)
			print("NAMES ", names.map(func(s: Dictionary) -> String: return "%s at %d" % [s["words"], s["u"]]), " front ", world.street.front_of(id))
			if not names.is_empty():
				world.street.keep_sign(names[0]["id"], 0.0)
			world.street.set_front_light(id, 1.0, t)
		"core":
			world.show_from(core)
		"raid":  # F2, the World's part of it
			board.stage.look_from(raid_from.mix(raid_end, 1.0 - pow(1.0 - clampf(t / 1.1, 0.0, 1.0), 3.0)))
			var lit := clampf((t - 0.05) / 0.8, 0.0, 1.0)
			world.raid.front(world.at(RAIDED), WorldRaid.FULL * pow(lit, 2.2))
			board.marks.modulate.a = smoothstep(1.0, 1.2, t)
		"city":
			world.show_from(rest)


func _process(delta: float) -> void:
	if _edge == "":
		return
	show_at(_edge, minf(_t, LONG[_edge]))
	_t += delta
	if _t > float(LONG[_edge]) + 0.4:
		print("DONE")
		get_tree().quit()
