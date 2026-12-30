extends Control
## Prototype for the group "world" (docs/storyboards/WORLD.md): from the city view down into the street before a real place, and back, in one take. A frame
## depends only on the edge and the time.
##   bash tools/cloud/render.sh <out.avi> 12 res://tools/transition_lab/world_lab.tscn -- --edge=down|up
##   ... world_lab.tscn -- --out=<dir> --stills=down:0.0,down:3.0     (single frames)      --site=<id>:<street>

const FIX := "res://tools/raid_board_lab/fixtures/city.json"
const LONG := {"down": 9.6, "up": 5.0}
const STREETS := {13: 1720, 11: 1316, 5: 1904}
const RUN := 420.0
## The narrowest lens the slant opens from: the picture of the orthographic view, to the pixel.
const LEAST_LENS := 0.1

var city := WorldCity.new(load(CityViewLookData.CONFIG_PATH))
var campaign := CityLabCampaign.new()
var site := 13
var picked: CityPose
var before: CityPose  # in the street, before the first rooms
var over: CityPose
var on: CityPose  # further along it
var _edge := ""
var _t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var arg := {}
	for a in OS.get_cmdline_user_args():
		var q := a.trim_prefix("--").split("=")
		arg[q[0]] = q[1] if q.size() > 1 else ""
	await get_tree().process_frame
	add_child(city)
	city.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	site = int(arg.get("site", "13"))
	campaign.free.append(site)
	campaign.ours.erase(site)
	var t := Time.get_ticks_msec()
	var far := CityFar.build(RaidBoardCity.read(FIX), RaidBoardView.LOOK)
	print("FAR ms ", Time.get_ticks_msec() - t)
	var at: Vector2 = campaign.sites[site]["at"]
	city.prepare(far, at, STREETS[site], RUN, 7)
	print("TOOK ms ", city.took, " tris ", city.fronts.summary["tris"], " signs ", city.fronts.summary["signs"], " row ", city.street.row.size(), " columns ", city.street.columns)
	city.open(far.city, CityLabCampaign.MAP, campaign.from, campaign.to, size)
	city.join()
	_facts(at)
	_poses(at)
	if arg.has("stills"):
		for s: String in (arg["stills"] as String).split(","):
			var q := s.split(":")
			show_at(q[0], float(q[1]))
			for i in 3:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var to := (arg["out"] as String).path_join("%s_%s.png" % [q[0], q[1]])
			get_viewport().get_texture().get_image().save_png(to)
			print("STILL ", to, " draws ", _info(RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), " tris ", _info(RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME), " video MB ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576)
		get_tree().quit()
		return
	_edge = arg.get("edge", "down")
	show_at(_edge, 0.0)


func _info(what: RenderingServer.ViewportRenderInfo) -> int:
	return RenderingServer.viewport_get_render_info(city._view.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, what)


func _facts(at: Vector2) -> void:
	var m := campaign.model()
	city.set_places(m)
	var state := {}
	for id: int in m.sites:
		state[id] = Vector4(1.0 if id in m.ours else 0.0, 0.0, 0.0 if id in m.ours or id in m.free else 0.6, 1.0 if id == site else 0.0)
	city.set_ground(state)
	city.set_spots([])


func _poses(at: Vector2) -> void:
	var m := city.look.metre
	var lean := city.leaned(city.rest(campaign.model()), site)
	picked = CityPose.new(Vector3(lean.x, 0, lean.y) * m, city.look.yaw_deg, city.look.pitch_deg, lean.z * m, 0.0)
	var s := city.street
	var yaw := rad_to_deg(atan2(-s.far.y, s.far.x))
	before = _in_street(s, yaw + 9.0, 40.0, 126.0)
	on = _in_street(s, yaw + 7.0, 78.0, 126.0)
	over = _in_street(s, yaw + 5.0, (s.from_u + s.to_u) * 0.5, 400.0)
	print("STREET yaw ", yaw, " from yaw ", picked.yaw)


func _in_street(s: WorldStreetPlan, yaw: float, u: float, wide: float) -> CityPose:
	var p := s.point(u, 12.0) * city.look.metre
	return CityPose.new(Vector3(p.x, 2.2, p.y), yaw, 7.0, wide * city.look.metre, 52.0)


## The way down: the picture halves evenly; the eye turns with it and lies down only when it is near.
func pose_at(edge: String, t: float) -> CityPose:
	var k := clampf((t - 0.6) / 6.4, 0.0, 1.0)
	if edge == "up":
		k = 1.0 - clampf((t - 0.3) / 4.2, 0.0, 1.0)
	if k <= 0.0:
		return picked
	var e := smoothstep(0.0, 1.0, k)
	var p := CameraPath.between(picked, before, e)
	p.pitch = lerpf(picked.pitch, before.pitch, smoothstep(0.42, 1.0, e))
	p.lens = LEAST_LENS * pow(before.lens / LEAST_LENS, smoothstep(0.0, 0.9, e))
	if edge == "down" and t > 7.0:
		p = CameraPath.between(before, on, smoothstep(0.0, 1.0, (t - 7.0) / 2.6))
	return p


func show_at(edge: String, t: float) -> void:
	if edge == "over":  # the whole run
		city.show_from(over)
		return
	city.show_from(pose_at(edge, t))


func _process(delta: float) -> void:
	if _edge == "":
		return
	show_at(_edge, minf(_t, LONG[_edge]))
	_t += delta
	if _t > float(LONG[_edge]) + 0.4:
		print("DONE")
		get_tree().quit()
