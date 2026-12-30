class_name WorldRoom
extends Node3D
## The hall behind one bay of the run's street in the `World` (storyboard group "rooms", docs/storyboards/transitions/group_rooms.md): what one sees through
## the window and flies into. It stands in its house's own holder, so it has the house's place and scale; every hall has the same size, whatever
## its window. It gives the poses of the camera in it; it never moves the camera and changes no state. Local axes: BU, x along the street, y up, -z into the house.

## The hall's shape, `passages.common.hall`.
var look: Dictionary = {}
var kind := ""
var _elite := false
## The hall's mesh with its material (`route_room.gdshader`): the back wall is in it.
var hall: MeshInstance3D = null
var _room: Dictionary = {}
## World's name of its bay, "r<step>_<lane>".
var id := ""
var _mat: ShaderMaterial = null
## The middle of the hall's back wall, local.
var _wall := Vector3.ZERO
## The window, local: its middle, and its size.
var window := Vector3.ZERO
var window_size := Vector2.ZERO
## Where the hall begins behind the wall, local z.
var _front := 0.0
var _world: World = null


## The hall behind bay `id` of `street`, a `p_kind` room of corporation `corp_id`; null when the street has no such bay. It goes when it is freed.
static func behind(street: WorldStreet, p_id: String, p_kind: String, elite: bool, corp_id: String) -> WorldRoom:
	var bay: MeshInstance3D = street.fronts.rooms.get(p_id) if street != null else null
	if bay == null or not StreetRoomKit.is_kind(p_kind):
		return null
	var out := WorldRoom.new()
	out.name = "Hall_" + p_id
	out.id = p_id
	out._build(bay.mesh.get_aabb(), p_kind, elite, corp_id)
	bay.get_parent().add_child(out)
	return out


## A hall of its own, in no house of a street: a `p_kind` room of `corp_id` that whoever asks for it places. It has no window, and no hole in the World.
static func alone(p_kind: String, elite: bool, corp_id: String) -> WorldRoom:
	var out := WorldRoom.new()
	out.name = "Hall"
	out._build(AABB(Vector3.ONE * -0.5, Vector3.ONE), p_kind, elite, corp_id)
	out._mat.set_shader_parameter(&"window_half", Vector2.ZERO)
	out.get_node(^"Window").free()
	return out


func _build(bay: AABB, p_kind: String, elite: bool, corp_id: String) -> void:
	var cfg := StreetRouteConfigData.shipped()
	look = cfg.passages["common"]["hall"]
	kind = p_kind
	_elite = elite
	window = Vector3(bay.get_center().x, bay.get_center().y, bay.end.z)
	window_size = Vector2(bay.size.x, bay.size.y)
	var w := float(look["wide"])
	var h := float(look["high"])
	var d := float(look["deep"])
	# The kit's own axes: plan x, plan y (= -z), height. The hall begins behind the front's skin and has the window in its middle.
	var x := window.x
	var y0 := -bay.position.z + float(look["wall"])
	var z0 := window.y - h * 0.5
	var front := [[x - w * 0.5, y0, z0], [x + w * 0.5, y0, z0], [x + w * 0.5, y0, z0 + h], [x - w * 0.5, y0, z0 + h]]
	var back := front.map(func(p: Array) -> Array: return [p[0], float(p[1]) + d, p[2]])
	_front = -y0
	_wall = Vector3(x, window.y, -(y0 + d))
	var rooms := _kit_look()
	_mat = RoomMaterial.make(kind, elite, corp_id)
	_mat.set_shader_parameter(&"window_mid", window)
	_mat.set_shader_parameter(&"window_half", window_size * 0.5)
	_mat.set_shader_parameter(&"lamp_k", 1.0)
	_mat.set_shader_parameter(&"lamp_at", _wall + Vector3(0, h * float(look["lamp_up"]), 0))
	_mat.set_shader_parameter(&"lamp_rest", float(look["lamp_rest"]))
	_mat.set_shader_parameter(&"lamp_gain", float((look["lamp_gain_of"] as Dictionary).get(kind, look["lamp_gain"])))
	_mat.set_shader_parameter(&"lamp_tint", RoomMaterial.color_of(kind, elite))
	_room = {"front": front, "back": back}
	hall = MeshInstance3D.new()
	hall.name = "Hall"
	set_bare(false)
	hall.material_override = _mat
	hall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(hall)
	var reveal := MeshInstance3D.new()
	reveal.name = "Window"
	reveal.mesh = StreetRoomKit.window_mesh(window.x, -window.z, y0, window.y - window_size.y * 0.5, window_size, float(look["frame"]), rooms)
	reveal.material_override = _mat
	reveal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(reveal)


## The hall without the things that stand in it (`bare`: the fight's lock brings its own), or with them.
func set_bare(bare: bool) -> void:
	hall.mesh = StreetRoomKit.build_mesh(_room, kind, _elite, RoomMaterial.color_of(kind, _elite), _kit_look(), bare)


func _kit_look() -> Dictionary:
	var rooms := StreetRouteConfigData.shipped().rooms.duplicate(true)
	rooms["frame_bu"] = 0.0
	rooms["prop_depth"] = float(look["props"])
	return rooms


## Asks `world` for the hole this hall stands in. `World` keeps one; the hall gives it back when it leaves.
func open_in(world: World) -> void:
	_world = world
	var box := Transform3D(Basis.IDENTITY, window)
	world.open_bay(id, (global_transform * box).affine_inverse(), Vector4(window_size.x, window_size.y, float(look["wide"]), float(look["high"])) * 0.5,
		Vector3(float(look["before"]), _front - window.z, _wall.z - window.z - float(look["store"])))


## The hall as `StreetRoomKit.frame_of` reads a room (plan x, plan y = -z, height; BU): what hangs on its walls is a child of this node.
func room() -> Dictionary:
	return _room


## The pose a fight is played from: square to the back wall, which is `ring.wall` of the picture wide, its middle at `ring.mid_y` of its height.
func ring_pose(aspect: float) -> WorldPose:
	var ring: Dictionary = StreetRouteConfigData.shipped().passages["common"]["ring"]
	var wide := float(look["wide"]) / float(ring["wall"])
	return _square(wide, (0.5 - float(ring["mid_y"])) * wide / aspect)


## The pose of every other room: square to the back wall, all of it in the picture.
func whole_pose(aspect: float) -> WorldPose:
	return _square(minf(float(look["wide"]), float(look["high"]) * aspect) * float(StreetRouteConfigData.shipped().passages["common"]["margin"]), 0.0)


## The pose before the window, on the way in and out: square to it, all of it in the picture with `air` round it. From there on the way is straight.
func window_pose(aspect: float, air: float) -> WorldPose:
	var wide := maxf(window_size.x, window_size.y * aspect) * air
	return _pose(window, wide)


## `wide` BU across at the back wall, the wall's middle `up` BU above the picture's middle.
func _square(wide: float, up: float) -> WorldPose:
	return _pose(_wall + Vector3.DOWN * up, wide)


func _pose(at: Vector3, wide: float) -> WorldPose:
	var into := (global_basis * Vector3.FORWARD).normalized()
	return WorldPose.new(global_transform * at, rad_to_deg(atan2(-into.z, into.x)), 0.0, wide * global_basis.x.length(), float(look["lens"]))


## The middle of the back wall, local.
func wall_middle() -> Vector3:
	return _wall


## Whether an elite is fought in it.
func is_elite() -> bool:
	return _elite


## The four corners of the back wall, in the world.
func wall_corners() -> PackedVector3Array:
	var h := Vector2(float(look["wide"]), float(look["high"])) * 0.5
	return global_transform * PackedVector3Array([_wall + Vector3(-h.x, -h.y, 0), _wall + Vector3(h.x, -h.y, 0), _wall + Vector3(h.x, h.y, 0), _wall + Vector3(-h.x, h.y, 0)])


## The hall's light: `level` of its own (its page dims it), `drain` of its colour out.
func set_light(level: float, drain: float) -> void:
	var shipped := StreetRouteConfigData.shipped()
	_mat.set_shader_parameter(&"energy", minf(float(shipped.rooms["energy_lit"]) * level, float(shipped.world["energy_most"])))
	_mat.set_shader_parameter(&"drain", drain)


## The dark behind a fight's ring, `k` of it.
func set_pool(k: float) -> void:
	_mat.set_shader_parameter(&"pool_k", k)


## The hall stands in the walked rooms' lime by `k`.
func set_walked(k: float) -> void:
	_mat.set_shader_parameter(&"walked_k", k)
	_mat.set_shader_parameter(&"lamp_tint", RoomMaterial.color_of(kind, _elite).lerp(RoomMaterial.rgb(StreetRouteConfigData.shipped().rooms["walked_light"]), k))


## A fight room's door stands open by `k` (0 to 1).
func set_door(k: float) -> void:
	if kind == RoomMaterial.FIGHT_KIND:
		_mat.set_shader_parameter(&"door_open", clampf(k, 0.0, 1.0) * float(StreetRouteConfigData.shipped().rooms["door_gap"]))


## Our light in the hall goes out by `share`; what glows by itself in its walls stays.
func dark(share: float) -> void:
	_mat.set_shader_parameter(&"energy", lerpf(float(StreetRouteConfigData.shipped().rooms["energy_lit"]), float(look["dark"]), share))


## From where the camera stands in `world` straight back out of the window, then to `to`.
func out_path(world: World, to: WorldPose) -> CameraPath:
	var aspect := world.size.x / maxf(1.0, world.size.y)
	return CameraPath.new(world.shown()).to(window_pose(aspect, float(look["air"])), float(look["out"])).to(to, float(look["on"]))


## The hall goes; until then it stands, whatever the camera does.
func leave() -> void:
	if is_instance_valid(_world):
		_world.open_bay("")
	queue_free()
