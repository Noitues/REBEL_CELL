class_name RaidBoardFoamShape
extends RefCounted
## What riot foam over some streets looks like in numbers (RaidBoardFoam): the knots of its net, and its bubbles and drops. It takes tens of milliseconds
## to work out and touches nothing of the scene, so `RaidBoardEffects` has it done beside the picture while the camera is still on its way to the trap.

## Where it burst, over which points (city metres), and what tells the seconds until it is so many metres out.
var from := Vector2.ZERO
var road := PackedVector2Array()
var takes: Callable
## The net: city metres x, y and how far each knot is from the middle of its street, and the corners of its triangles.
var knots := PackedVector3Array()
var faces := PackedInt32Array()
## The drops: where (city metres), how they lie, and what their shader is told of each.
var spots := PackedVector2Array()
var places: Array[Transform3D] = []
var told := PackedColorArray()
var _look: RaidBoardLookData
var _arrays: Array = []


## Of foam that burst at `p_from` over `p_road`; `make` works it out.
func _init(look: RaidBoardLookData, p_from: Vector2, p_road: PackedVector2Array, p_takes: Callable) -> void:
	_look = look
	from = p_from
	road = p_road
	takes = p_takes


## Works everything out; may run in another thread.
func make() -> void:
	_net()
	_sprinkle()
	_arrays = laid(Callable())


## The net's arrays before any fire.
func arrays() -> Array:
	return _arrays


## The net: knots so near to the street that foam can lie on them, and how far each is from its middle.
func _net() -> void:
	var reach := _look.foam_wide * RaidBoardFoam.REACH
	var box := Rect2(road[0], Vector2.ZERO)
	for p in road:
		box = box.expand(p)
	box = box.grow(reach)
	var size := Vector2i((box.size / RaidBoardFoam.KNOT).ceil()) + Vector2i.ONE
	var far := PackedFloat32Array()
	far.resize(size.x * size.y)
	far.fill(INF)
	for i in road.size():
		var a := road[i]
		var b := road[i + 1] if i + 1 < road.size() and road[i + 1].distance_to(a) < _look.foam_step * 1.6 else a
		var near := Rect2(a, Vector2.ZERO).expand(b).grow(reach)
		var low := Vector2i(((near.position - box.position) / RaidBoardFoam.KNOT).floor()).max(Vector2i.ZERO)
		var high := Vector2i(((near.end - box.position) / RaidBoardFoam.KNOT).ceil()).min(size - Vector2i.ONE)
		for y in range(low.y, high.y + 1):
			for x in range(low.x, high.x + 1):
				var p := box.position + Vector2(x, y) * RaidBoardFoam.KNOT
				var n := y * size.x + x
				far[n] = minf(far[n], p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)))
	var index := PackedInt32Array()
	index.resize(far.size())
	for n in far.size():
		index[n] = knots.size() if far[n] <= reach else -1
		if far[n] <= reach:
			var p := box.position + Vector2(n % size.x, n / size.x) * RaidBoardFoam.KNOT
			knots.append(Vector3(p.x, p.y, far[n]))
	for y in size.y - 1:
		for x in size.x - 1:
			var n := y * size.x + x
			var four := [index[n], index[n + 1], index[n + size.x], index[n + size.x + 1]]
			if not four.has(-1):
				faces.append_array([four[0], four[1], four[2], four[1], four[3], four[2]])


## The net as mesh arrays, with when foam comes to each knot and, once it burns, when `fire` does.
func laid(fire: Callable) -> Array:
	var at := PackedVector3Array()
	var uv := PackedVector2Array()
	var when := PackedVector2Array()
	for k in knots:
		var p := Vector2(k.x, k.y)
		var out := p.distance_to(from)
		at.append(Vector3(p.x, 0.0, p.y) * _look.metre)
		uv.append(Vector2(k.z, out))
		when.append(Vector2(takes.call(out), fire.call(p) if fire.is_valid() else 0.0))
	var arrays_ := []
	arrays_.resize(Mesh.ARRAY_MAX)
	arrays_[Mesh.ARRAY_VERTEX] = at
	arrays_[Mesh.ARRAY_TEX_UV] = uv
	arrays_[Mesh.ARRAY_TEX_UV2] = when
	arrays_[Mesh.ARRAY_INDEX] = faces
	return arrays_


## Single bubbles beyond its edge, and the drops that fly before its front.
func _sprinkle() -> void:
	var each := RaidBoardFoam.AT_EDGE + RaidBoardFoam.SPRAY
	for i in road.size() * each:
		var on := road[i / each]
		var spray := i % each >= RaidBoardFoam.AT_EDGE
		var next := road[mini(i / each + 1, road.size() - 1)] - road[maxi(i / each - 1, 0)]
		var out := next.normalized().orthogonal() * (1.0 if RaidBoardEffects.luck(i + 83) < 0.5 else -1.0)
		var p := on + out * _look.foam_wide * (RaidBoardEffects.luck(i + 53) * 1.1 if spray else lerpf(RaidBoardFoam.EDGE.x, RaidBoardFoam.EDGE.y, RaidBoardEffects.luck(i + 53))) + next.normalized() * (RaidBoardEffects.luck(i + 11) - 0.5) * _look.foam_step
		var big := lerpf(RaidBoardFoam.SPRAY_BIG.x, RaidBoardFoam.SPRAY_BIG.y, RaidBoardEffects.luck(i + 37)) if spray else lerpf(RaidBoardFoam.BUBBLE.x, RaidBoardFoam.BUBBLE.y, pow(RaidBoardEffects.luck(i + 37), 2.0))
		spots.append(p)
		places.append(Transform3D(Basis.from_scale(Vector3.ONE * big * 2.0 * _look.metre), Vector3(p.x, _look.foam_wide * 0.4 if spray else big * 0.6, p.y) * _look.metre))
		told.append(Color(takes.call(p.distance_to(from)), RaidBoardEffects.luck(i + 5), 0.0, 2.0 if spray else 1.0))
