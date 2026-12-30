class_name CityRaidCity
extends CityViewStage
## Lab (group "cityraid"): the city view's stage on the two-part city: the whole city plain (`far`), and the raid's quarter in
## detail (`patch`) in the place of the plain houses there. The same meshes go to the raid's stage, so both looks stand on the same houses.

const KEEP := "user://cityraid_%s.res"

var model: RaidBoardModel
var far: ArrayMesh  # every house but those of the quarter
var whole: ArrayMesh  # every house, for the city before the raid is known
var patch: ArrayMesh
var shades: ArrayMesh
var land: ArrayMesh
var roads: ArrayMesh
var _far_node: MeshInstance3D
var _patch_node := MeshInstance3D.new()


## The two parts for the raid `p_model`; built once, read back by the next start.
func prepare(p_model: RaidBoardModel, tag: String) -> void:
	model = p_model
	var none := {"streets": [], "targets": [], "blocks": model.data["blocks"], "box": [90000.0, 90000.0, 90001.0, 90001.0]}
	var bare := RaidBoardModel.new()
	bare.city = model.city
	bare.data = none
	var b: Array = model.data["box"]
	var detail := Rect2(b[0], b[1], b[2] - b[0], b[3] - b[1]).grow(look.detail_far)
	whole = _kept(tag + "_whole", func() -> ArrayMesh: return RaidBoardMesher.new(look).buildings(bare, ALL)[0])
	far = _kept(tag + "_far", func() -> ArrayMesh:
		var holed := RaidBoardModel.new()
		holed.city = RaidBoardCity.new()
		holed.city.blocks = model.city.blocks
		for i in model.city.footprints.size():
			if not detail.has_point(model.city.footprints[i][0]):
				holed.city.footprints.append(model.city.footprints[i])
				holed.city.heights.append(model.city.heights[i])
		holed.data = none
		return RaidBoardMesher.new(look).buildings(holed, ALL)[0])
	var made: Array[ArrayMesh] = []
	patch = _kept(tag + "_patch", func() -> ArrayMesh:
		made.assign(RaidBoardMesher.new(look).buildings(model, detail))
		return made[0])
	shades = _kept(tag + "_shades", func() -> ArrayMesh: return made[1] if not made.is_empty() else RaidBoardMesher.new(look).buildings(model, detail)[1])
	land = RaidBoardMesher.new(look).ground(model, ALL)
	roads = RaidBoardMesher.new(look).streets(model, ALL)


func _kept(tag: String, build: Callable) -> ArrayMesh:
	if ResourceLoader.exists(KEEP % tag):
		return load(KEEP % tag)
	var mesh: ArrayMesh = build.call()
	ResourceSaver.save(mesh, KEEP % tag)
	return mesh


func _meshes() -> Dictionary:
	return {"building": far, "ground": land, "street": roads}


## After `open`: the quarter gets the houses' material.
func add_patch() -> void:
	_far_node = _view.get_node("Building")
	_patch_node.mesh = patch
	_patch_node.material_override = _far_node.material_override
	_view.add_child(_patch_node)


## Whether the quarter stands there in detail, or as plain as the rest.
func set_detail(on: bool) -> void:
	_far_node.mesh = far if on else whole
	_patch_node.visible = on


## The camera of `cam`, as it is.
func look_with(cam: CityIsoCamera) -> void:
	camera.yaw_deg = cam.yaw_deg
	camera.pitch_deg = cam.pitch_deg
	camera.ortho = cam.ortho
	camera.target = cam.target
	_eye.transform = camera.transform()
	_eye.size = camera.ortho
	_eye.far = look.distance * 2.0
