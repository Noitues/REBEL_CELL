class_name CityRaidCity
extends CityViewStage
## Lab (group "cityraid"): the city view's stage, whose meshes come from the holder (`CityMeshes`) and stand in the raid's world (`CityRaidWorld`); it keeps
## the camera and the light of the districts.

var model: RaidBoardModel
var far: CityFar
var near: CityNear


## Borrows the city and the quarter of raid `p_model` (JSON files `city`, `id`).
func prepare(p_model: RaidBoardModel, id: String, city: String) -> void:
	model = p_model
	var holder := CityMeshes.of_session()
	holder.open(city, RaidBoardView.LOOK)
	holder.prepare_near(id, model)
	near = holder.borrow_near(id)
	far = holder.borrow_far()


func _build(_city: RaidBoardCity) -> Dictionary:
	return {"mass": far.mass, "soil": far.soil, "road": far.road}


## The camera of `cam`, as it is.
func look_with(cam: CityIsoCamera) -> void:
	camera.yaw_deg = cam.yaw_deg
	camera.pitch_deg = cam.pitch_deg
	camera.ortho = cam.ortho
	camera.target = cam.target


## The smoke turned to the camera as it stands now.
func face_smoke() -> void:
	var face := camera.transform().basis
	for i in _smoke.multimesh.instance_count:
		var was := _smoke.multimesh.get_instance_transform(i)
		_smoke.multimesh.set_instance_transform(i, Transform3D(face.scaled(Vector3.ONE * was.basis.x.length()), was.origin))
