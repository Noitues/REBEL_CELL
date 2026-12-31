class_name OurHouse
extends Node3D
## Our house as a real building in the city (docs/storyboards/transitions/A6_tutorial.md): old brick, on its roof the room we live in, with one
## wide window to the camera's side. The room is there all the time; a flight goes in by that window. On its back wall hangs the ring we
## practise on, beside it a window over the city with their HQ in it. In metres, put into the city's world by `World.build_house`.

const SHADER := preload("res://shaders/city_view/our_house.gdshader")
const ROOM_SHADER := preload("res://shaders/city/route_room.gdshader")
const RING_SHADER := preload("res://shaders/city_view/practice_ring.gdshader")
## What a face is made of outside (`our_house.gdshader`).
enum Made { BRICK, FELT, METAL, LAMP }

var look: PracticeLookData
## The house's own materials that want to know the city's light.
var materials: Array[ShaderMaterial] = []

var _skin := ShaderMaterial.new()
var _room := ShaderMaterial.new()
var _ring_mat := ShaderMaterial.new()
var _face := MeshInstance3D.new()
var _sign: StandardMaterial3D
var _needles: Array[MeshInstance3D] = []
var _metre := 0.1
var _light := 0.0
var _room_k := 1.0
var _faceless := true


func _init(p_look: PracticeLookData, metre: float) -> void:
	name = "OurHouse"
	look = p_look
	_metre = metre
	rotation.y = deg_to_rad(look.faces - 90.0)
	scale = Vector3.ONE * metre
	_skin.shader = SHADER
	materials.append(_skin)
	_room.shader = ROOM_SHADER
	_ring_mat.shader = RING_SHADER
	_add("Outside", _outside(), _skin)
	_add("Room", _inside(), _room)
	_hang_ring()
	_hang_sign()
	set_light(0.0)
	set_room(1.0)
	set_ring(0.0)


## Our light: 0 out, 1 on.
func set_light(share: float) -> void:
	_skin.set_shader_parameter(&"home_k", share)
	_light = share
	set_room(_room_k)


## The lights go out for good: with no light in the street the walls are as black as those beside them. 0: they stand in the city's light, 1: in none.
func set_dark(share: float) -> void:
	_skin.set_shader_parameter(&"lights_out", share)


## How bright the room is (it falls when the ring is what counts).
func set_room(level: float) -> void:
	_room_k = level
	_room.set_shader_parameter(&"energy", maxf(level * _light, 0.02))
	_sign.albedo_color = Color.from_hsv(0, 0, clampf(level * _light * 0.75, 0.02, 1.0))


## What is drawn on the ring; null: bare metal.
func set_face(face: Texture2D) -> void:
	_faceless = face == null
	_ring_mat.set_shader_parameter(&"face", face)
	_ring_mat.set_shader_parameter(&"has_face", face != null)


## The ring hangs on its wall; not while the fight draws it before the camera.
func show_ring(on: bool) -> void:
	_face.visible = on
	for n in _needles:
		n.visible = on


## The ring folds out from its hub: 0 put away, 1 it stands, its needles in their places.
func set_ring(share: float) -> void:
	if _faceless:  # no fight has given it a face: it stays the empty ring
		share = 0.0
	_ring_mat.set_shader_parameter(&"open", share)
	for i in _needles.size():
		_needles[i].position = _ring_at() + _needle_way(i) * (look.ring_radius * 1.12 + (1.0 - CameraPath.eased(&"answer", clampf(share * 2.0 - 1.0, 0.0, 1.0))) * 0.5)


## The camera at rest before the ring, as a city pose.
func rest_pose() -> CityPose:
	var eye := Vector3(0, look.floor_at + look.eye_up, look.eye_back)
	return CityPose.new(transform * Vector3(0, eye.y, 0), look.faces, 0.0, 2.0 * eye.z * _metre * tan(deg_to_rad(look.lens) * 0.5), look.lens)


## The middle of our window (world).
func window() -> Vector3:
	return transform * Vector3(0, look.floor_at + look.high * 0.5, look.deep)


func _add(key: String, mesh: Mesh, mat: Material) -> void:
	var m := MeshInstance3D.new()
	m.name = key
	m.mesh = mesh
	m.material_override = mat
	add_child(m)


func _outside() -> ArrayMesh:
	var k := OurHouseMesher.new()
	var brick := look.brick
	var felt := look.felt
	var y := look.floor_at
	var w := look.half_wide + 0.4
	var h := look.high
	var lo := look.body_from
	var hi := look.body_to
	# the old house under us, a cornice, the shop's sign over the door
	k.box(Vector3(lo.x, 0, lo.y), Vector3(hi.x, y - 0.5, hi.y), Made.BRICK, brick)
	k.box(Vector3(lo.x - 0.5, y - 1.1, lo.y - 0.5), Vector3(hi.x + 0.5, y - 0.5, hi.y + 0.5), Made.FELT, felt)
	k.box(Vector3(lo.x + 1.0, 5.4, hi.y), Vector3(hi.x - 6.0, 7.0, hi.y + 0.4), Made.LAMP, look.sign_light)
	# a low wall round the roof, the terrace's floor lit by the window
	for e: Array in [[Vector3(lo.x, y - 0.5, hi.y - 0.3), Vector3(hi.x, y + 0.25, hi.y)], [Vector3(lo.x, y - 0.5, lo.y), Vector3(lo.x + 0.3, y + 0.5, hi.y)], [Vector3(hi.x - 0.3, y - 0.5, lo.y), Vector3(hi.x, y + 0.5, hi.y)]]:
		k.box(e[0], e[1], Made.BRICK, Color(brick, 0.5))
	k.face(Vector3(-w, y - 0.48, hi.y), Vector3(w * 2.0, 0, 0), Vector3(0, 0, look.deep - hi.y), Made.FELT, Color(felt, 1.0), 5.0)
	# the room on the roof from outside: side walls, the wall with the far window, the roof, the frame of our window
	k.box(Vector3(-w, y - 0.5, -0.4), Vector3(-w + 0.38, y + h, look.deep), Made.BRICK, brick)
	k.box(Vector3(w - 0.38, y - 0.5, -0.4), Vector3(w, y + h, look.deep), Made.BRICK, brick)
	k.face_with_hole(Vector3(-w, y - 0.5, -0.4), Vector3(w * 2.0, 0, 0), Vector3(0, h + 0.5, 0), Made.BRICK, brick,
		Rect2((look.far_window.position.x + w) / (w * 2.0), (look.far_window.position.y + 0.5) / (h + 0.5), look.far_window.size.x / (w * 2.0), look.far_window.size.y / (h + 0.5)))
	k.box(Vector3(-w - 0.5, y + h, -0.9), Vector3(w + 0.5, y + h + 0.55, look.deep + 0.7), Made.FELT, felt)
	for x: float in [-w, w - 0.45]:
		k.box(Vector3(x, y - 0.5, look.deep), Vector3(x + 0.45, y + h, look.deep + 0.18), Made.METAL, Color(look.metal, 0.7))
	k.box(Vector3(-w, y - 0.5, look.deep), Vector3(w, y + 0.45, look.deep + 0.18), Made.METAL, Color(look.metal, 0.7))
	k.box(Vector3(-w, y + h - 0.35, look.deep), Vector3(w, y + h, look.deep + 0.18), Made.METAL, Color(look.metal, 0.7))
	# on the roof: a tank on legs, a mast with a lamp, the pink tube along its edge
	var t := Vector3(hi.x - 3.4, y, 1.5)
	for x: float in [-1.4, 1.2]:
		for z: float in [-1.4, 1.2]:
			k.box(t + Vector3(x, -0.5, z), t + Vector3(x + 0.2, 3.4, z + 0.2), Made.METAL, look.metal)
	k.box(t + Vector3(-1.7, 3.4, -1.7), t + Vector3(1.7, 7.4, 1.7), Made.METAL, look.metal * 1.5)
	k.box(t + Vector3(-1.1, 7.4, -1.1), t + Vector3(1.1, 8.0, 1.1), Made.FELT, felt)
	k.box(Vector3(-w + 1.0, y + h + 0.5, 1.0), Vector3(-w + 1.2, y + h + 8.0, 1.2), Made.METAL, look.metal)
	k.box(Vector3(-w + 0.8, y + h + 8.0, 0.8), Vector3(-w + 1.4, y + h + 8.6, 1.4), Made.LAMP, look.sign_light)
	k.box(Vector3(-w - 0.5, y + h + 0.2, look.deep + 0.7), Vector3(w + 0.5, y + h + 0.42, look.deep + 0.86), Made.LAMP, look.sign_light)
	return k.commit()


func _inside() -> ArrayMesh:
	var k := OurHouseMesher.new(look.plate_unit)
	var w := look.half_wide
	var h := look.high
	var d := look.deep
	var o := Vector3(-w, look.floor_at, 0)
	var wall := look.wall
	var s := StreetRoomKit.Surface
	k.face(o + Vector3(0, 0, d), Vector3(w * 2.0, 0, 0), Vector3(0, 0, -d), s.FLOOR, wall * 0.62)
	k.face(o + Vector3(0, h, d), Vector3(w * 2.0, 0, 0), Vector3(0, 0, -d), s.CEILING, wall * 0.3)
	k.face(o + Vector3(0, 0, d), Vector3(0, 0, -d), Vector3(0, h, 0), s.SIDE, wall * 0.7)
	k.face(o + Vector3(w * 2.0, 0, 0), Vector3(0, 0, d), Vector3(0, h, 0), s.SIDE, wall * 0.7)
	var hole := look.far_window
	k.face_with_hole(o, Vector3(w * 2.0, 0, 0), Vector3(0, h, 0), s.SIDE, wall, Rect2((hole.position.x + w) / (w * 2.0), hole.position.y / h, hole.size.x / (w * 2.0), hole.size.y / h))
	var at := func(x: float, y: float, z: float) -> Vector3: return Vector3(x, look.floor_at + y, z)
	# the far window's frame and its bar
	var a := hole.position
	var b := hole.end
	for r: Array in [[a.x - 0.12, a.y - 0.12, b.x + 0.12, a.y], [a.x - 0.12, b.y, b.x + 0.12, b.y + 0.12], [a.x - 0.12, a.y, a.x, b.y], [b.x, a.y, b.x + 0.12, b.y], [a.x, (a.y + b.y) * 0.62, b.x, (a.y + b.y) * 0.62 + 0.06]]:
		k.box(at.call(r[0], r[1], -0.3), at.call(r[2], r[3], 0.08), s.PROP, look.dark)
	# what the ring hangs on: a collar with bolts, two rails to the floor, its cables
	var mid := _ring_at()
	k.ring(mid, look.ring_radius * 0.98, look.ring_radius * 1.13, 0.2, s.PROP, look.dark * 2.0)
	k.ring(mid, 0.0, look.ring_radius * 0.99, 0.06, s.PROP, look.dark)
	for i in 8:
		var p := mid + Vector3(cos(TAU * (i + 0.5) / 8.0), sin(TAU * (i + 0.5) / 8.0), 0) * look.ring_radius * 1.055
		k.box(p + Vector3(-0.05, -0.05, 0.2), p + Vector3(0.05, 0.05, 0.27), s.PROP, look.dark * 3.0)
	for x: float in [-1.25, 1.1]:
		k.box(at.call(x, 0.0, 0.0), at.call(x + 0.15, mid.y - look.floor_at - look.ring_radius * 0.7, 0.18), s.PROP, look.dark)
	for i in 4:
		var x := -0.75 + 0.5 * i
		k.bar(PackedVector3Array([at.call(x, mid.y - look.floor_at - look.ring_radius * 1.02, 0.12), at.call(x * 1.1, 0.12, 0.3), at.call(x * 1.5, 0.05, 1.0 + 0.3 * i), at.call(2.6, 0.05, 1.6 + 0.25 * i)]), 0.06, s.PROP, look.dark)
	# where we live: a couch, a shelf with what we own, a bench with a screen, a rug, a string of lamps
	k.box(at.call(-w, 0.0, 2.6), at.call(-w + 1.1, 0.5, 5.6), s.PROP, look.cloth)
	k.box(at.call(-w, 0.5, 2.6), at.call(-w + 0.35, 1.15, 5.6), s.PROP, look.cloth)
	k.box(at.call(-w + 0.25, 0.5, 2.8), at.call(-w + 1.0, 0.7, 4.0), s.PROP, look.cloth * 1.5)
	for y: float in [0.5, 1.3, 2.1, 2.9]:
		k.box(at.call(w - 0.6, y, 0.3), at.call(w, y + 0.07, 3.4), s.PROP, look.dark * 1.6)
		for i in 5:
			var z := 0.45 + 0.58 * i
			var tall := 0.22 + 0.34 * RaidBoardEffects.luck(roundi(y * 10.0) + i)
			if RaidBoardEffects.luck(roundi(y * 7.0) + i * 3 + 1) > 0.25:
				k.box(at.call(w - 0.5, y + 0.07, z), at.call(w - 0.1, y + 0.07 + tall, z + 0.42), s.PROP, (look.cloth if i % 2 == 0 else look.crate) * (0.8 + 0.7 * RaidBoardEffects.luck(i + 40)))
	k.box(at.call(w - 1.2, 0.95, 4.4), at.call(w, 1.03, 6.8), s.PROP, look.crate)
	for z: float in [4.5, 6.6]:
		k.box(at.call(w - 1.1, 0.0, z), at.call(w - 1.0, 0.95, z + 0.1), s.PROP, look.dark)
	k.box(at.call(w - 0.45, 1.1, 4.9), at.call(w - 0.35, 1.85, 6.1), s.LIT, look.screen)
	k.box(at.call(-2.2, 0.0, 2.2), at.call(2.2, 0.015, 5.4), s.PROP, look.cloth * 0.8)
	for i in 9:
		var x := lerpf(-w + 0.3, w - 0.3, i / 8.0)
		var sag := h - 0.28 - 0.3 * (1.0 - absf(fposmod(i / 4.0, 1.0) - 0.5) * 2.0)
		k.box(at.call(x - 0.05, sag - 0.12, 0.35), at.call(x + 0.05, sag, 0.45), s.LIT, look.bulb)
		if i > 0:
			var x0 := lerpf(-w + 0.3, w - 0.3, (i - 1) / 8.0)
			var sag0 := h - 0.28 - 0.3 * (1.0 - absf(fposmod((i - 1) / 4.0, 1.0) - 0.5) * 2.0)
			k.bar(PackedVector3Array([at.call(x0, sag0, 0.4), at.call(x, sag, 0.4)]), 0.025, s.PROP, look.dark)
	return k.commit()


func _ring_at() -> Vector3:
	return Vector3(0, look.floor_at + look.ring_up, 0)


func _needle_way(i: int) -> Vector3:
	var turn := deg_to_rad(90.0 - 120.0 * i)
	return Vector3(cos(turn), sin(turn), 0)


## Our own sticker, big, on the wall over the couch.
func _hang_sign() -> void:
	var tex: Texture2D = load(StreetRouteConfigData.shipped().rooms["cell_sticker"])
	var q := QuadMesh.new()
	q.size = Vector2(look.sign_wide, look.sign_wide * tex.get_height() / tex.get_width())
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.albedo_texture = tex
	_sign = m
	var node := MeshInstance3D.new()
	node.name = "Sign"
	node.mesh = q
	node.material_override = m
	node.position = Vector3(-look.half_wide + 0.03, look.floor_at + look.sign_at.y, look.sign_at.x)
	node.rotation = Vector3(0, PI / 2.0, deg_to_rad(6.0))
	add_child(node)


func _hang_ring() -> void:
	var disc := QuadMesh.new()
	disc.size = Vector2.ONE * look.ring_radius * 1.96
	_face.name = "Ring"
	_face.mesh = disc
	_face.material_override = _ring_mat
	_face.position = _ring_at() + Vector3(0, 0, 0.12)
	add_child(_face)
	for i in 3:
		var k := OurHouseMesher.new()
		k.box(Vector3(-0.13, -0.24, 0.16), Vector3(0.13, 0.24, 0.32), Made.LAMP, look.needle)
		var m := MeshInstance3D.new()
		m.mesh = k.commit()
		m.material_override = _ring_mat
		m.rotation.z = deg_to_rad(-120.0 * i)
		_needles.append(m)
		add_child(m)
