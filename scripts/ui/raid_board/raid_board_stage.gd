class_name RaidBoardStage
extends TextureRect
## The real city under a slow-burn raid: the 3D ground, buildings and streets, dimmed so the marks lead, with the raid's
## own streets as a blueprint on the actual street grid. The raid changes its light: a BLACKOUT puts the windows out,
## a CAR FIRE lights the walls. It also holds the camera every mark is placed with.

const SPOTS := 12
const SHADERS := {
	"ground": preload("res://shaders/raid_board/raid_ground.gdshader"), "building": preload("res://shaders/raid_board/raid_building.gdshader"),
	"lines": preload("res://shaders/raid_board/raid_lines.gdshader"), "street": preload("res://shaders/raid_board/raid_street.gdshader"),
	"plan": preload("res://shaders/raid_board/raid_plan.gdshader"),
}
## Camera width used to measure the raid before it is fitted.
const MEASURE := 1000.0
## City drawn past the edges of the screen (metres), so a tower's foot off screen still shows its top.
const OVERDRAW := 160.0

var look: RaidBoardLookData
var camera := CityIsoCamera.new()
var model: RaidBoardModel
var _view := SubViewport.new()
var _eye := Camera3D.new()
var _mats: Dictionary = {}
var _meshes: Dictionary = {}


func _init(p_look: RaidBoardLookData) -> void:
	look = p_look
	name = "Stage"
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.name = "City"
	_view.msaa_3d = Viewport.MSAA_4X
	_view.own_world_3d = true
	add_child(_view)
	texture = _view.get_texture()
	resized.connect(_sharpen)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = look.sky
	_eye.environment = env
	_eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	_eye.keep_aspect = Camera3D.KEEP_WIDTH
	_view.add_child(_eye)
	for key: String in SHADERS:
		var m := ShaderMaterial.new()
		m.shader = SHADERS[key]
		_mats[key] = m
		var node := MeshInstance3D.new()
		node.name = key.capitalize()
		node.material_override = m
		node.custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)
		_view.add_child(node)
		_meshes[key] = node
	(_mats["plan"] as ShaderMaterial).render_priority = 1
	_all(&"far_light", look.far_light)
	_all(&"focus_fall", look.far_fall * look.metre)
	_all(&"fire_color", look.fire)
	(_mats["ground"] as ShaderMaterial).set_shader_parameter(&"hatch", look.border_dmz)
	(_mats["ground"] as ShaderMaterial).set_shader_parameter(&"metre", look.metre)
	for key: String in ["street", "plan"]:
		(_mats[key] as ShaderMaterial).set_shader_parameter(&"asphalt", look.asphalt)
		(_mats[key] as ShaderMaterial).set_shader_parameter(&"plan_fill", look.plan_fill)


func _all(key: StringName, value: Variant) -> void:
	for m: ShaderMaterial in _mats.values():
		m.set_shader_parameter(key, value)


## The city is drawn at the window's own pixels, not at the canvas size it is laid out in.
func _sharpen() -> void:
	if is_inside_tree():
		_view.size = Vector2i((size * get_viewport().get_final_transform().get_scale()).max(Vector2(2, 2)))


## Builds the city round `p_model`'s raid and frames it for a screen of `screen` px.
func show_raid(p_model: RaidBoardModel, screen: Vector2) -> void:
	model = p_model
	_sharpen()
	_fit(screen)
	var area := _seen(screen)
	var mesher := RaidBoardMesher.new(look)
	(_meshes["ground"] as MeshInstance3D).mesh = mesher.ground(model, area)
	var b := mesher.buildings(model, area)
	(_meshes["building"] as MeshInstance3D).mesh = b[0]
	(_meshes["lines"] as MeshInstance3D).mesh = b[1]
	(_meshes["street"] as MeshInstance3D).mesh = mesher.streets(model, area)
	(_meshes["plan"] as MeshInstance3D).mesh = mesher.plan(model, area)
	var box: Array = model.data["box"]
	_all(&"focus_box", Vector4(box[0], box[1], box[2], box[3]) * look.metre)
	set_light({})


## The camera that shows every corner of the raid as large as the look's safe room allows.
func _fit(screen: Vector2) -> void:
	camera.yaw_deg = look.yaw_deg
	camera.pitch_deg = look.pitch_deg
	camera.distance = look.distance
	camera.viewport = screen
	camera.ortho = MEASURE
	camera.target = Vector3.ZERO
	var k := screen.y / 1080.0
	var room := Rect2(look.safe.x * k, look.safe.y * k, screen.x - (look.safe.x + look.safe.z) * k, screen.y - (look.safe.y + look.safe.w) * k)
	var pts := PackedVector2Array()
	for c in model.corners:
		pts.append(pixel(c))
	var box := PencilShapes.bounds(pts)
	camera.ortho = MEASURE * maxf(box.size.x / room.size.x, box.size.y / room.size.y)
	camera.target = camera.unproject(screen * 0.5)
	pts.clear()
	for c in model.corners:
		pts.append(pixel(c))
	camera.target = camera.unproject(screen * 0.5 + PencilShapes.bounds(pts).get_center() - room.get_center())
	_eye.transform = camera.transform()
	_eye.size = camera.ortho
	_eye.far = look.distance * 2.0


func _seen(screen: Vector2) -> Rect2:
	var pts := PackedVector2Array()
	for p: Vector2 in [Vector2.ZERO, Vector2(screen.x, 0), screen, Vector2(0, screen.y)]:
		var w := camera.unproject(p) / look.metre
		pts.append(Vector2(w.x, w.z))
	return PencilShapes.bounds(pts, OVERDRAW)


## Screen pixel of city point `p` (metres).
func pixel(p: Vector2) -> Vector2:
	return camera.project(Vector3(p.x, 0.0, p.y) * look.metre)


## City point (metres) under screen pixel `p`.
func city_point(p: Vector2) -> Vector2:
	var w := camera.unproject(p) / look.metre
	return Vector2(w.x, w.z)


## Screen pixels of `metres` across.
func px(metres: float) -> float:
	return metres * look.metre / camera.bu_per_px()


## The light frame `f` leaves on the city: blackouts and fires, one spot per corner they cover.
func set_light(f: Dictionary) -> void:
	_all(&"dark_spots", _spots(f.get("dark", []), 1.0))
	_all(&"fire_spots", _spots(f.get("fires", []), look.fire_light))


## How far (metres) effect `z` reaches from its corner: one round spot over every corner it covers.
func reach_of(z: Dictionary) -> float:
	var r := look.effect_radius
	for n: float in z["area"]:
		r = maxf(r, model.corners[int(n)].distance_to(model.corners[int(z["at"])]) + look.effect_radius)
	return r


## One spot per effect of `list`, `wide` times its own reach.
func _spots(list: Array, wide: float) -> PackedVector4Array:
	var out := PackedVector4Array()
	for z: Dictionary in list:
		var at := model.corners[int(z["at"])]
		var r := reach_of(z) * wide
		if out.size() < SPOTS:
			out.append(Vector4(at.x * look.metre, at.y * look.metre, r * look.metre, 1.0))
	while out.size() < SPOTS:
		out.append(Vector4.ZERO)
	return out
