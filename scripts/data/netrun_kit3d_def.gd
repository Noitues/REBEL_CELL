class_name NetrunKit3dDef
extends Resource
## N3D spike (2026-11-18, user "Yes, 3D spike first"): the lit 3D netrun diorama's kit as read-only content
## (`content/netrun/netrun_3d_kit.tres`): module dimensions, the material swatches, the room light presets, the
## environment / post numbers, the two camera poses and the spike's one street slice. NetrunModuleKit builds modules from
## it; the lab (tools/netrun3d/n3d_lab.tscn) tunes and saves it. Never modified at runtime (the lab edits a duplicate).

const CONTENT_PATH := "res://content/netrun/netrun_3d_kit.tres"

## The street slice's seed (module draws: ArtSeed on NETRUN_KIT_STREAM).
@export var seed: int = 1
## Module dimensions (m): storey, slab, wall, window, sill, room depth, building depth, street strips, shaft, lamp...
@export var dims: Dictionary = {}
## Material swatches: name -> {albedo: Color, rough: float, metal: float, pattern: int, scale: Vector2, emit: Color}.
## Patterns (n3d_surface.gdshader): 0 plain, 1 brick, 2 panel, 3 paving, 4 fill, 5 clay, 6 water, 7 rock, 8 asphalt,
## 9 metal, 10 tile.
@export var materials: Dictionary = {}
## Room light presets by kit room kind: {key: Color, key_e: float, accent: Color, accent_e: float, screen: Color}.
@export var light_presets: Dictionary = {}
## Window light families (A-208 look208 windows.families) and curtain shares.
@export var window_cols: Dictionary = {}
## Sign neon colours (no red: foes keep Palette.HARM).
@export var sign_cols: PackedColorArray = PackedColorArray()
## A-208 grime: grime = clamp((1 - wealth) * (age_k - age), 0, 1); clutter_k = clamp((clutter_w - wealth) / clutter_span).
@export var grime_rule: Dictionary = {"age_k": 1.1, "clutter_w": 0.6, "clutter_span": 0.4}
## Global look multipliers the lab exposes.
@export var grime_k: float = 1.0
@export var window_emit: float = 2.2
@export var sign_emit: float = 5.0
@export var route_emit: float = 3.0
## The night key (directional) and ambient.
@export var key_color: Color = Color(0.5, 0.6, 1.0)
@export var key_energy: float = 0.35
@export var key_angle: Vector2 = Vector2(-38.0, -30.0)
@export var ambient_color: Color = Color(0.16, 0.18, 0.32)
@export var ambient_energy: float = 0.45
@export var sky_top: Color = Color(0.02, 0.03, 0.08)
@export var sky_horizon: Color = Color(0.18, 0.08, 0.24)
## Room / street light energies (multipliers on the presets).
@export var room_light_k: float = 1.0
@export var lamp_energy: float = 6.0
@export var lamp_color: Color = Color(1.0, 0.62, 0.25)
## Post: tonemap (0 linear, 2 filmic, 3 ACES, 4 AgX), exposure, glow, SSAO, SSR, fog.
@export var tonemap: int = 4
@export var exposure: float = 1.15
@export var glow_intensity: float = 0.9
@export var glow_bloom: float = 0.08
@export var glow_threshold: float = 0.9
@export var ssao_intensity: float = 2.0
@export var ssr_on: bool = true
@export var fog_density: float = 0.012
@export var fog_color: Color = Color(0.20, 0.16, 0.34)
@export var vol_fog_density: float = 0.025
@export var vol_fog_albedo: Color = Color(0.55, 0.55, 0.75)
@export var adjust_sat: float = 1.08
@export var adjust_contrast: float = 1.06
## Camera: the tilt (deg, down) and the two poses {centre: Vector2 (x, y m), size: float (ortho height m)}.
@export var tilt_deg: float = 6.0
@export var pose_wide: Dictionary = {"centre": Vector2(0.0, -1.0), "size": 27.0}
@export var pose_close: Dictionary = {"centre": Vector2(7.0, -7.6), "size": 7.6}
## Rain.
@export var rain_n: int = 900
@export var rain_color: Color = Color(0.55, 0.65, 0.95, 0.35)
## N3D2 (A-214): per-layer looks (NetrunDiorama.LAYERS: sky, street, under, rooms): exposure, sat, contrast, ambient, key,
## glow, fog, the under layer's depth ramp and cut rims, the layer's ink; a missing key falls back to the global numbers.
@export var layers: Dictionary = {}
## The spike's slice (stage metres, x along the street, y up from grade, z toward the camera; the facades' fronts at
## z 0): buildings [{id, x0, x1, storeys, type, family, wealth, age}], rooms [{id, kind, up, x0, x1, y0, y1, state,
## crew}], the shaft {x0, x1, y_bot}, the sewer {x, y, r}, the gallery {x0, x1, y0, y1}, the strata [{name, y0, y1,
## mat}], the route [{state, pts: [Vector3]}], figures [{x, z, facing}], the lamp x, the signs.
@export var slice: Dictionary = {}


## The schema's errors (empty when valid).
func validate() -> PackedStringArray:
	var e := PackedStringArray()
	for k: String in ["storey_m", "slab_m", "wall_m", "room_depth_m", "bld_depth_m", "walk_m", "road_m"]:
		if float(dims.get(k, 0.0)) <= 0.0:
			e.append("NetrunKit3dDef: dims.%s must be positive." % k)
	for m: String in materials:
		var d: Dictionary = materials[m]
		if not d.has("albedo") or typeof(d["albedo"]) != TYPE_COLOR:
			e.append("NetrunKit3dDef: material %s has no albedo colour." % m)
	for c: Color in sign_cols:
		if c.r > 0.85 and c.g < 0.35 and c.b < 0.35:
			e.append("NetrunKit3dDef: sign colour %s reads red (foes own red)." % c.to_html())
	for l: String in layers:
		if not (l in ["sky", "street", "under", "rooms"]):
			e.append("NetrunKit3dDef: unknown layer %s." % l)
	if tilt_deg < 0.0 or tilt_deg > 15.0:
		e.append("NetrunKit3dDef: tilt_deg out of 0..15.")
	if float(pose_wide.get("size", 0.0)) <= 0.0 or float(pose_close.get("size", 0.0)) <= 0.0:
		e.append("NetrunKit3dDef: pose sizes must be positive.")
	return e


## The material swatch `name` ({} none).
func mat(name: String) -> Dictionary:
	return materials.get(name, {})


## A-208's grime of a building of `wealth` and `age` (0..1), times grime_k.
func grime_of(wealth: float, age: float) -> float:
	return clampf((1.0 - wealth) * (float(grime_rule.get("age_k", 1.1)) - age), 0.0, 1.0) * grime_k


## A-208's clutter_k: working-class dressing share (0 for wealth >= clutter_w).
func clutter_of(wealth: float) -> float:
	return clampf((float(grime_rule.get("clutter_w", 0.6)) - wealth) / maxf(float(grime_rule.get("clutter_span", 0.4)), 0.001),
		0.0, 1.0)
