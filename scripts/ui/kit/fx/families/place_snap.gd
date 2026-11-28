class_name PlaceSnap
extends RefCounted
## FX2-D family 15 (place_snap): a piece is set down in the 3D raid city during planning: a weapon docked, a device
## bot deployed, an operative posted, a support replaced; a lift is the same snap played light (no debris, no pen).
## Beat tier, inside raid_dock_circle (the dock's own motion entry).
## Options (content/config/fx/families/place_snap.tres, `option`):
##   A drop and dust: a puck in our acid drops onto the cell and squashes, a lit dust ring kicks out, the pen ticks it.
##   B clamp light: a short acid flash light from above and a ground ring that closes in on the cell and locks;
##     no debris, no pen (the cleanest).
##   C pen ring: the grease-pen ring is drawn round the cell on twos and a small crackle of sparks snaps as it locks
##     (the tape-snap), with a low acid light.
## Colour: ours (acid), the pen our plan yellow.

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


## Uses `cfg` instead of the file (a lab picks an option on a duplicate); null goes back to the file.
static func use_config(cfg: WorldFxFamilyData) -> void:
	_cfg = cfg


static func event_ctx(_ev: StringName, ctx: Dictionary) -> Dictionary:
	var c: Dictionary = ctx.duplicate()
	if not c.has("owner"):
		c["owner"] = Palette.CELL_ACID
	if not c.has("pen"):
		c["pen"] = Palette.PENCIL_PLAN
	return c


## The plan of event `ev` (EVENTS) with option `oid` (the config's when empty). A lift drops the debris, the dust,
## the drop and the pen (the piece only leaves).
static func plan(ev: StringName, ctx: Dictionary, oid: StringName = &"") -> Dictionary:
	var fam: WorldFxFamilyData = config()
	var p: Dictionary = WorldFxPlan.build(fam, fam.option_data(oid) if fam != null else null, ev, event_ctx(ev, ctx))
	if ev == LIFT and not p.is_empty():
		for key in ["drop", "pen", "decal"]:
			p.erase(key)
		p["sparks"] = []
		p["debris"] = []
		p["smoke"] = []
	return p


## Plays event `ev` in the city `world` (WorldFxPlan.play); null when motion does not play.
static func play(ev: StringName, ctx: Dictionary, world: Node, camera: Camera3D, pen_host: Control,
		host_map: Callable = Callable(), bu_per_px: float = 1.0, oid: StringName = &"") -> WorldFxBurst:
	return WorldFxPlan.play(config(), plan(ev, ctx, oid), world, camera, pen_host, host_map, bu_per_px)
