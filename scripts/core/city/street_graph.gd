class_name StreetGraph
extends RefCounted
## PG3 (procgen S2, PROCGEN_REDESIGN 2.2): the street graph of a city seed. Nodes are intersections in world metres (lot
## point x `metres per cell`); edges carry the class (CityStreetsConfigData.CLASSES index), the right of way, carriage and
## sidewalk widths, median, elevated and one-way flags. Pure data: no Node, no RNG. Ids are creation order (cell row-major).

## The class index of a stair street (CityStreets.STAIR).
const STAIR_CLASS := 6

var nodes: PackedVector2Array = PackedVector2Array()
var edge_a: PackedInt32Array = PackedInt32Array()
var edge_b: PackedInt32Array = PackedInt32Array()
var edge_class: PackedByteArray = PackedByteArray()
var row_m: PackedFloat32Array = PackedFloat32Array()
var carriage_m: PackedFloat32Array = PackedFloat32Array()
var sidewalk_m: PackedFloat32Array = PackedFloat32Array()
var median: PackedByteArray = PackedByteArray()
var elevated: PackedByteArray = PackedByteArray()
var one_way: PackedByteArray = PackedByteArray()
## Per edge: the ground's rise / run along it (0 for lanes and bands inside a block).
var edge_slope: PackedFloat32Array = PackedFloat32Array()


## Adds a node at `p` (world metres); returns its id.
func add_node(p: Vector2) -> int:
	nodes.append(p)
	return nodes.size() - 1


## Adds an edge a-b of class index `cls`; returns its id.
func add_edge(a: int, b: int, cls: int, row: float, sidewalk: float, has_median: bool, is_elevated: bool, is_one_way: bool = false,
		grade: float = 0.0) -> int:
	edge_slope.append(grade)
	edge_a.append(a)
	edge_b.append(b)
	edge_class.append(cls)
	row_m.append(row)
	sidewalk_m.append(sidewalk)
	carriage_m.append(maxf(row - 2.0 * sidewalk, 0.0))
	median.append(1 if has_median else 0)
	elevated.append(1 if is_elevated else 0)
	one_way.append(1 if is_one_way else 0)
	return edge_a.size() - 1


func edge_count() -> int:
	return edge_a.size()


## The class id of edge `e`.
func class_of(e: int) -> StringName:
	return CityStreetsConfigData.CLASSES[edge_class[e]]


## The length (m) of edge `e`.
func length_of(e: int) -> float:
	return nodes[edge_a[e]].distance_to(nodes[edge_b[e]])


## The number of connected components of the edges whose class index is at most `max_class`, plus the stair streets (a local
## street the slope limit turned into stairs still carries the network); nodes without such an edge do not count: 1 = one network.
func components(max_class: int) -> int:
	var parent := PackedInt32Array()
	parent.resize(nodes.size())
	for i in nodes.size():
		parent[i] = i
	var used := PackedByteArray()
	used.resize(nodes.size())
	for e in edge_a.size():
		if edge_class[e] > max_class and edge_class[e] != STAIR_CLASS:
			continue
		var a := _find(parent, edge_a[e])
		var b := _find(parent, edge_b[e])
		used[edge_a[e]] = 1
		used[edge_b[e]] = 1
		if a != b:
			parent[maxi(a, b)] = mini(a, b)
	var roots := 0
	for i in nodes.size():
		if used[i] == 1 and _find(parent, i) == i:
			roots += 1
	return roots


## SHA-256 hex of the data (the determinism digest).
func digest() -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(nodes.to_byte_array())
	ctx.update(edge_a.to_byte_array())
	ctx.update(edge_b.to_byte_array())
	ctx.update(edge_class)
	ctx.update(row_m.to_byte_array())
	ctx.update(median)
	ctx.update(elevated)
	return ctx.finish().hex_encode()


func _find(parent: PackedInt32Array, i: int) -> int:
	var r := i
	while parent[r] != r:
		r = parent[r]
	while parent[i] != r:
		var nx := parent[i]
		parent[i] = r
		i = nx
	return r
