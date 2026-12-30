class_name SharedLabStage
extends CityViewStage
## Lab: the browser city that takes any `CityPose`, from the skyline to straight down. The meshes stay for the whole film, as one
## holder in the game would keep them.

const OURS: Array[int] = [1, 3, 4]
static var _kept := {}


func _meshes() -> Dictionary:
	if _kept.is_empty():
		_kept = super()
	return _kept


## Shows `pose`.
func show_pose(pose: CityPose) -> void:
	pose.put(camera)
	_eye.transform = camera.transform()
	_eye.projection = Camera3D.PROJECTION_PERSPECTIVE if pose.lens > 0.0 else Camera3D.PROJECTION_ORTHOGONAL
	if pose.lens > 0.0:
		_eye.fov = pose.lens
	else:
		_eye.size = pose.wide
	_eye.near = 1.0
	_eye.far = camera.eye_distance() * 2.0 + look.distance
	shoot()


## The lit city of the film.
func light() -> void:
	var ground := {}
	for id in range(1, sites.size() + 1):
		ground[id] = Vector4(1, 0, 0, 0) if id in OURS else Vector4(0.35, 0, 0, 0)
	set_ground(ground)
	set_spots([])


## Our HQ's block on the screen.
func home() -> Rect2:
	var side := Vector2.ONE * px(110.0)
	return Rect2(pixel(at(1)) - side * 0.5, side)
