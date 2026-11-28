class_name WorldKillBurst
extends RefCounted
## FX2-D family 13 (world_kill_burst): something dies or breaks in the 3D raid city: a corp unit killed, one of our
## crew down (bigger), a barricade broken, a breach at the core. Punch tier, inside one raid tick (0.5 s / speed).
## Options (content/config/fx/families/world_kill_burst.tres, `option`):
##   A spark pop: a hot flash light and a fan of streaking sparks, a scorch decal, the grease-pen X drawn on over it.
##   B smoke and debris: a low flash, lit chunks in the owner's ink tumble out and bounce, dark smoke rolls up; pen
##     strike ring.
##   C shockwave: a ground ring of light opens, a short light column, a few sparks; pen cross.
## Colour by owner: a corp unit's burst is the raiding corp's colour and our pen marks it (yellow: our win); our crew's
## death and a breach are damage pink with a red threat pen.

const PATH := "res://content/config/fx/families/world_kill_burst.tres"
const UNIT_KILL := &"unit_kill"
const CREW_DEATH := &"crew_death"
const BARRICADE_BROKEN := &"barricade_broken"
const BREACH := &"breach_core"
const EVENTS: Array[StringName] = [UNIT_KILL, CREW_DEATH, BARRICADE_BROKEN, BREACH]

static var _cfg: WorldFxFamilyData = null


## The family's config (loaded on first use).
static func config() -> WorldFxFamilyData:
	if _cfg == null:
		_cfg = WorldFxPlan.load_family(PATH)
	return _cfg


## Uses `cfg` instead of the file (a lab picks an option on a duplicate); null goes back to the file.
static func use_config(cfg: WorldFxFamilyData) -> void:
	_cfg = cfg


## `ctx` with the event's owner and pen ink filled where the caller gave none.
static func event_ctx(ev: StringName, ctx: Dictionary) -> Dictionary:
	var c: Dictionary = ctx.duplicate()
	var ours_lost: bool = ev == CREW_DEATH or ev == BREACH
	if not c.has("owner"):
		c["owner"] = Palette.CELL_PINK if ours_lost else Palette.PENCIL_THREAT
	if not c.has("pen"):
		c["pen"] = Palette.PENCIL_THREAT if ours_lost else Palette.PENCIL_PLAN
	return c


## The plan of event `ev` (EVENTS) with option `oid` (the config's when empty).
static func plan(ev: StringName, ctx: Dictionary, oid: StringName = &"") -> Dictionary:
	var fam: WorldFxFamilyData = config()
	return WorldFxPlan.build(fam, fam.option_data(oid) if fam != null else null, ev, event_ctx(ev, ctx))


## Plays event `ev` in the city `world` (WorldFxPlan.play); null when motion does not play.
static func play(ev: StringName, ctx: Dictionary, world: Node, camera: Camera3D, pen_host: Control,
		host_map: Callable = Callable(), bu_per_px: float = 1.0, oid: StringName = &"") -> WorldFxBurst:
	return WorldFxPlan.play(config(), plan(ev, ctx, oid), world, camera, pen_host, host_map, bu_per_px)
