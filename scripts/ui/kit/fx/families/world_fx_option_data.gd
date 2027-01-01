class_name WorldFxOptionData
extends Resource
## FX2-D / FX3-D: one option (FX3: the final one) of a world-space effect family (the 3D raid city: world_kill_burst,
## world_spawn_tracer, place_snap). Lengths are ms before the fit to the event's budget (the raid tick); sizes are in
## lots (CityConfig.lot_bu), so the effect scales with the city. A piece with a zero count / size is off. Real light:
## sparks, glow, rings and beams are emissive and add to the city's light; smoke and debris are lit by it; the flash is
## a real OmniLight3D on the buildings and the ground. The grease-pen mark is the player's annotation over the picture.

## The option's letter (A, B, C; not `id`: ContentRegistry keys content by id, and every family has an A) and a short
## lab title (lab captures only; never player text).
@export var variant: StringName = &""
@export var title: String = ""
## The weight tier (FxConfigData.tiers by id: fx_beat, fx_punch): its longest event, debris, shake and drawn frame rate
## hold the option.
@export var tier: StringName = &"fx_beat"
## The effect's natural length and its wind-up (ms; the wind-up ends at the contact: the hit, the landing, the shot).
@export var length_ms: float = 300.0
@export var windup_ms: float = 0.0
## The flash at the contact: OmniLight3D energy, range (lots), rise over the ground (lots), length (ms).
@export var flash_energy: float = 0.0
@export var flash_range: float = 0.0
@export var flash_lift: float = 0.0
@export var flash_ms: float = 0.0
## FX3-D: a second, wide light high over the spot that kicks across the nearby roofs for a frame or two at the contact
## (energy, range and rise in lots, length ms) and how far its colour goes from the hot ink to the owner's (0..1).
@export var roof_energy: float = 0.0
@export var roof_range: float = 0.0
@export var roof_lift: float = 0.0
@export var roof_ms: float = 0.0
@export var roof_owner: float = 0.0
## The hot glow sprite at the contact (lots; 0 = none), its length (ms).
@export var glow_size: float = 0.0
@export var glow_ms: float = 0.0
## Sparks: how many, their speed (lots / s), life (ms), streak (s of their speed drawn as a tail), thickness (lots),
## the fall (lots / s²) and the cone round straight up they fly in (deg; 180 = a hemisphere).
@export var spark_count: int = 0
@export var spark_speed: float = 0.0
@export var spark_life_ms: float = 0.0
@export var spark_streak: float = 0.0
@export var spark_size: float = 0.0
@export var spark_fall: float = 0.0
@export var spark_cone_deg: float = 180.0
## Smoke / dust puffs (lit by the city): how many, their size (lots, grown to `smoke_grow` x), their rise (lots), their
## life (ms), their spread (lots) and opacity.
@export var smoke_count: int = 0
@export var smoke_size: float = 0.0
@export var smoke_grow: float = 1.0
@export var smoke_rise: float = 0.0
@export var smoke_spread: float = 0.0
@export var smoke_life_ms: float = 0.0
@export var smoke_alpha: float = 0.0
@export var smoke_color: Color = Palette.CLEAR
## Debris (lit chunks in the owner's dark ink): how many, size (lots), speed (lots / s); they fall and bounce once.
@export var debris_count: int = 0
@export var debris_size: float = 0.0
@export var debris_speed: float = 0.0
## A ground ring (emissive) opening out from the contact: its end radius (lots), width (lots), length (ms).
@export var ring_radius: float = 0.0
@export var ring_width: float = 0.0
@export var ring_ms: float = 0.0
## The ring's strength (0..1: faint under the sparks, full as the breach's flash).
@export var ring_alpha: float = 1.0
## A scorch / ink decal left on the ground: size (lots), opacity; it holds to the end and fades over its last share.
@export var decal_size: float = 0.0
@export var decal_alpha: float = 0.0
## A body that drops onto the spot (a spawn pod, a placed puck): height (lots), size (lots); it lands at the contact.
@export var drop_height: float = 0.0
@export var drop_size: float = 0.0
## A tracer (from ctx.from to ctx.at): its width (lots), how long it shows (ms, from the contact); the wind-up glint at
## the shooter (lots).
@export var tracer_width: float = 0.0
@export var tracer_ms: float = 0.0
@export var glint_size: float = 0.0
## A sight line (a light in the owner's colour, lots wide; 0 = none) that draws on from the shooter through the
## wind-up and narrows to the shot: the telegraph reads before the hit.
@export var sight_width: float = 0.0
## The grease-pen mark (WorldFxPlan.PEN_KINDS): none, cross, ring, tick; its size (px
## at 1080p), when it starts (share of the length) and how long it takes to draw on (ms; then it holds still).
@export var pen_kind: StringName = &"none"
@export var pen_size_px: float = 0.0
@export var pen_start: float = 0.0
@export var pen_ms: float = 0.0
@export var pen_px: float = 4.0
## The camera's shake at the contact (px, held to the tier) and its decay (per s).
@export var shake_px: float = 0.0
@export var shake_decay: float = 0.0
## The hot ink (flash, spark cores) before it cools to the owner's colour.
@export var hot_color: Color = Palette.WHITE_HOT
