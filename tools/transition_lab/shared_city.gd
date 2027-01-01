extends SharedLabScreen
## Lab: the city's stand-in: the slant, straight down on our block and back, and the way up to the title.


func _ready() -> void:
	photo.position = Vector2(44, 578)
	photo.rotation_degrees = -4.0
	await super()


func edge_open(id: StringName) -> void:
	super(id)
	show_pose(SLANT_IN)
	go(SLANT, Motion.seconds(&"edge_in"), &"land")


## Straight down, or back to the slant.
func dive(down: bool) -> CameraRun:
	return go(DOWN if down else SLANT, 1.1, &"answer" if down else &"travel")


## Up to the title.
func leave() -> void:
	var plan := EdgePlan.new(&"lab_up", EdgePlan.Cover.HAZE, carried())
	plan.carry[1].lands_turned(5.0)
	photo.visible = false
	mark.modulate.a = 0.0
	go(SLANT_IN, Motion.seconds(&"edge_out"), &"fall")
	RunManager.change_scene(TITLE, plan)
