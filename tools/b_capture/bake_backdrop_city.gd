extends Node
## PERF2 / PERF3: renders a CityBackdropLook's live city (BlurredCityBackdrop with p_live, the title's look by default) at
## BAKE_SIZE once every chunk is built and saves, for the title to draw under its blur in place of a live city:
## - the city picture without its moving lights (--out, res://assets/title/title_city.png);
## - PERF3 (designer 2026-11-23: "make the city alive animations a shader maybe, so the title screen stays animated"): the moving
##   lights as a scene (--life_out, res://assets/title/title_life.scn): the city's motion groups (street and sky-lane cars, holo
##   billboards, aviation lights, the Heat rig), with the view's camera, on black (the neon stays in the picture: WITH_NEON). Their motion is in their shaders
##   (TIME), so the title replays it in a small viewport added over the picture; no city is built.
## Windowed only:
##   python tools/run_windowed.py --log <log> -- --resolution 1920x1080 res://tools/b_capture/bake_backdrop_city.tscn -- [--out=<png>] [--life_out=<scn>]
## Then `godot --headless --import` (the look's `baked` and `life` point at both).

const BAKE_SIZE := Vector2i(1920, 1080)
const TITLE_LOOK := preload("res://content/config/b_title_look.tres")
## Frames for the motion layers and the neon to settle after the last chunk, and the cap on the wait for the city.
const SETTLE := 120
const CITY_WAIT_CAP := 3600
## Frames for the picture to redraw after the moving lights are hidden.
const HIDE_SETTLE := 4
## The neon joins the life scene (its flicker) or stays in the picture: the whole city's neon mesh made the scene ~40 MB.
const WITH_NEON := false
## Frames between the two reads of each motion clock (its rate: the title advances the clocks itself, no motion script runs).
const CLOCK_FRAMES := 30


## The life nodes' shader materials driven by a `clock` uniform (the motion layers set it each frame).
static func clock_mats(nodes: Array[Node3D]) -> Array[ShaderMaterial]:
	var out: Array[ShaderMaterial] = []
	var stack: Array[Node] = []
	stack.append_array(nodes)
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		var g := n as GeometryInstance3D
		if g != null and g.material_override is ShaderMaterial:
			var m := g.material_override as ShaderMaterial
			if m.get_shader_parameter(&"clock") != null and not out.has(m):
				out.append(m)
	return out

var out_path := "res://assets/title/title_city.png"
var life_path := "res://assets/title/title_life.scn"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_path = a.trim_prefix("--out=")
		elif a.begins_with("--life_out="):
			life_path = a.trim_prefix("--life_out=")
	get_window().size = BAKE_SIZE
	var look: CityBackdropLook = TITLE_LOOK.city_look
	for a in OS.get_cmdline_user_args():  # framing tries: --ortho=1600 --anchor=0.9,0.3 --lift=60 (a copy of the look; the .tres is untouched)
		if a.begins_with("--ortho=") or a.begins_with("--anchor=") or a.begins_with("--lift=") or a.begins_with("--yaw=") or a.begins_with("--lscale=") or a.begins_with("--density="):
			if look == TITLE_LOOK.city_look:
				look = look.duplicate() as CityBackdropLook
			var v := a.get_slice("=", 1)
			if a.begins_with("--ortho="):
				look.ortho = v.to_float()
			elif a.begins_with("--lift="):
				look.lift = v.to_float()
			elif a.begins_with("--yaw="):
				look.yaw_deg = v.to_float()
			elif a.begins_with("--lscale="):  # LIFE4: the cars' light size (the look's traffic_light_scale)
				look.traffic_light_scale = v.to_float()
			elif a.begins_with("--density="):
				look.traffic_density = v.to_float()
			else:
				look.anchor = Vector2(v.get_slice(",", 0).to_float(), v.get_slice(",", 1).to_float())
	var bd := BlurredCityBackdrop.new(look, TITLE_LOOK.city_corp, true)
	add_child(bd)
	_run.call_deferred(bd)


static func _abs(p: String) -> String:
	return ProjectSettings.globalize_path(p) if p.begins_with("res://") else p


## The moving lights of `view` (the motion groups and the neon), the nodes the life scene copies.
static func life_nodes(bd: BlurredCityBackdrop) -> Array[Node3D]:
	var out: Array[Node3D] = []
	if bd.city_motion != null and bd.city_motion.layers != null:
		var names: Array = bd.city_motion.layers.groups.keys()
		names.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
		for n: StringName in names:
			out.append(bd.city_motion.layers.groups[n])
	if WITH_NEON and bd.city.neon != null:
		out.append(bd.city.neon)
	return out


## The life scene: the view's camera (no children), a black world and copies of `nodes` (no scripts), all owned by the root.
static func life_scene(bd: BlurredCityBackdrop, nodes: Array[Node3D]) -> PackedScene:
	var root := Node3D.new()
	root.name = "TitleLife"
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.name = "Env"
	we.environment = env
	root.add_child(we)
	var cam := Camera3D.new()
	var src := bd.city.camera
	cam.name = "Camera"
	cam.projection = src.projection
	cam.keep_aspect = src.keep_aspect
	cam.size = src.size
	cam.fov = src.fov
	cam.near = src.near
	cam.far = src.far
	cam.h_offset = src.h_offset
	cam.v_offset = src.v_offset
	cam.frustum_offset = src.frustum_offset
	cam.cull_mask = src.cull_mask
	cam.transform = src.global_transform
	cam.current = true
	root.add_child(cam)
	for nd in nodes:
		var c := nd.duplicate() as Node3D
		c.visible = true
		c.transform = nd.global_transform
		root.add_child(c)
	_strip(root, root)
	var ps := PackedScene.new()
	ps.pack(root)
	root.free()
	return ps


static func _strip(n: Node, owner: Node) -> void:
	for c in n.get_children():
		c.set_script(null)
		c.owner = owner
		_strip(c, owner)


func _run(bd: BlurredCityBackdrop) -> void:
	for i in CITY_WAIT_CAP:
		if bd.city != null and bd.city_in() and bd.city.built():
			break
		await get_tree().process_frame
	for i in SETTLE:
		await get_tree().process_frame
	if bd.city_motion != null and bd.city_motion.layers != null and bd.city_motion.layers.cfg.title_traffic:
		bd.city_motion.layers.set_plan_hide(0.0)  # LIFE4: the sky-lane cars (and the lane guides) stay in the title's life scene
		for i in HIDE_SETTLE:
			await get_tree().process_frame
	var nodes := life_nodes(bd)
	var mats := clock_mats(nodes)
	var c0: Array[float] = []
	for m in mats:
		c0.append(float(m.get_shader_parameter(&"clock")))
	var t0 := Time.get_ticks_usec()
	for i in CLOCK_FRAMES:
		await get_tree().process_frame
	var dt := float(Time.get_ticks_usec() - t0) / 1e6
	for i in mats.size():
		mats[i].set_meta(&"clock_rate", (float(mats[i].get_shader_parameter(&"clock")) - c0[i]) / maxf(dt, 0.001))
	var life := life_scene(bd, nodes)
	for nd in nodes:
		nd.visible = false
	for i in HIDE_SETTLE:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img: Image = bd.city.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(_abs(out_path.get_base_dir()))
	var err := img.save_png(_abs(out_path))
	var err2 := ResourceSaver.save(life, life_path)
	print("BAKE %s %s err %d | life %s nodes %d clocks %d err %d | built %s" % [out_path, str(img.get_size()), err, life_path, nodes.size(),
		mats.size(), err2, str(bd.city.built())])
	get_tree().quit(0 if err == OK and err2 == OK else 1)
