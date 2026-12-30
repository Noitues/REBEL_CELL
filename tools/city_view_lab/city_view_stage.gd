class_name CityViewStage
extends TextureRect
## Lab: the browser city from the city view's slant, lit by whose ground it is. The same meshes as the raid board's
## (RaidBoardMesher), other light: a district map says whose each spot is, `set_ground` what state each district is in, so
## a district's lights go on by one number.

const DIR := "res://tools/city_view_lab/"
const FIXTURES := "res://tools/raid_board_lab/fixtures/"
const CACHE := "user://city_view_lab_%s.res"
## How many districts the shaders know (`city_view.gdshaderinc`).
const MOST := 32
const SLANT := Vector2(135, 40)
## The part of the city whose houses are drawn with their roofs' detail (metres).
const NEAR := Rect2(-3400, -3500, 7300, 5200)
const ALL := Rect2(-6500, -6500, 13000, 13000)

var look: RaidBoardLookData = RaidBoardView.LOOK
var camera := CityIsoCamera.new()
var sites: Array = []
var _view := SubViewport.new()
var _eye := Camera3D.new()
var _mats: Array[ShaderMaterial] = []


func _init() -> void:
	name = "Stage"
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.msaa_3d = Viewport.MSAA_4X
	_view.own_world_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	texture = _view.get_texture()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = look.sky
	env.glow_enabled = true
	env.glow_hdr_threshold = 0.95
	env.glow_intensity = 0.8
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	_eye.environment = env
	_eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	_eye.keep_aspect = Camera3D.KEEP_WIDTH
	_view.add_child(_eye)
	camera.yaw_deg = SLANT.x
	camera.pitch_deg = SLANT.y
	camera.distance = look.distance


## Builds the city (once; the next start reads it back) for a screen of `screen` px.
func open(screen: Vector2) -> void:
	camera.viewport = screen
	_view.size = Vector2i(screen * get_viewport().get_final_transform().get_scale())
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + "districts.json"))
	sites = d["sites"]
	var map := ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path(DIR + "districts.png")))
	var meshes := _meshes()
	for key: String in meshes:
		var m := ShaderMaterial.new()
		m.shader = load(DIR + "city_view_%s.gdshader" % key)
		m.set_shader_parameter(&"district_map", map)
		m.set_shader_parameter(&"map_from", float(d["from"]) * look.metre)
		m.set_shader_parameter(&"map_wide", (float(d["to"]) - float(d["from"])) * look.metre)
		m.set_shader_parameter(&"metre", look.metre)
		_mats.append(m)
		var node := MeshInstance3D.new()
		node.name = key.capitalize()
		node.mesh = meshes[key]
		node.material_override = m
		_view.add_child(node)


func _meshes() -> Dictionary:
	var out := {}
	for key in ["building", "ground", "street"]:
		if ResourceLoader.exists(CACHE % key):
			out[key] = load(CACHE % key)
	if out.size() == 3:
		return out
	var model := RaidBoardModel.new()
	model.city = RaidBoardCity.read(FIXTURES + "city.json")
	var none := []
	none.resize(model.city.blocks.size())
	none.fill(0)
	model.data = {"blocks": none, "streets": [], "targets": [], "box": [NEAR.position.x, NEAR.position.y, NEAR.end.x, NEAR.end.y]}
	var mesher := RaidBoardMesher.new(look)
	out["ground"] = mesher.ground(model, ALL)
	out["building"] = mesher.buildings(model, ALL)[0]
	out["street"] = mesher.streets(model, ALL)
	for key: String in out:
		ResourceSaver.save(out[key], CACHE % key)
	return out


## `state[id]` = (power, free, shut, picked), each 0 to 1, of the district with that id.
func set_ground(state: Dictionary) -> void:
	var list := PackedVector4Array()
	list.resize(MOST)
	for id: int in state:
		list[id] = state[id]
	_all(&"ground_state", list)


## Light on places: `spots` = (x, z in metres, reach in metres, strength), at most 8.
func set_spots(spots: Array) -> void:
	var list := PackedVector4Array()
	for s: Vector4 in spots.slice(0, 8):
		list.append(Vector4(s.x * look.metre, s.y * look.metre, s.z * look.metre, s.w))
	list.resize(8)
	_all(&"spots", list)


## Fires that still burn: `list` = (x, z in metres, reach in metres, strength), at most 12.
func set_fires(list: Array) -> void:
	var out := PackedVector4Array()
	for s: Vector4 in list.slice(0, 12):
		out.append(Vector4(s.x * look.metre, s.y * look.metre, s.z * look.metre, s.w))
	out.resize(12)
	_all(&"fire_spots", out)


## All of the city `share` darker, but for what stands in a light.
func set_hush(share: float) -> void:
	_all(&"all_dark", share)


func _all(key: StringName, value: Variant) -> void:
	for m in _mats:
		m.set_shader_parameter(key, value)


## Puts city point `at` (metres) on screen px `on`, the screen `wide` metres across.
func aim(at: Vector2, wide: float, on: Vector2) -> void:
	camera.ortho = wide * look.metre
	camera.target = Vector3(at.x, 0, at.y) * look.metre
	camera.target += camera.target - camera.unproject(on)
	_eye.transform = camera.transform()
	_eye.size = camera.ortho
	_eye.far = look.distance * 2.0


## Draws the city once more; between stills it need not be drawn again.
func shoot() -> void:
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE


## The pose at rest: every site of `ids` inside `room` (px), the screen at least `least` metres wide: [city point, metres across, its px].
func fit(ids: Array, room: Rect2, least: float) -> Array:
	var pts := PackedVector2Array()
	aim(Vector2.ZERO, least, camera.viewport * 0.5)
	for id: int in ids:
		pts.append(pixel(at(id)))
	if CityViewMarks.THEIRS in ids:
		pts.append(pixel(at(CityViewMarks.THEIRS)) - Vector2(0, CityViewMarks.TOWER))  # it stands clear of the Heat line
	var box := PencilShapes.bounds(pts)
	var wide := least * maxf(1.0, maxf(box.size.x / room.size.x, box.size.y / room.size.y))
	var w := camera.unproject(box.get_center()) / look.metre
	return [Vector2(w.x, w.z), wide, room.get_center()]


## The pose with site `id` picked, from the pose at rest: closer by `share`, the site `pull` of the way to screen px `to`.
func lean(rest: Array, id: int, share: float, pull: float, to: Vector2) -> Array:
	aim(rest[0], rest[1], rest[2])
	return [at(id), float(rest[1]) * share, pixel(at(id)).lerp(to, pull)]


func pixel(p: Vector2, up: float = 0.0) -> Vector2:
	return camera.project(Vector3(p.x, up, p.y) * look.metre)


func px(metres: float) -> float:
	return metres * look.metre / camera.bu_per_px()


func site(id: int) -> Dictionary:
	return sites[id - 1]


func at(id: int) -> Vector2:
	return Vector2(float(site(id)["x"]), float(site(id)["y"]))
