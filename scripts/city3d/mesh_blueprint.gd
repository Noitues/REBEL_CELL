class_name MeshBlueprint
extends RefCounted
## One mesh surface as plain arrays (jack-in prewarm, B-083): what a worker thread builds, because a Mesh is a RenderingServer
## object and is only made on the main thread. `to_mesh` turns it into the ArrayMesh the synchronous build would have made.
## Plain data: the same inputs give the same arrays, whichever thread built them.

## The surface's arrays (Mesh.ARRAY_*), as add_surface_from_arrays takes them.
var arrays: Array = []
var primitive: int = Mesh.PRIMITIVE_TRIANGLES


## A blueprint of `p_arrays`.
static func of(p_arrays: Array, p_primitive: int = Mesh.PRIMITIVE_TRIANGLES) -> MeshBlueprint:
	var b := MeshBlueprint.new()
	b.arrays = p_arrays
	b.primitive = p_primitive
	return b


## The ArrayMesh of this blueprint (main thread). A blueprint with no vertices makes a mesh with no surface, as SurfaceTool.commit does.
func to_mesh() -> ArrayMesh:
	var m := ArrayMesh.new()
	if arrays.size() > Mesh.ARRAY_VERTEX and arrays[Mesh.ARRAY_VERTEX] != null and not (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty():
		m.add_surface_from_arrays(primitive, arrays)
	return m


## `v` with every blueprint in it made into its mesh (main thread): a blueprint itself, or a Dictionary's values (nested
## dictionaries too); anything else comes back as it is.
static func realize(v: Variant) -> Variant:
	if v is MeshBlueprint:
		return (v as MeshBlueprint).to_mesh()
	if v is Dictionary:
		var out := {}
		for k: Variant in (v as Dictionary):
			out[k] = realize((v as Dictionary)[k])
		return out
	return v
