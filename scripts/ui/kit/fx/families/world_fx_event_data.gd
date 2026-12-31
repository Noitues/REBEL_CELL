class_name WorldFxEventData
extends Resource
## FX3-D: one event of a world-space effect family (content/config/fx/families/<family>.tres `rows`): its weight tier,
## whose colours it wears, its pen, the pieces of the family's option it leaves out, the triage's break, and the raid
## playback hit-stop it asks for. The option is the family's look; the row says how this event wears it.

## Owner roles (whose effect): the raiding corp's colour (ctx.owner, else the corp default), ours (acid), damage pink.
const OWNER_CORP := &"corp"
const OWNER_OURS := &"ours"
const OWNER_DAMAGE := &"damage"
## Pen roles (the grease pen is the player's own mark): our plan yellow, our acid, our loss red, no pen.
const PEN_PLAN := &"plan"
const PEN_ACID := &"acid"
const PEN_THREAT := &"threat"
const PEN_NONE := &"none"

## The event id (not `id`: ContentRegistry keys content by id, and these ids are not content).
@export var event: StringName = &""
## The weight tier (FxConfigData.tiers by id; empty = the option's): its caps hold this event.
@export var tier: StringName = &""
## How much bigger / brighter it is than the family's base.
@export var scale: float = 1.0
@export var owner: StringName = OWNER_CORP
@export var pen: StringName = PEN_PLAN
## The pen mark (WorldFxPlan.PEN_KINDS; empty = the option's).
@export var pen_kind: StringName = &""
## Plan pieces left out (WorldFxPlan.PIECES: flash, roof, glow, sparks, smoke, debris, ring, column, decal, drop,
## tracer, pen, shake).
@export var off: Array[StringName] = []
## The ground ring's strength (0..1; below 0 = the option's) and the shake (px; below 0 = the option's).
@export var ring_alpha: float = -1.0
@export var shake_px: float = -1.0
## The raid playback hit-stop (ms at 1x, held to the tier's hit-stop cap): the playback clock holds this long on the
## event's tick (a kill lands), and the effect's budget grows by it.
@export var hitstop_ms: float = 0.0
## The triage's idea / break for the event (docs and the lab only; never player text).
@export var note: String = ""
