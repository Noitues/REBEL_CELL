extends Control
## What the World costs, stand by stand: draw calls, triangles, memory, layers of paint over one another, and the time of a frame against the city view's.
## The table of docs/handoff/raid_reintegration/WORLD_COST.md comes from here.
##   python3 tools/run_windowed.py --log <file> -- --resolution 1280x720 res://tools/transition_lab/world_cost.tscn -- [--out=<dir>] [--only=city,run] [--parts=8] [--turns=3]
##   --card: first the flights are played and their longest frames kept (`CardFlights`), then only the times, on a real card, in a text file to send
##   (`CARD_FILE`, in the project's folder); about four minutes. The command for it is in WORLD_COST.md.
##   --still: moving light stands, for pictures to compare     --quick: no times
##   --edges=4x|2x|off --picture=100|85|70: as in the graphics settings
##   --out: a picture of every stand     --parts: the greatest pieces of each stand by name

const Lab := preload("res://tools/transition_lab/world_lab.gd")
const RouteLab := preload("res://tools/transition_lab/world_route_lab.gd")
const STANDS: Array[String] = ["city", "title", "core", "half", "low", "run", "choice", "room", "raid_map", "raid_close"]
const SITE := 1
const FIXTURES := "res://tools/raid_board_lab/fixtures/"
const RAID := "raid_moved"
const FRAMES_SOFT := 5
const FRAMES_CARD := 180
const CARD_FILE := "res://world_cost_card.txt"
## Milliseconds a stand is watched with --card, and the least number of pictures of it.
const WATCHED := 2500.0
const LEAST := 3
## What is measured with --card: the stand, smooth edges, 3D picture. First all stands as the game looks today, then the three dearest with less.
const DEAREST: Array[String] = ["run", "choice", "raid_map"]
const LESS: Array[Array] = [[&"2x", &"100"], [&"off", &"100"], [&"4x", &"70"], [&"2x", &"70"]]
## What one layer adds in the renderer's overdraw picture; measured on one quad (`_one_layer`).
var layer_adds := 0.0
var world := World.of_session()
var lab := Lab.new()
var route: WorldRouteView
var board: RaidBoardView
var raid: WorldRaid
var arg := {}
var times := {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for a in OS.get_cmdline_user_args():
		var q := a.trim_prefix("--").split("=")
		arg[q[0]] = q[1] if q.size() > 1 else ""
	await get_tree().process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	if arg.has("card") and CardFlights.told.is_empty():  # they come first: nothing has been drawn yet, as when the game is opened
		get_tree().root.add_child(CardFlights.new())
		return
	if arg.has("still"):  # nothing moves by itself: two pictures can be laid over one another
		RenderingServer.global_shader_parameter_set(Fx.REDUCE_GLOBAL, 1.0)
	world.lend(self)
	world.open(CityLabCampaign.CITY, CityLabCampaign.MAP, lab.campaign.from, lab.campaign.to, size)
	world.set_places(lab.campaign.model())
	world.keep_home(world.at(CityViewModel.HOME))
	world.finish_home()
	print("COST memory with the city alone: ", _memory())
	world.prepare_street(SITE, 7, WorldRouteData.kinds_of(RouteLab.graph()))
	while not world.has_street(SITE):
		await get_tree().process_frame
	print("COST memory with a street: ", _memory())
	PictureQuality.put(world._view, StringName(arg.get("edges", "4x")), StringName(arg.get("picture", "100")))  # whatever this computer's player chose
	lab._facts()
	lab._poses()
	await _one_layer()
	print("COST on ", RenderingServer.get_video_adapter_name(), ", picture ", world._view.size, ", one layer adds ", layer_adds)
	if arg.has("card"):
		await _card()
		get_tree().quit()
		return
	var only := String(arg.get("only", "")).split(",", false)
	for s in STANDS:
		if only.is_empty() or s in only or s == "city":
			await _stand(s)
	get_tree().quit()


## Every stand's time, in a file.
func _card() -> void:
	var out := PackedStringArray(["REBEL_CELL: the city on this computer", "graphics: %s (%s), %s" % [RenderingServer.get_video_adapter_name(),
		RenderingServer.get_video_adapter_api_version(), ProjectSettings.get_setting("rendering/renderer/rendering_method")],
		"processor: %s, %s" % [OS.get_processor_name(), OS.get_name()], "3D picture: %d x %d" % [world._view.size.x, world._view.size.y], "",
		"Milliseconds for one picture; 16.6 is 60 pictures a second.",
		"%-12s %-6s %5s %9s %9s %9s %9s" % ["stand", "edges", "3D %", "middle", "slow", "card, 3D", "proc., 3D"]])
	RenderingServer.viewport_set_measure_render_time(world._view.get_viewport_rid(), true)
	for s in STANDS:
		await _go(s)
		out.append(await _card_line(s, &"4x", &"100"))
		if s in DEAREST:
			for l in LESS:
				out.append(await _card_line(s, l[0], l[1]))
	PictureQuality.put(world._view, &"4x", &"100")
	out.append("")
	out.append(_memory())
	out.append("")
	out.append_array(CardFlights.told)
	var file := FileAccess.open(CARD_FILE, FileAccess.WRITE)
	file.store_string("\n".join(out) + "\n")
	file.close()
	print("\n".join(out))


## middle: half of the pictures are faster. slow: one in twenty is slower.
func _card_line(s: String, edges: StringName, share: StringName) -> String:
	PictureQuality.put(world._view, edges, share)
	for i in 4:
		await get_tree().process_frame
	var took: Array[float] = []
	var card := 0.0
	var proc := 0.0
	var rid := world._view.get_viewport_rid()
	var start := Time.get_ticks_usec()
	var last := start
	while took.size() < LEAST or last - start < WATCHED * 1000.0:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		took.append((now - last) / 1000.0)
		last = now
		card += RenderingServer.viewport_get_measured_render_time_gpu(rid)
		proc += RenderingServer.viewport_get_measured_render_time_cpu(rid)
	took.sort()
	return "%-12s %-6s %5s %9.2f %9.2f %9.2f %9.2f" % [s, edges, share, took[took.size() / 2], took[mini(took.size() - 1, took.size() * 19 / 20)], card / took.size(), proc / took.size()]


func _stand(s: String) -> void:
	await _go(s)
	for i in 4:
		await get_tree().process_frame
	if arg.has("out"):
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(String(arg["out"]).path_join("cost_%s.png" % s))
	var rid := world._view.get_viewport_rid()
	var kind := RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE
	var draws := RenderingServer.viewport_get_render_info(rid, kind, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
	var tris := RenderingServer.viewport_get_render_info(rid, kind, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
	var all := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	if arg.has("quick"):
		return
	var best := INF
	for turn in int(arg.get("turns", "3")):
		best = minf(best, await _frame_ms())
	times[s] = best
	var layers := await _layers()
	print("COST %-10s| draws %4d (page %d) | tris %8d | layers all %.2f, see-through %.2f, most %.0f | %s | frame %.0f ms, %.2f of the city" % [s, draws, all - draws, tris,
		layers.x, layers.y, layers.z, _memory(), best, best / float(times["city"])])
	_parts(int(arg.get("parts", "0")))
	if arg.has("without"):
		await _without(best)


## The time of the stand without one thing after the other: what each one costs here.
func _without(whole: float) -> void:
	var said: Array[String] = []
	var env := world._eye.environment
	world._view.msaa_3d = Viewport.MSAA_DISABLED
	said.append("smooth edges %.0f" % (whole - await _best_ms()))
	PictureQuality.put(world._view, &"4x", &"100")
	env.glow_enabled = false
	said.append("glow %.0f" % (whole - await _best_ms()))
	env.glow_enabled = true
	world.freeze(true)
	said.append("all of the World %.0f" % (whole - await _best_ms()))
	world.freeze(false)
	var parts := {}
	for g in _seen_things():
		var top: Node = g
		while top.get_parent() != world._view and not top.get_parent().name in ["Street", "Fronts", "Raid"]:
			top = top.get_parent()
		if top.get_parent().name == "Fronts":
			top = top.get_parent()
		parts[top] = true
	for of: Variant in parts:
		if is_instance_valid(of) and (of as Node3D).visible:
			var n := of as Node3D
			n.visible = false
			var ms := whole - await _best_ms()
			if not is_instance_valid(n):
				continue
			n.visible = true
			if ms > whole * 0.03:
				said.append("%s %.0f" % [n.name, ms])
	print("  of its %.0f ms: " % whole, ", ".join(said))


func _best_ms() -> float:
	return minf(await _frame_ms(), await _frame_ms())


func _frame_ms() -> float:
	var frames := FRAMES_SOFT if RenderingServer.get_video_adapter_name().contains("llvmpipe") else FRAMES_CARD
	await get_tree().process_frame
	var start := Time.get_ticks_usec()
	for i in frames:
		await get_tree().process_frame
	return (Time.get_ticks_usec() - start) / 1000.0 / frames


func _go(s: String) -> void:
	match s:
		"city", "title", "core", "run":
			lab.show_at(s, 0.0)
		"half":
			world.show_from((lab.before as WorldPose).mix(lab.picked, 0.5))
		"low":
			world.show_from((lab.before as WorldPose).mix(lab.picked, 0.25))
		"choice":
			var data := WorldRouteData.of_graph(world, SITE, RouteLab.graph(), "solace")
			route = WorldRouteView.new()
			add_child(route)
			route.setup(data, null, "L2_1", ["L1_0", "L2_1"], ["L3_0", "L3_1", "L3_2"])
			await get_tree().process_frame
			route.wake_on_street()
			route.rig._process(5.0)
		"room":
			if route == null:
				await _go("choice")
			var p := RoomPassage.new()
			add_child(p)
			p.start(route, "L3_1", "in_fight")
			p.complete_motion()
			route.rig._process(5.0)
		"raid_map", "raid_close":
			if board == null:
				_open_raid()
			board.process_mode = Node.PROCESS_MODE_INHERIT
			if s == "raid_close":
				for step in board.look.look_steps.size():
					board.look_closer(board.size * 0.5, true)
					for i in 40:
						board._move_camera(0.1)
			for i in 6:
				await get_tree().process_frame
			board.process_mode = Node.PROCESS_MODE_DISABLED  # the picture stands
			board.stage.look_from(CityPose.of(board.stage.camera))


func _open_raid() -> void:
	for n in get_children():
		n.free()
	route = null
	var model := RaidBoardModel.read(FIXTURES + RAID + ".json", RaidBoardCity.read(FIXTURES + "city.json"), RaidBoardBook.read(FIXTURES + "book.json"))
	CityMeshes.of_session().prepare_near(RAID, model)
	var near := CityMeshes.of_session().borrow_near(RAID)
	board = RaidBoardView.new()
	add_child(board)
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	board.open(model, 0, false, [], near)
	world.lend(board)
	raid = world.open_raid(board.stage, near)
	raid.front(Vector2.ZERO, 100000.0)
	raid.things(1.0)


func _memory() -> String:
	return "textures %d MB, buffers %d MB" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1048576]


## How many layers of paint lie over one another: (on average, of see-through ones, at the worst place).
func _layers() -> Vector3:
	var all := await _painted()
	var hidden: Array[GeometryInstance3D] = []
	for g in _seen_things():
		if _see_through(g):
			hidden.append(g)
			g.visible = false
	var solid := await _painted()
	for i in hidden.size():
		if is_instance_valid(hidden[i]):  # a mark can be gone by now
			hidden[i].visible = true
	return Vector3(all.x, all.x - solid.x, all.y)


func _painted() -> Vector2:
	var v := world._view
	var was := v.msaa_3d
	var env := world._eye.environment
	world._eye.environment = null
	v.msaa_3d = Viewport.MSAA_DISABLED
	v.debug_draw = Viewport.DEBUG_DRAW_OVERDRAW
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := v.get_texture().get_image()
	v.debug_draw = Viewport.DEBUG_DRAW_DISABLED
	v.msaa_3d = was
	world._eye.environment = env
	img.convert(Image.FORMAT_RGBAF)
	var sum := 0.0
	var most := 0.0
	var n := 0
	for y in range(0, img.get_height(), 4):
		for x in range(0, img.get_width(), 4):
			var c := img.get_pixel(x, y).srgb_to_linear().r
			sum += c
			most = maxf(most, c)
			n += 1
	var by := layer_adds if layer_adds > 0.0 else 1.0
	return Vector2(sum / n, most) / by


## One quad before an empty picture.
func _one_layer() -> void:
	var v := SubViewport.new()
	v.size = Vector2i(64, 64)
	v.own_world_3d = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	v.debug_draw = Viewport.DEBUG_DRAW_OVERDRAW
	add_child(v)
	var eye := Camera3D.new()
	v.add_child(eye)
	var quad := MeshInstance3D.new()
	quad.mesh = QuadMesh.new()
	quad.scale = Vector3(9, 9, 1)
	quad.position.z = -2.0
	v.add_child(quad)
	var got: Array[float] = []
	for on in [true, false]:
		quad.visible = on
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		got.append(v.get_texture().get_image().get_pixel(32, 32).srgb_to_linear().r)
	print("COST overdraw picture: one quad ", got[0], ", none ", got[1])
	layer_adds = got[0] - got[1]
	v.queue_free()


func _seen_things() -> Array[GeometryInstance3D]:
	var out: Array[GeometryInstance3D] = []
	var planes := world._eye.get_frustum()
	for n in world._view.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if g.is_visible_in_tree() and _in_picture(g, planes):
			out.append(g)
	return out


static func _in_picture(g: GeometryInstance3D, planes: Array[Plane]) -> bool:
	if g.extra_cull_margin > 1000.0:
		return true
	var box := g.global_transform * (g.custom_aabb if g.custom_aabb.has_volume() else g.get_aabb())
	for p in planes:
		if p.distance_to(box.get_support(-p.normal)) > 0.0:
			return false
	return true


static func _see_through(g: GeometryInstance3D) -> bool:
	var m := g.material_override
	if m == null and g is MeshInstance3D and (g as MeshInstance3D).mesh != null and (g as MeshInstance3D).mesh.get_surface_count() > 0:
		m = (g as MeshInstance3D).get_active_material(0)
	if m == null and g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh != null:
		m = (g as MultiMeshInstance3D).multimesh.mesh.surface_get_material(0)
	if m is ShaderMaterial and (m as ShaderMaterial).shader != null:
		var code := (m as ShaderMaterial).shader.code
		return RegEx.create_from_string("\\bALPHA\\b\\s*[*]?=").search(code) != null or code.contains("blend_add") or code.contains("hint_screen_texture") or code.contains("hint_depth_texture")
	return m is BaseMaterial3D and (m as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED


static func _tris(g: GeometryInstance3D) -> int:
	var mesh: Mesh = null
	var times_drawn := 1
	if g is MeshInstance3D:
		mesh = (g as MeshInstance3D).mesh
	elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh != null:
		var many := (g as MultiMeshInstance3D).multimesh
		mesh = many.mesh
		times_drawn = many.visible_instance_count if many.visible_instance_count >= 0 else many.instance_count
	if not mesh is ArrayMesh:
		return times_drawn * (12 if mesh is BoxMesh else 2)
	var n := 0
	for i in mesh.get_surface_count():
		var of := (mesh as ArrayMesh).surface_get_array_index_len(i)
		n += (of if of > 0 else (mesh as ArrayMesh).surface_get_array_len(i)) / 3
	return n * times_drawn


## The `most` greatest groups in the picture, by the name of their node or its parent.
func _parts(most: int) -> void:
	if most <= 0:
		return
	var by := {}
	for g in _seen_things():
		var called := "%s/%s" % [g.get_parent().name, String(g.name).rstrip("0123456789").get_slice("@", 1) if String(g.name).begins_with("@") else String(g.name).rstrip("0123456789_")]
		if not by.has(called):
			by[called] = {"name": called, "n": 0, "tris": 0, "glass": 0}
		by[called]["n"] += 1
		by[called]["tris"] += _tris(g)
		by[called]["glass"] += 1 if _see_through(g) else 0
	for key: String in ["tris", "n"]:
		var list := by.values()
		list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a[key] > b[key] if a[key] != b[key] else a["name"] < b["name"])
		print("  by ", key, ": ", ", ".join(list.slice(0, most).map(func(e: Dictionary) -> String: return "%s x%d %dk%s" % [e["name"], e["n"], e["tris"] / 1000, " see-through" if e["glass"] > 0 else ""])))
