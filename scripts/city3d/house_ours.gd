class_name HouseOurs
extends Node3D
## What our people hang on a house they took (storyboard D4): lit rooms behind its blank street wall, a lime line along the roof
## edge, and wordless neon (an arrow at the door, a heart, a bolt) over the corporation's dead signs. Everything comes on from the
## door up, floor by floor (`set_height`). View only; chance is a hash of the place, so a house always looks the same.

## The shapes as lines in a unit square (x right, y up).
const HEART: Array[Vector2] = [Vector2(0.5, 0.05), Vector2(0.05, 0.55), Vector2(0.08, 0.82), Vector2(0.28, 0.95), Vector2(0.5, 0.74),
	Vector2(0.72, 0.95), Vector2(0.92, 0.82), Vector2(0.95, 0.55), Vector2(0.5, 0.05)]
const ARROW: Array[Vector2] = [Vector2(0.5, 1.0), Vector2(0.5, 0.05), Vector2(0.15, 0.4), Vector2(0.5, 0.05), Vector2(0.85, 0.4)]
const BOLT: Array[Vector2] = [Vector2(0.62, 1.0), Vector2(0.2, 0.45), Vector2(0.52, 0.5), Vector2(0.36, 0.0), Vector2(0.82, 0.6),
	Vector2(0.5, 0.56), Vector2(0.62, 1.0)]

var _look: RunEndLookData = null
var _house: HousePower = null
## The street wall: its left end, the way along it, out of it (plan), its length.
var _a := Vector2.ZERO
var _along := Vector2.RIGHT
var _out := Vector2.UP
var _wide := 0.0
var _from: Array[float] = []


## Dresses `house` (building `bid`) in the street of `rig`. `room` = the frame of its lowest room (`StreetRoomKit.frame_of`).
func build(rig: RouteRig, bid: String, room: Dictionary, house: HousePower, look: RunEndLookData) -> void:
	name = "OurHouse"
	_look = look
	_house = house
	_out = -(room["t"] as Vector2)
	_along = Vector2(-_out.y, _out.x)
	var push := 0.0
	var signs: Array = []
	if rig.frontage != null:
		push = rig.frontage.push_of(bid)
		for s: Dictionary in rig.frontage.plan["signs"]:
			if String(s["key"]) == bid:
				signs.append(s)
	_find_wall(rig, bid)
	if _wide <= 0.0:
		return
	var boards := _boards(signs)
	_hang_windows(push, boards, _rooms_of(rig, bid))
	_hang_roof(push)
	_hang_neon(push, boards)
	set_height(0.0)


## Lights all that hangs under the share `k` of the house's height.
func set_height(k: float) -> void:
	for i in get_child_count():
		(get_child(i) as Node3D).visible = k > 0.0 and k >= _from[i]


## The longest wall of the building's lowest block that looks out on the street.
func _find_wall(rig: RouteRig, bid: String) -> void:
	for n: int in rig.data.bid_prisms[bid]:
		var poly: PackedVector2Array = rig.view.model.prisms[n]["poly"]
		var mid := Vector2.ZERO
		for q in poly:
			mid += Vector2(q.x, -q.y) / float(poly.size())
		for i in poly.size():
			var p := Vector2(poly[i].x, -poly[i].y)
			var r := Vector2(poly[(i + 1) % poly.size()].x, -poly[(i + 1) % poly.size()].y)
			var d := (r - p).normalized()
			if absf(d.dot(_out)) > 0.3 or ((p + r) * 0.5 - mid).dot(_out) <= 0.0 or p.distance_to(r) <= _wide:
				continue
			_wide = p.distance_to(r)
			_a = p if d.dot(_along) > 0.0 else r


## The dead signs on the wall as [rect (along, height), how far out], the largest first.
func _boards(signs: Array) -> Array:
	var out: Array = []
	for s: Dictionary in signs:
		var u := 0 if int(s["axis"]) == 0 else 1
		var p := Vector2(float(s["u0"]), float(s["d"])) if u == 0 else Vector2(float(s["d"]), float(s["u0"]))
		var r := Vector2(float(s["u1"]), float(s["d"])) if u == 0 else Vector2(float(s["d"]), float(s["u1"]))
		var x0 := (p - _a).dot(_along)
		var x1 := (r - _a).dot(_along)
		out.append([Rect2(minf(x0, x1), float(s["z0"]), absf(x1 - x0), float(s["z1"]) - float(s["z0"])), (p - _a).dot(_out)])
	out.sort_custom(func(x: Array, y: Array) -> bool:
		var ax := (x[0] as Rect2).get_area()
		var ay := (y[0] as Rect2).get_area()
		return ax > ay if not is_equal_approx(ax, ay) else (x[0] as Rect2).position.y < (y[0] as Rect2).position.y)
	return out


func _rooms_of(rig: RouteRig, bid: String) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for id: String in rig.room_ids():
		var room: Dictionary = rig.data.rooms()[id]
		var fr := StreetRoomKit.frame_of(room)
		if String(room["bld"]) != bid or fr.is_empty():
			continue
		var x := ((fr["origin"] as Vector2) - _a).dot(_along)
		out.append(Rect2(x - float(fr["width"]) * 0.5, float(fr["z0"]), float(fr["width"]), float(fr["z1"]) - float(fr["z0"])))
	return out


## A lit pane in every free bay of the wall that somebody lives behind.
func _hang_windows(push: float, boards: Array, rooms: Array[Rect2]) -> void:
	var pitch := _look.pane_pitch
	var n := maxi(1, int(floor((_wide - _look.pane_edge * 2.0) / pitch.x)))
	var left := (_wide - pitch.x * float(n)) * 0.5
	var z := _house.ground + _look.pane_first
	var floor_i := 0
	while z + _look.pane_size.y < _house.roof - _look.pane_edge:
		# A floor stands where the wall is free: past a sign or an open room the rows start anew.
		var free := 0
		for i in n:
			free += 0 if _hits(Rect2(left + pitch.x * (float(i) + 0.5) - _look.pane_size.x * 0.5, z, _look.pane_size.x, _look.pane_size.y), boards, rooms) else 1
		if free == 0:
			z += _look.pane_step
			continue
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var any := false
		for i in n:
			var r := Rect2(left + pitch.x * (float(i) + 0.5) - _look.pane_size.x * 0.5, z, _look.pane_size.x, _look.pane_size.y)
			var h := _chance(i, floor_i)
			if h > _look.pane_lit or _hits(r, boards, rooms):
				continue
			any = true
			var c := _look.warm_windows[int(_chance(i + 31, floor_i) * 3.999)].srgb_to_linear()
			var g := _look.pane_gain * lerpf(0.45, 1.0, _chance(i + 77, floor_i))
			# The lamp hangs low: a pane is brighter at its foot, and one in three has a blind half down.
			var top := lerpf(r.position.y, r.end.y, 0.55 if _chance(i + 13, floor_i) < 0.33 else 1.0)
			_quad(st, r.position.x, r.end.x, r.position.y, top, Color(c.r * g, c.g * g, c.b * g), 0.55)
		if any:
			_add(st.commit(), _at(0.0, 0.0, push + _look.pane_out), z)
		z += pitch.y
		floor_i += 1


func _hits(r: Rect2, boards: Array, rooms: Array[Rect2]) -> bool:
	for b: Array in boards:
		if r.intersects((b[0] as Rect2).grow(0.15)):
			return true
	for q in rooms:
		if r.intersects(q.grow(0.2)):
			return true
	return false


func _hang_roof(push: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := Palette.CELL_ACID.srgb_to_linear() * _look.trim_gain
	_quad(st, 0.0, _wide, _house.roof - _look.neon_tube_bu, _house.roof + _look.neon_tube_bu, c, 1.0)
	_add(st.commit(), _at(0.0, 0.0, push + _look.pane_out), _house.roof)


## A shape over each of the largest dead signs; on the bare wall when the house had fewer.
func _hang_neon(push: float, boards: Array) -> void:
	var shapes := [HEART, BOLT, ARROW]
	# The lowest board hangs over the door: it gets the arrow.
	var picked := boards.slice(0, shapes.size())
	picked.sort_custom(func(x: Array, y: Array) -> bool: return (x[0] as Rect2).position.y > (y[0] as Rect2).position.y)
	for i in picked.size():
		var b: Rect2 = picked[i][0]
		var shape: Array = shapes[shapes.size() - picked.size() + i]
		var c: Color = _look.neon_colors[i % _look.neon_colors.size()].srgb_to_linear() * _look.neon_gain
		var side := clampf(minf(b.size.x, b.size.y) * 1.15, _look.neon_size_bu.x, _look.neon_size_bu.y)
		var mid := b.get_center()
		_add(_tube(shape, side, c), _at(mid.x, mid.y, float(picked[i][1]) + push + _look.pane_out), b.position.y)


func _add(mesh: ArrayMesh, at: Transform3D, z: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.transform = at
	mi.material_override = _light()
	add_child(mi)
	_from.append(clampf((z - _house.ground) / maxf(_house.roof - _house.ground, 0.01), 0.0, 1.0))


static func _light() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/city/house_ours.gdshader")
	return m


## The wall's own frame at `x` along it, `z` up, `out` in front of it.
func _at(x: float, z: float, out: float) -> Transform3D:
	var p := _a + _along * x + _out * out
	return Transform3D(Basis(Vector3(_along.x, 0.0, -_along.y), Vector3.UP, Vector3(_out.x, 0.0, -_out.y)), Vector3(p.x, z, -p.y))


static func _quad(st: SurfaceTool, x0: float, x1: float, y0: float, y1: float, c: Color, top_k: float) -> void:
	var q := [Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)]
	for j: int in [0, 1, 2, 0, 2, 3]:
		st.set_custom_format(0, SurfaceTool.CUSTOM_RGB_FLOAT)
		st.set_custom(0, c * (top_k if j >= 2 else 1.0))
		st.add_vertex(Vector3(q[j].x, q[j].y, 0.0))


func _tube(line: Array, side: float, c: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := _look.neon_tube_bu * 0.5
	for i in line.size() - 1:
		var a: Vector2 = ((line[i] as Vector2) - Vector2(0.5, 0.5)) * side
		var b: Vector2 = ((line[i + 1] as Vector2) - Vector2(0.5, 0.5)) * side
		var d := (b - a).normalized() * w
		var n := Vector2(-d.y, d.x)
		var q := [a - d + n, b + d + n, b + d - n, a - d - n]
		for j: int in [0, 1, 2, 0, 2, 3]:
			st.set_custom_format(0, SurfaceTool.CUSTOM_RGB_FLOAT)
			st.set_custom(0, c)
			st.add_vertex(Vector3(q[j].x, q[j].y, 0.0))
	return st.commit()


## 0 .. 1 from a place on the wall: the same house, the same windows.
func _chance(i: int, j: int) -> float:
	return float(absi(hash(Vector3i(i, j, roundi(_a.x * 10.0)))) % 1000) / 1000.0
