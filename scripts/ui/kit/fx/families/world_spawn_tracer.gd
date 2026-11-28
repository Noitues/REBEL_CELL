class_name WorldSpawnTracer
extends RefCounted
## FX2-D family 14 (world_spawn_tracer): a threat appears in the 3D raid city: a corp unit spawns at a lane mouth, a
## sniper's tracer, the raid hit ring, a unit's status, a barricade taking damage. Beat tier, inside one raid tick.
## Options (content/config/fx/families/world_spawn_tracer.tres, `option`):
##   A drop-in: the unit's pod drops in from above and lands with a corp-colour flash and a dust ring; the snipe a hot
##     tracer after a swelling glint at the shooter.
##   B holo column: a corp-colour light column and a closing ground ring mark where it materialises (the corp's own
##     tech); the snipe a laser sight that narrows through the wind-up, then the shot.
##   C pen call-out: a short flare lit by the city and the grease-pen chevrons drawn on at the lane mouth; the snipe's
##     line is drawn on in dashed red pen through the wind-up (it reads before the hit), then a thin tracer.
## Colour: the raiding corp's (ctx.owner); the pen is the threat red.

const PATH := "res://content/config/fx/families/world_spawn_tracer.tres"
const ENEMY_SPAWN := &"enemy_spawn"
const ENEMY_SNIPE := &"enemy_snipe"
const HIT_RING := &"raid_hit_ring"
const UNIT_STATUS := &"unit_status"
const BARRICADE_DAMAGE := &"barricade_damage"
const EVENTS: Array[StringName] = [ENEMY_SPAWN, ENEMY_SNIPE, HIT_RING, UNIT_STATUS, BARRICADE_DAMAGE]
## The events whose pieces fly from ctx.from to ctx.at (the rest happen at ctx.at alone: no tracer, no sight line).
const SHOTS: Array[StringName] = [ENEMY_SNIPE]

static var _cfg: WorldFxFamilyData = null


## The family's config (loaded on first use).
static func config() -> WorldFxFamilyData:
	if _cfg == null:
		_cfg = WorldFxPlan.load_family(PATH)
	return _cfg


## Uses `cfg` instead of the file (a lab picks an option on a duplicate); null goes back to the file.
static func use_config(cfg: WorldFxFamilyData) -> void:
	_cfg = cfg


static func event_ctx(ev: StringName, ctx: Dictionary) -> Dictionary:
	var c: Dictionary = ctx.duplicate()
	if not c.has("owner"):
		c["owner"] = Palette.PENCIL_THREAT
	if not c.has("pen"):
		c["pen"] = Palette.PENCIL_THREAT
	return c


## The plan of event `ev` (EVENTS) with option `oid` (the config's when empty). A spawn has no shot: its tracer,
## sight and glint are left out; a shot has no drop-in or column: they are left out of it.
static func plan(ev: StringName, ctx: Dictionary, oid: StringName = &"") -> Dictionary:
	var fam: WorldFxFamilyData = config()
	var p: Dictionary = WorldFxPlan.build(fam, fam.option_data(oid) if fam != null else null, ev, event_ctx(ev, ctx))
	if p.is_empty():
		return p
	if ev in SHOTS:
		p.erase("drop")
		p.erase("column")
		if p.has("pen") and StringName(p["pen"]["kind"]) != &"dash_line":
			p.erase("pen")
	else:
		p.erase("tracer")
		if p.has("pen") and StringName(p["pen"]["kind"]) == &"dash_line":
			p["pen"]["kind"] = &"chevron"
			p["pen"]["strokes"] = WorldFxPlan.pen_strokes(&"chevron", int(p["seed"]))
	return p


## Plays event `ev` in the city `world` (WorldFxPlan.play); null when motion does not play.
static func play(ev: StringName, ctx: Dictionary, world: Node, camera: Camera3D, pen_host: Control,
		host_map: Callable = Callable(), bu_per_px: float = 1.0, oid: StringName = &"") -> WorldFxBurst:
	return WorldFxPlan.play(config(), plan(ev, ctx, oid), world, camera, pen_host, host_map, bu_per_px)
