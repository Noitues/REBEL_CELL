class_name PlaceSnap
extends RefCounted
## FX3-D family 15 (place_snap): a piece is set down in the 3D raid city during planning: a weapon docked, a device
## bot deployed, an operative posted, a support replaced; a lift (pick up, drop held, undo) is the same snap played
## light. Beat tier (a lift whisper), inside raid_dock_circle (the dock's own motion entry).
## Final (content/config/fx/families/place_snap.tres; critic FX3 "Batch D", orchestrator's blend): A's puck drop and
## squash with half again as much dust; the yellow tick is replaced by C's hand-drawn ring in our acid (placement is
## the player's own act, so a pen mark is right; not the planning yellow), closing on the landing with B's acid
## down-light pulse; no long wind-up (the ring draws in the drop's 110 ms). History: FX2-D options B clamp light,
## C pen ring.

const PATH := "res://content/config/fx/families/place_snap.tres"
const DOCK_WEAPON := &"dock_weapon"
const DEPLOY_BOT := &"deploy_device_bot"
const PLACE_OPERATIVE := &"place_operative"
const REPLACE_SUPPORT := &"replace_support"
const LIFT := &"lift_piece"
const EVENTS: Array[StringName] = [DOCK_WEAPON, DEPLOY_BOT, PLACE_OPERATIVE, REPLACE_SUPPORT, LIFT]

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
