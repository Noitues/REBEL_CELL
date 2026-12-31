class_name TitleCity
extends RefCounted
## The title's stand in the World: which city, where the camera stands, and the campaign's light on the way up. It holds no picture of its own:
## the World is under every screen, and what comes after the title goes on from the same stand.

var look: TitleCityLook = load(TitleCityLook.CONFIG_PATH)
var world: World
var title: WorldPose
var over: WorldPose
var core: WorldPose
var rest: WorldPose
var _model: CityViewModel
var _lit := -1.0


## Tests: taken without a screen too (the camera moves, nothing is drawn).
static var forced := false


## True when the city can be drawn here and its files are in the build.
static func takes() -> bool:
	var l := load(TitleCityLook.CONFIG_PATH) as TitleCityLook
	return (forced or CityView3D.can_render()) and FileAccess.file_exists(l.city) and FileAccess.file_exists(l.places) and ResourceLoader.exists(l.districts)


## The places of the city as facts for the World: nobody's ground yet but our HQ's.
static func places(path: String) -> Dictionary:
	var out := {}
	for s: Dictionary in (JSON.parse_string(FileAccess.get_file_as_string(path)) as Dictionary)["sites"]:
		out[int(s["id"])] = {"name": s["name"], "kind": s["kind"], "at": Vector2(s["x"], s["y"])}
	return out


func _init() -> void:
	title = framed(look.title_eye, look.title_on)
	over = framed(look.over_eye, look.over_on)
	core = framed(look.core_eye, look.core_on)


## A stand that looks from `eye` (metres, y up) and has the Core at `on` of the screen (0 to 1).
func framed(eye: Vector3, on: Vector2) -> WorldPose:
	var m := (load(CityViewLookData.CONFIG_PATH) as CityViewLookData).metre
	var k := tan(deg_to_rad(look.lens) * 0.5)
	var d := look.core - eye
	var yaw := atan2(-d.z, d.x) + atan((on.x - 0.5) * 2.0 * k)
	var pitch := asin(-d.y / d.length()) + atan((0.5 - on.y) * 2.0 * k * 9.0 / 16.0)
	var way := Vector3(cos(yaw) * cos(pitch), -sin(pitch), -sin(yaw) * cos(pitch))
	return WorldPose.new((eye + way * d.length()) * m, rad_to_deg(yaw), rad_to_deg(pitch), 2.0 * d.length() * k * m, look.lens)


## Opens the city under `screen` at the title's stand. `model`: the campaign that is saved (null: none yet).
## `stay`: the camera is on its way here (`RunBridge`) and stands where it is.
func open(screen: Control, model: CityViewModel = null, stay: bool = false) -> void:
	world = World.of_session()
	world.lend(screen)
	var now := world.shown() if stay else title  # opening it moves the camera
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(look.places))
	world.open(look.city, load(look.districts) as Texture2D, d["from"], d["to"], screen.size)
	take(model)
	world.end_of_lights(0.0)  # a campaign that was lost put them out
	show_from(now)


## The ground of `model` from now on (null: nobody's yet but our HQ's), and the stand of the city view that belongs to it. The camera
## stays where it is.
func take(model: CityViewModel) -> void:
	_model = model
	if _model == null:
		_model = CityViewModel.new()
		_model.sites = places(look.places)
		_model.ours.append(CityViewModel.HOME)
	world.set_places(_model)
	world.keep_home(world.at(CityViewModel.HOME))
	world.finish_home()
	world.set_spots([])
	world.end_of_lights(0.0)
	world.glow_front(false)  # the light follows the camera; that is not power that comes
	var stood := world.shown()
	var r := world.rest(_model)  # it moves the camera to measure
	rest = WorldPose.new(Vector3(r.x, 0, r.y) * world.look.metre, world.look.yaw_deg, world.look.pitch_deg, r.z * world.look.metre, 0.0)
	_lit = -1.0
	if stood != null:
		show_from(stood)


## The camera stands at `pose`, and the city has the light that belongs to it.
func show_from(pose: WorldPose) -> void:
	# the climb is slow, fast, slow; turned back, the lights go out evenly in time
	var climbed := clampf(inverse_lerp(look.out_from, lerpf(look.out_from, rest.pitch, look.out_by), pose.pitch), 0.0, 1.0)
	_light(0.0 if climbed >= 1.0 else 0.5 + sin(asin(1.0 - 2.0 * climbed) / 3.0))
	world.show_from(pose)


## Seen from our roof every window burns. Higher up it is a map: theirs goes dark from the edge inward until only our ground is lit.
## `share`: how far from home it still burns, 1 all of it. It follows the camera, so the way back lights the city again.
func _light(share: float) -> void:
	if share == _lit:
		return
	_lit = share
	var home := world.at(CityViewModel.HOME)
	var most := 0.0
	for id: int in _model.sites:
		most = maxf(most, world.reach(id, home))
	var ground := {}
	for id: int in _model.sites:
		var ours := id in _model.ours
		var left := clampf(pow(share, look.out_slow) * most / maxf(world.reach(id, home), 1.0), 0.0, 1.0)
		var near := ours or id in _model.near or _model.near.is_empty()
		ground[id] = Vector4(1.0, 1.0 if id in _model.free else 0.0, 0.0 if near else 1.0 - smoothstep(0.0, 0.2, left), 0.0)
		world.set_front(id, home, 1.0 if ours else left)
	world.set_ground(ground)


## The lights go out for good: the Core, then everything from there to our feet, our own last. `share`: 0 all lit, 1 all dark.
func go_dark(share: float) -> void:
	var powers: Array[float] = []
	powers.resize(GenomeCore.POWERS)
	powers.fill(1.0 - smoothstep(0.0, look.quit_core, share))
	world.core.set_levels(powers)
	world.end_of_lights()
	var home := world.at(CityViewModel.HOME)
	var left := home.distance_to(GenomeCore.SITE) * pow(1.0 - share, 1.0 / look.out_slow)
	for id: int in _model.sites:
		world.set_front(id, home, 0.0 if share >= 1.0 else clampf(left / maxf(world.reach(id, home), 1.0), 0.0, 1.0))


## From our roofs to the one we are going to overthrow, in one go.
func to_core() -> CameraPath:
	return CameraPath.new(world.shown()).to(over, look.to_over, &"fall").to(core, CameraPath.land_seconds(title, over, look.to_over, over, core), &"land")


## Up to the city view's own stand.
func to_rest() -> CameraPath:
	return CameraPath.new(world.shown()).to(rest, look.to_rest)


## Home again, from wherever the camera is.
func to_title() -> CameraPath:
	return CameraPath.new(world.shown()).to(title, look.from_rest if world.shown().pitch > look.out_from else look.from_core)


## Down to `goal` in the street of the run at `site`: past the city view, high over the street for a moment, and there.
func to_run(site: int, goal: WorldPose) -> CameraPath:
	return CameraPath.new(world.shown()).to(_high(site, goal), look.run_fall, &"fall").to(goal, look.run_land, &"land")


## Up out of the street of `site` and home.
func from_run(site: int) -> CameraPath:
	return CameraPath.new(world.shown()).to(_high(site, world.shown()), look.run_up, &"fall").to(title, look.run_home, &"land")


func _high(site: int, turned: CityPose) -> WorldPose:
	var at := world.at(site) * world.look.metre
	return WorldPose.new(Vector3(at.x, 0.0, at.y), turned.yaw, look.run_pitch, look.run_wide * world.look.metre, look.lens)


## The title's stand as the end of a campaign knows stands (`HqPose`): the same picture.
func stand() -> HqPose:
	var yaw := deg_to_rad(title.yaw)
	var pitch := deg_to_rad(title.pitch)
	return HqPose.new(look.title_eye, Vector3(cos(yaw) * cos(pitch), -sin(pitch), -sin(yaw) * cos(pitch)), look.lens, look.title_eye.distance_to(look.core))
