class_name CityRaidCity
extends CityViewStage
## Lab (group "cityraid"): the city view's stage, whose meshes stand in the raid's world (`CityRaidWorld`); it keeps the camera and the light of the
## districts. Also the near houses of the raid's quarter.

const KEEP := "user://cityraid2_%s.res"
## Metres more than the quarter that near houses are built for, so that every block that begins inside is whole.
const MORE := 420.0

var model: RaidBoardModel
var near: ArrayMesh
var shades: ArrayMesh
var land: ArrayMesh
var roads: ArrayMesh


## The near houses for the raid `p_model`; built once, read back by the next start.
func prepare(p_model: RaidBoardModel, tag: String) -> void:
	model = p_model
	var b: Array = model.data["box"]
	var area := Rect2(b[0], b[1], b[2] - b[0], b[3] - b[1]).grow(look.detail_far + MORE)
	var made: Array[ArrayMesh] = []
	near = _kept(tag + "_near", func() -> ArrayMesh:
		made.assign(RaidBoardMesher.new(look).buildings(model, area))
		return made[0])
	shades = _kept(tag + "_shades", func() -> ArrayMesh: return made[1] if not made.is_empty() else RaidBoardMesher.new(look).buildings(model, area)[1])
	land = RaidBoardMesher.new(look).ground(model, ALL)
	roads = RaidBoardMesher.new(look).streets(model, ALL)


func _kept(tag: String, build: Callable) -> ArrayMesh:
	if ResourceLoader.exists(KEEP % tag):
		return load(KEEP % tag)
	var mesh: ArrayMesh = build.call()
	ResourceSaver.save(mesh, KEEP % tag)
	return mesh


## The camera of `cam`, as it is.
func look_with(cam: CityIsoCamera) -> void:
	camera.yaw_deg = cam.yaw_deg
	camera.pitch_deg = cam.pitch_deg
	camera.ortho = cam.ortho
	camera.target = cam.target
