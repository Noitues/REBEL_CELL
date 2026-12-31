class_name LandmarkLook
extends Resource
## ART-5 5b: the tuning of the landmark materials (assets/city/landmarks/landmark_look.tres): the concept's
## target_corps MODES (night and the round 11b cool day), its per-corp ramp TINT, hq_scene's floodlit and light-cone
## numbers and the round 34 reveal. Read-only at runtime (LandmarkMaterials copies values into materials).

## 3-band toon ramp (shadow / mid / lit) at night and by day, and the band edges on N.L (the spike's edges include
## the concept's 0.03 world light).
@export var ramp_night: Array[Color] = [Color(0.09, 0.08, 0.21), Color(0.20, 0.17, 0.36), Color(0.36, 0.30, 0.54)]
@export var ramp_day: Array[Color] = [Color(0.22, 0.26, 0.42), Color(0.50, 0.54, 0.64), Color(0.84, 0.84, 0.82)]
@export var ramp_edges: Vector2 = Vector2(0.118, 0.363)
## Per-corp tint on the ramp (target_corps.TINT), keyed by corporation id.
@export var corp_tint: Dictionary = {&"meridian": Color(1, 1, 1), &"solace": Color(0.92, 1.07, 0.96),
	&"halcyon": Color(1.0, 0.94, 1.08), &"orbital": Color(0.76, 1.02, 1.12), &"rebel_cell": Color(1.16, 0.88, 0.92)}
## Floodlit surfaces (lm_lit): emission share of the colour (the concept's 0.42 bloomed only in its emission pass;
## the spike post blooms every bright pixel, so 0.25, as 8p's compounds).
@export var lit_emission: float = 0.25
## Emission gains: neon (trims, rings, chaser) and windows, night and day; by day windows mix toward dark glass.
@export var neon_gain_night: float = 1.0
@export var neon_gain_day: float = 0.75
@export var window_gain_night: float = 1.0
## S9.2 (FACADE_RULES B5): the share of floor bands whose authored windows (lm_win) are lit, per corporation (A5 occupancy as one
## floor-band mask; a corporation not listed lights every band), and the band height in world units.
@export var window_occupancy_by_corp: Dictionary = {&"solace": 0.62}
@export var occupancy_floor_m: float = 3.0
## S9.2 (B5): the crown hologram per corporation (CityCrownHolo.build spec; BU, y above the roof's top). Not listed = none.
@export var crown_holo_by_corp: Dictionary = {&"solace": {"r": 3.0, "h": 7.0, "top_k": 0.55, "lift": 0.6, "color": Color(0.59, 1.0, 0.27), "gain": 1.1, "lines": 10.0}}
@export var window_gain_day: float = 0.55
@export var window_glass_day: Color = Color(0.10, 0.14, 0.20)
@export var window_glass_mix_day: float = 0.55
@export var sign_gain: float = 1.0
## Light cones (lm_beam): opacity of the emission over what is behind.
@export var beam_alpha: float = 0.22
## REBEL_CELL reveal (map34): the blackout front's flicker band, the lit share of detail-line windows before the
## reveal, and how far the detail-line buildings darken toward lines_dark once revealed.
@export var flicker_band: float = 0.12
## The red fist windows' emission over the city windows' (map34 lights the crest brighter and spills a red glow).
@export var fist_gain: float = 1.8
@export var lines_window_share: float = 0.85
@export var lines_dark: Color = Color(8.0 / 255.0, 6.0 / 255.0, 12.0 / 255.0)
@export var lines_dark_k: float = 0.55
## City HOUSE 1 (art 2026-11-20; HOUSE rules 1 and 4, A-214): the landmarks in `house_ground_corps` lose the neon lane
## strokes baked into their `id_ground` node (the glTF's lm_neon surface) and their street beds take the A-208 street
## treatment instead: dark asphalt with warm sodium pools along alternate kerbs. Units are the glTF's (1 lot = 6 BU).
## The Cell's district carried red beds with red / pink lane strokes over its whole street grid; the Cell still reads
## by its red fist windows. Empty = every landmark ground as authored.
@export var house_ground_corps: Array[StringName] = [&"rebel_cell"]
## And their building neon part (`<job>__neon`) is hidden: in the Cell's district it is 12 408 triangles of red, orange
## and pink rims round nearly every roof (the HOUSE panel's glowing roof outlines; the A-208 recipe has no roof rims).
@export var house_roof_neon_off: bool = true
## Asphalt emission (the bed surface stays the emissive lm_neon role, so the value is the colour on screen before the post).
@export var house_asphalt: Color = Color(0.040, 0.038, 0.055)
## Sodium pool colour at a pool's centre, the pool spacing along a street and its radius (BU), and the bed's grid step
## along the street (BU; the pools are vertex colour, so the step sets their roundness).
@export var house_sodium: Color = Color(0.33, 0.20, 0.08)
@export var house_pool_every_bu: float = 12.0
@export var house_pool_r_bu: float = 2.6
@export var house_bed_step_bu: float = 1.0
## A vertex of the lm_neon ground surface with a channel over this is a lane stroke (the authored beds are under 0.15;
## asphalt + sodium stays under it).
@export var house_stroke_min: float = 0.4
