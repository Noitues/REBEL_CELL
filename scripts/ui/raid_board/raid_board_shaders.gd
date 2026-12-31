class_name RaidBoardShaders
extends RefCounted
## The raid board's shaders and what they count with: the World needs them for the title already, the board itself (`RaidBoardStage`) only for a raid.

## As many places can make the streets round them shine.
const SPOTS := 12
const ALL := {
	"ground": preload("res://shaders/raid_board/raid_ground.gdshader"), "building": preload("res://shaders/raid_board/raid_building.gdshader"),
	"shadow": preload("res://shaders/raid_board/raid_shadow.gdshader"), "street": preload("res://shaders/raid_board/raid_street.gdshader"),
	"plan": preload("res://shaders/raid_board/raid_plan.gdshader"), "road": preload("res://shaders/raid_board/raid_road.gdshader"),
	"mirror": preload("res://shaders/raid_board/raid_mirror.gdshader"),
}
