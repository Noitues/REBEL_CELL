class_name SharedLabScreen
extends Control
## Lab: what both screens of the film share: the city, our lit block and the photo, and how an edge lands on them.

const TITLE := "res://tools/transition_lab/shared_title.tscn"
const CITY := "res://tools/transition_lab/shared_city.tscn"
const PHOTO: Texture2D = preload("res://assets/portraits/busts_breaker.png")
## Metres to the city's units.
const M := 0.1
const HQ := Vector3(373, 0, -296) * M
## The poses of the film: stand-ins, until poses.md has the title's and the raid's.
static var SKYLINE := CityPose.new(HQ, 135, 9, 2600 * M, 50)
static var SKYLINE_LOW := CityPose.new(HQ, 135, 27, 1500 * M, 34)
static var SLANT_IN := CityPose.new(Vector3(74, 0, -900) * M, 135, 34, 11800 * M)
static var SLANT := CityPose.new(Vector3(74, 0, -900) * M, 135, 40, 8798 * M)
static var DOWN := CityPose.new(HQ, 90, 90, 2600 * M)
## The first edge's cover.
static var cover := EdgePlan.Cover.HAZE

var stage := SharedLabStage.new()
var mark := EdgeCarryView.new()
var photo := Panel.new()
var _built := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for c: Control in [stage, mark]:
		add_child(c)
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_photo()
	await get_tree().process_frame
	stage.open(size)
	stage.light()
	show_pose(rest())
	mark.carry([EdgeCarry.place(&"place", stage.home())] as Array[EdgeCarry])
	_built = true


## The pose this screen rests in.
func rest() -> CityPose:
	return SLANT


## Shows `pose`, our block with it.
func show_pose(pose: CityPose) -> void:
	stage.show_pose(pose)
	for c in mark.carries:
		c.now = stage.home()
	mark.refresh()


## Moves the city's camera from where it is.
func go(to: CityPose, seconds: float, ease: StringName) -> CameraRun:
	return CameraRun.start(self, CameraPath.new(CityPose.of(stage.camera)).to(to, seconds, ease), show_pose)


## The photo and our block, for an edge that leaves this screen.
func carried() -> Array[EdgeCarry]:
	return [EdgeCarry.place(&"place", stage.home(), stage.home), EdgeCarry.picture(&"person", photo)] as Array[EdgeCarry]


func arrival_ready() -> bool:
	return _built


func edge_landing(key: StringName) -> Rect2:
	return stage.home() if key == &"place" else Rect2(photo.position, photo.size)


func edge_open(_id: StringName) -> void:
	photo.visible = false
	mark.modulate.a = 0.0


func edge_done(_id: StringName) -> void:
	photo.visible = true
	mark.modulate.a = 1.0


func _photo() -> void:
	var paper := StyleBoxFlat.new()
	paper.bg_color = Palette.PAPER
	photo.add_theme_stylebox_override(&"panel", paper)
	photo.size = Vector2(92, 116)
	var face := TextureRect.new()
	var one := AtlasTexture.new()  # the first of the sheet's sixteen busts
	one.atlas = PHOTO
	one.region = Rect2(Vector2.ZERO, PHOTO.get_size() / 4.0)
	face.texture = one
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	face.position = Vector2(7, 7)
	face.size = Vector2(78, 84)
	photo.add_child(face)
	photo.pivot_offset = photo.size * 0.5
	add_child(photo)
