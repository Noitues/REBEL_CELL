class_name CityZoomInfill
extends Node3D
## B-103 staged run (CityZoomRun): the view-only infill buildings that close the frontage row's gaps (cross streets, empty lots), drawn as the city's own buildings: the plain family meshes
## (CityMeshKit.family_mesh, flat roofs), the CityMeshKit instance buffer and the view's building material, so the facade grammar, the zoom rules' facade uniforms and the melt read the same.
## Built once per run (`set_run`); shown only while the street camera stands on the run (CityZoomStreet.run_for). View only: nothing reaches the model.

var _view: CityView3D = null
var _cfg: CityConfig = null
var _street: CityZoomStreet = null
var _nodes: Array[MultiMeshInstance3D] = []
## Infill buildings drawn (tests, notes) and the number of builds.
var count: int = 0
var builds: int = 0


## Binds the view and the zoom node that owns the run.
func setup(view: CityView3D, street: CityZoomStreet) -> void:
	_view = view
	_cfg = view.cfg
	_street = street
	name = "ZoomInfill"
	visible = false


## Builds the infill of `run` (null clears it): one MultiMesh per plain building family, ordered by family key.
func set_run(run: CityZoomRun) -> void:
	for n: MultiMeshInstance3D in _nodes:
		n.queue_free()
	_nodes.clear()
	count = 0
	if run == null or run.infill.is_empty():
		return
	builds += 1
	var fams := families(_cfg, run.infill)
	var keys: Array = fams.keys()
	keys.sort()
	var inks := CityMeshKit.ink_palette(_view.model.prisms)
	var lo := Vector3(INF, INF, INF)
	var hi := Vector3(-INF, -INF, -INF)
	for pr: Dictionary in run.infill:
		for p: Vector2 in pr["poly"]:
			lo = lo.min(Vector3(p.x, float(pr["y0"]), p.y))
			hi = hi.max(Vector3(p.x, float(pr["y0"]) + float(pr["h"]), p.y))
	for fk: int in keys:
		var ids: PackedInt32Array = fams[fk]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = CityMeshKit.family_mesh(_cfg, fk, maxi(0, _view.building_lod))
		mm.instance_count = ids.size()
		mm.buffer = CityMeshKit.instance_buffer(_cfg, run.infill, ids, inks, _view.model.city_seed, _view.art_look)
		mm.custom_aabb = AABB(lo, hi - lo)
		var mi := MultiMeshInstance3D.new()
		mi.name = "Infill_%d" % fk
		mi.multimesh = mm
		mi.material_override = _view.building_material()
		mi.layers = 1 << (CityZoomLayers.WORLD_LAYER - 1)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_nodes.append(mi)
		count += ids.size()


## The plain building families of `prisms` (CityMeshKit.family_of: sides x 16 + height class; no shape kit, so the infill is a flat-roofed street wall): key -> indices in order.
static func families(cfg: CityConfig, prisms: Array[Dictionary]) -> Dictionary:
	var out := {}
	for n in prisms.size():
		var key := CityMeshKit.family_of(cfg, prisms[n])
		if not out.has(key):
			out[key] = PackedInt32Array()
		out[key].append(n)
	return out


func sync(cam: CityIsoCamera, _ppb: float) -> void:
	var on := _street != null and _street.run_for(cam) != null and count > 0
	if visible != on:
		visible = on
