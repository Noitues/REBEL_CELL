class_name WorldKillBurst
extends RefCounted
## FX3-D family 13 (world_kill_burst): something dies or breaks in the 3D raid city: a corp unit killed, one of our
## crew down (bigger), a barricade broken, a breach at the core. Punch tier, inside one raid tick plus its hit-stop.
## Final (content/config/fx/families/world_kill_burst.tres; critic FX3 "Batch D"): A spark pop, made bigger and
## brighter, with a warm roof light that kicks across the nearby roofs for two frames, a larger scorch, the pen X
## drawn early so it holds about 150 ms longer, and option C's ground ring laid faint under the sparks. The event rows
## set the rest: a corp kill wears the corp's colour and our yellow X; our crew down and a breach are damage pink; a
## broken barricade adds lit debris and dust; a breach is a full pink ring with a 4 px shake. Kills and breaks ask the
## raid playback for a hit-stop (WorldFxPlan.hitstop_of). History: FX2-D options B smoke and debris, C shockwave.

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


## Uses `cfg` instead of the file (a lab tunes a duplicate); null goes back to the file.
static func use_config(cfg: WorldFxFamilyData) -> void:
	_cfg = cfg


## The plan of event `ev` (EVENTS) with option `oid` (the config's when empty).
static func plan(ev: StringName, ctx: Dictionary, oid: StringName = &"") -> Dictionary:
	var fam: WorldFxFamilyData = config()
	return WorldFxPlan.build(fam, fam.option_data(oid) if fam != null else null, ev, ctx)


## Plays event `ev` in the city `world` (WorldFxPlan.play); null when motion does not play.
static func play(ev: StringName, ctx: Dictionary, world: Node, camera: Camera3D, pen_host: Control,
		host_map: Callable = Callable(), bu_per_px: float = 1.0, oid: StringName = &"") -> WorldFxBurst:
	return WorldFxPlan.play(config(), plan(ev, ctx, oid), world, camera, pen_host, host_map, bu_per_px)
