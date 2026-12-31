class_name WorldRaid
extends Node3D
## A raid in the World (`World.open_raid`): what the raid board's stage has built stands in the one city, behind a light front that runs out from the raided
## site and back. Before it the city view's masses and streets, behind it the raid's houses, plan and roads, block by block; masses outside its quarter stay
## and go down to a third. The board keeps its stage, its marks and its rules: only its picture is drawn here, by the World's camera, which stands where the
## stage's does. It changes no state.

## Metres of the front in which a block changes.
const TURN := 800.0
## So far (metres) the front runs until the last block of the city is the raid's.
const FULL := 9000.0
## The city round a raid has so much of its light when one is down in the street; on the map it is `map_round` of the look.
const ROUND := 0.85
## So much of `map_round` stays: our own quarters are the brightest of the city, and on the map nothing beside the raid may be brighter than it.
const MAP_LEFT := 0.4

var stage: RaidBoardStage
var _world: World
var _were: Dictionary[ShaderMaterial, Shader] = {}


func _init(world: World, p_stage: RaidBoardStage, near: CityNear) -> void:
	name = "Raid"
	stage = p_stage
	_world = world
	world.add_place(self)
	stage.hang_in(self)
	for key: String in RaidBoardStage.SHADERS:
		var m: ShaderMaterial = stage._mats[key]
		_were[m] = m.shader
		m.shader = WorldShaders.of("raid_" + key)
	_give(&"raid_quarter", near.texture())
	World._give(_mats(), &"block_map", world._far.blocks.texture())
	World._give(_mats(), &"hand_map", world._hand_map())
	front(Vector2.ZERO, 0.0)
	plan(1.0)
	stage.aimed.connect(_follow)
	stage.frozen.connect(world.freeze)
	stage.tree_exiting.connect(_drop)


## The front is `metres` from `site` (metres). The raid's bloom comes with it.
func front(site: Vector2, metres: float) -> void:
	_give(&"raid_site", Vector4(site.x * _world.look.metre, site.y * _world.look.metre, metres, TURN))
	_world.set_glow(clampf(metres / FULL, 0.0, 1.0), stage.look.bloom, 1.0)
	visible = metres > 0.0
	if _world.our_house != null:  # the raid's city has a house of ours of its own: there is only one
		_world.our_house.visible = metres <= 0.0 or metres < site.distance_to(_world.at(CityViewModel.HOME) + _world.our_house.look.stands)


## How much of the raid's blueprint is left (1 to 0). With less than all of it the raid's roads, black from high up, are left out: what is left are streets
## like all others.
func plan(left: float) -> void:
	_give(&"raid_plan", left)
	(stage._meshes["plan"] as MeshInstance3D).visible = left > 0.0
	(stage._meshes["road"] as MeshInstance3D).visible = left >= 1.0


## How far what the raid has put on the streets stands (1) or is sunk into them (0).
func things(share: float) -> void:
	for c: Node3D in [stage.props, stage.works, stage.effects, stage.figures]:
		c.visible = share > 0.0
		c.scale.y = maxf(share, 0.01)


## The city is the city view's again; the stage has its things back.
func leave() -> void:
	if _world.raid != self:
		return
	things(1.0)
	plan(1.0)
	for m in _were:
		m.shader = _were[m]
	stage.hang_in(null)
	_drop()


## The board goes, and all that is its with it.
func _drop() -> void:
	front(Vector2.ZERO, 0.0)
	_world.raid = null
	stage.aimed.disconnect(_follow)
	stage.frozen.disconnect(_world.freeze)
	stage.tree_exiting.disconnect(_drop)
	_world.freeze(false)
	queue_free()


func _follow() -> void:
	_world.show_from(CityPose.of(stage.camera))
	_give(&"raid_round", lerpf(stage.look.map_round * MAP_LEFT, ROUND, stage.near()))


func _mats() -> Array[ShaderMaterial]:
	return _were.keys()


func _give(key: StringName, value: Variant) -> void:
	World._give(_mats(), key, value)
	World._give(_world._shared, key, value)
