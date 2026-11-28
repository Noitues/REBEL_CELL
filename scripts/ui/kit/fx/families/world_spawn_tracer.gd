class_name WorldSpawnTracer
extends RefCounted
## FX3-D family 14 (world_spawn_tracer): a threat appears in the 3D raid city: a corp unit spawns at a lane mouth, a
## sniper's tracer, the raid hit ring, a unit's status, a barricade taking damage. Beat tier, inside one raid tick.
## Final (content/config/fx/families/world_spawn_tracer.tres; critic FX3 "Batch D", orchestrator's blend): A's lit pod
## drop with a corp-colour OmniLight pulse on the roofs at the spawn; the snipe keeps C's telegraph, but as a
## corp-colour light sight that draws on from the shooter through the wind-up (never red pen: no new red, and the pen
## is the player's own mark), then a wider tracer whose hit flash lights the target. The event rows leave out what an
## event does not have (a spawn fires no tracer; a shot has no pod). History: FX2-D options B holo column, C pen
## call-out.

const PATH := "res://content/config/fx/families/world_spawn_tracer.tres"
const ENEMY_SPAWN := &"enemy_spawn"
const ENEMY_SNIPE := &"enemy_snipe"
const HIT_RING := &"raid_hit_ring"
const UNIT_STATUS := &"unit_status"
const BARRICADE_DAMAGE := &"barricade_damage"
const EVENTS: Array[StringName] = [ENEMY_SPAWN, ENEMY_SNIPE, HIT_RING, UNIT_STATUS, BARRICADE_DAMAGE]

static var _cfg: WorldFxFamilyData = null


## The family's config (loaded on first use).
static func config() -> WorldFxFamilyData:
	if _cfg == null:
		_cfg = WorldFxPlan.load_family(PATH)
	return _cfg


## Uses `cfg` instead of the file (a lab tunes a duplicate); null goes back to the file.
static func use_config(cfg: WorldFxFamilyData) -> void:
	_cfg = cfg


## The plan of event `ev` (EVENTS) with option `oid` (the config's when empty); a shot flies from ctx.from to ctx.at.
static func plan(ev: StringName, ctx: Dictionary, oid: StringName = &"") -> Dictionary:
	var fam: WorldFxFamilyData = config()
	return WorldFxPlan.build(fam, fam.option_data(oid) if fam != null else null, ev, ctx)


## Plays event `ev` in the city `world` (WorldFxPlan.play); null when motion does not play.
static func play(ev: StringName, ctx: Dictionary, world: Node, camera: Camera3D, pen_host: Control,
		host_map: Callable = Callable(), bu_per_px: float = 1.0, oid: StringName = &"") -> WorldFxBurst:
	return WorldFxPlan.play(config(), plan(ev, ctx, oid), world, camera, pen_host, host_map, bu_per_px)
