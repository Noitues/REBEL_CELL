class_name CityGradeConfig
extends Resource
## G1: the raid city grade, ported from the tide plates offline grade (P2 STYLE_CONTRACT section 2, `p2_grade.py`, `p3_look.py`) into the city post pass.
## Every number the shader reads is here (content/config/city_grade.tres holds the tuned values); `uniforms(tier)` maps them to `city_post` uniforms
## (`g1_*`). Read-only at runtime. Colours are display (sRGB) values like the plates Python.

## Master switch: off = the city post exactly as before (map mode, veil and all).
@export var enabled: bool = true
## The grade level per city quality tier (CityConfig.tier_for): 0 off, 1 lite (colour grade, lamp pools, water, tone map, finish in the 3D post), 2 adds the wet-street
## reflections and light shafts, 3 adds bloom, rain and the 2D finish. Index = tier.
@export var level_by_tier: Array[int] = [1, 2, 3]
## The level from which the 2D finish (tilt-shift, fringe, vignette, scan, grain) runs on the city view instead of in the 3D post.
@export var finish_level: int = 3

@export_group("Clean")
## Surface smoothing before the grade: radius px (at 1080 high), luma sigma, depth tolerance BU, taps. Radius 0 = off.
@export var clean_radius_px: float = 2.2
@export var clean_luma_sigma: float = 0.06
@export var clean_depth_bu: float = 1.5
@export var clean_taps: int = 12

@export_group("Ink")
@export var ink_alpha_k: float = 0.4
@export var ink_wobble_k: float = 0.3
## The share of the ground grime blots kept under the grade (the plates ground is smooth).
@export var grime_k: float = 0.0

@export_group("Hue")
## Rotates blue-violet hues (range deg) by `hue_shift_deg` at the end of the grade; negative = toward the plates cobalt.
@export var hue_shift_deg: float = -6.0
@export var hue_range: Vector2 = Vector2(232.0, 330.0)
@export var hue_soft_deg: float = 12.0
@export var hue_warm_keep: float = 1.0

@export_group("Canopy")
## Colour gain on the park tree domes (linear).
@export var park_gain: Color = Color(1.35, 1.18, 1.06)

@export_group("Buildings")
## A/B: true keeps the old see-through buildings (the ground pass shows the roads through them) under the grade.
@export var see_through_buildings: bool = false

@export_group("Windows")
## Multipliers on the city window emission and the share of lit windows under the grade.
@export var window_gain_k: float = 1.0
@export var window_share_k: float = 1.0
## G1 round 9: the window lattice's pitch and pane size as shares of the city config's (smaller = more windows per facade, regular rows and columns), and the dimmest window's
## share of the brightest (the spread of the per-window intensity).
@export var window_pitch_k: float = 1.0
@export var window_size_k: float = 1.0
@export var window_dim_min: float = -1.0
## Tapered buildings carry the lattice too.
@export var window_all: bool = false

@export_group("Tone")
## Display saturation on luma, the pow exponent and the dim (contract 2.1).
@export var saturation: float = 1.5
@export var contrast: float = 1.10
@export var dim: float = 0.95

@export_group("Warmth field")
## 0 = cool teal district, 1 = warm sodium district: a noise on the ground footprint plus a bias along the view axes (BU units).
@export var warm_noise_cells_bu: Vector3 = Vector3(26.0, 9.9, 3.3)
@export var warm_noise_weights: Vector3 = Vector3(0.5, 0.3, 0.2)
@export var warm_noise_gain: float = 1.32
@export var warm_noise_seed: float = 11.0
## The south / left bias of the lived-in downtown: per BU along the screen-down and screen-right ground axes, about `warm_origin_bu`.
@export var warm_bias_down_per_bu: float = 0.0016
@export var warm_bias_right_per_bu: float = -0.00063
@export var warm_origin_bu: Vector2 = Vector2(-338.7, -124.7)
## The baked district map (tools/look_parity/bake_warmth.py: the plates warmth field over the plate camera frame) and where that frame stands in the world;
## outside the frame the procedural field above takes over across `warm_map_feather` (share of the frame).
@export var warm_map: Texture2D = null
@export var warm_map_origin_bu: Vector2 = Vector2(-338.7, -124.7)
@export var warm_map_width_bu: float = 394.59
@export var warm_map_aspect: float = 0.5625
@export var warm_map_pitch_deg: float = 40.0
@export var warm_map_feather: float = 0.08
## The baked light spill (tools/look_parity/bake_spill.py: the plates blue ambient and light bleed over the same frame), its gain, and what it is outside the frame.
@export var spill_map: Texture2D = null
@export var spill_gain: float = 1.0
## The signed linear range the spill texture encodes (tools/look_parity/fit_spill.py).
@export var spill_range: Vector2 = Vector2(0.0, 0.75)
@export var spill_fallback: Color = Color(0.0174, 0.0221, 0.0711)
@export var warm_tint_cool: Color = Color(0.72, 1.04, 1.14)
@export var warm_tint_warm: Color = Color(1.22, 0.94, 0.74)
@export var lift_cool: Color = Color(0.004, 0.022, 0.040)
@export var lift_warm: Color = Color(0.040, 0.018, 0.012)
@export var lift_gain: float = 1.2

@export_group("Lights")
## Local-contrast lights (luma minus its blur above `light_thr`, times `light_gain`) are recoloured by district.
@export var light_thr: float = 0.03
@export var light_gain: float = 7.0
@export var light_blur_lod: float = 2.3
@export var light_warm: Color = Color(1.0, 0.56, 0.2)
@export var light_cool: Color = Color(0.25, 0.85, 1.0)
@export var light_pink_k: float = 0.28
@export var light_base: float = 0.72
@export var light_v_base: float = 0.5
@export var light_v_gain: float = 1.1
@export var light_mix: float = 0.9
@export var light_body_keep: float = 0.15
@export var pink_hue: Vector2 = Vector2(270.0, 340.0)
@export var pink_sat_min: float = 0.12

@export_group("Street")
## The street is any ground-class pixel (not a building, not the outer land) that is not green (park).
@export var green_hue: Vector2 = Vector2(70.0, 170.0)
@export var green_sat_min: float = 0.22
## A street pixel stands within this height (BU) of the terrain (a bridge deck is above it).
@export var street_hag_bu: float = 1.2
## The mip the park test also reads (a blurred pixel that is green marks the neighbourhood as park).
@export var green_blur_lod: float = 3.0
## Sodium lamp pools on a jittered world lattice: cell BU, share on, sigma BU, the pool wider sigma BU and amplitude.
@export var lamp_cell_bu: float = 3.0
## Kerb lamps per street lot per kerb (CityLampPlan; 2 = one per 3 BU: the lamps merge into a line), the brightness scale of the least busy street (avenues keep 1), and the sparse plaza-edge lamps (0 = none).
@export var lamp_per_lot: int = 2
@export var lamp_side_street_scale: float = 0.3
## G1 round 11: the global lamp brightness, and the low-rise scale: the lamps of a street whose surrounding buildings (mean roof height within `lamp_area_radius_lots` lots) are low keep `lamp_low_scale` of the core value, blending to 1 between the heights `lamp_area_h` (x low .. y high, BU).
@export var lamp_global_gain: float = 0.75
## G1 round 14: the share of the map veil kept (the mid-tone veil lift off the buildings; 1 = as before).
@export var veil_k: float = 1.0
@export var lamp_low_scale: float = 0.4
## G1 round 12: the scale in the dense tall core (it reads slightly brighter than the outskirts).
@export var lamp_high_scale: float = 1.3
@export var lamp_area_h: Vector2 = Vector2(14.0, 42.0)
@export var lamp_area_radius_lots: int = 5
## G1 round 10: plaza-edge lamps stand every this many lots, and only beside a building. Each lamp's own intensity is a seeded value in lamp_intensity_min .. 1.
@export var lamp_plaza_spacing_lots: int = 4
@export var lamp_intensity_min: float = 0.45
## No streetlight within this many lots of an elevated highway (ring, motorway, truck road) or its ramps.
@export var lamp_highway_reach_lots: int = 2
@export var lamp_sigma_bu: float = 1.15
@export var lamp_pool_sigma_bu: float = 2.18
@export var lamp_pool_amp: float = 0.28
@export var lamp_color: Color = Color(1.0, 0.36, 0.08)
@export var lamp_core_gain: float = 0.7
@export var lamp_pool_gain: float = 0.5
@export var lamp_warm_floor: float = 0.1
@export var lamp_warm_pow: float = 1.5
## The wet gloss tint on the street, cool and warm districts.
@export var gloss_cool: Color = Color(0.012, 0.018, 0.030)
@export var gloss_warm: Color = Color(0.030, 0.014, 0.006)

@export_group("Wet reflection")
## Vertical smear of the lights above onto the street (P3 wet2): taps, reach px (at 1080 high), decay per px, strength, puddle gain and the sky sheen.
@export var wet_taps: int = 14
@export var wet_reach_px: float = 64.0
## The lamp streaks march `wet_lamp_taps` steps up the column and accept a lamp whose street pixel depth is within `wet_lamp_depth_tol_bu` of the ground there.
@export var wet_lamp_taps: int = 32
@export var wet_lamp_depth_tol_bu: float = 1.5
## The share of the wider pool (peak 1) that also streaks: it widens the column under a lamp.
@export var wet_lamp_pool_k: float = 1.0
@export var wet_decay: float = 0.955
@export var wet_light_gain: float = 0.44
@export var wet_lamp_gain: float = 0.528
@export var wet_strength: float = 1.0
@export var wet_puddle_cell_bu: float = 4.5
@export var wet_puddle_edges: Vector2 = Vector2(0.58, 0.68)
@export var wet_puddle_gain: float = 1.1
@export var wet_ripple_cell_bu: Vector2 = Vector2(1.0, 0.12)
@export var wet_ripple_lo: float = 0.05
@export var wet_ripple_amp: float = 0.9
@export var wet_ripple_scale: float = 2.2
@export var wet_ripple_min_max: Vector2 = Vector2(0.15, 1.6)
@export var wet_sheen_puddle: float = 0.030
@export var wet_sheen_top: float = 0.012
@export var wet_sheen_color: Color = Color(0.35, 0.8, 1.0)

@export_group("Water")
## The material class value the outer land (and the sea) writes to ROUGHNESS (a class tag; the post reads it back), its tolerance, and the plate deep teal mirror.
@export var water_class_rough: float = 0.15
@export var water_class_tol: float = 0.04
## The tag the lawns and tree clumps write; the street is the class below `street_class_max`.
@export var park_class_rough: float = 0.30
## The tag the river water writes (class band 0.24 +- 0.03).
@export var river_class_rough: float = 0.24
@export var smear_gain_k: float = 0.3
@export var smear_reach_k: float = 2.2
@export var street_class_max: float = 0.08
@export var water_color: Color = Color(0.006, 0.05, 0.085)
@export var water_sky_k: float = 1.2
@export var water_sky_fall: float = 600.0

@export_group("River")
## The river / sea body under the grade: flow ripple (share, cell BU, speed BU/s, stretch along the flow), city light streaks (gain, reach px at 1080 high, decay per px, x wobble px), bank glow gain, deep navy mix and its colour.
@export var wat_ripple: float = 0.18
@export var wat_cell_bu: float = 14.0
@export var wat_flow_bu_s: float = 1.2
@export var wat_stretch: float = 4.0
@export var wat_streak_gain: float = 0.5
@export var wat_streak_reach_px: float = 90.0
@export var wat_streak_decay: float = 0.97
@export var wat_wobble_px: float = 3.0
@export var wat_bank_glow: float = 0.35
@export var wat_streak_mip: float = 4.0
@export var wat_navy_mix: float = 0.0
@export var wat_navy: Color = Color(0.004, 0.025, 0.11)
## G1 round 9, the river body: its colour (linear, dark blue-teal, edge to edge), the flow ripple share, the broad current bands (share, cell frequency 1/BU), the crest glints, the lamp
## reflections (gain, reach px at 1080 high, pool width x) smeared along the water.
@export var river_color: Color = Color(0.003, 0.022, 0.048)
@export var river_ripple: float = 0.45
@export var river_band: float = 0.3
@export var river_glint: float = 0.9
@export var river_band_freq: float = 0.06
@export var river_lamp_gain: float = 1.4
@export var river_lamp_reach_px: float = 70.0
@export var river_lamp_width_k: float = 1.6

@export_group("Atmosphere")
@export var haze_color: Color = Color(0.035, 0.05, 0.13)
@export var haze_strength: float = 0.18
@export var haze_pow: float = 1.3
@export var haze_body: float = 0.55
@export var haze_add: float = 1.1
## The frame depth range the haze spans, as a share of the ortho width.
@export var haze_range_k: float = 0.7
## Bloom of the lit pixels (taps at three sigmas, px at 1080 high, weights, threshold in display luma after the grade).
@export var bloom_sigma_px: Vector3 = Vector3(3.0, 9.0, 26.0)
@export var bloom_weight: Vector3 = Vector3(0.12, 0.10, 0.08)
@export var bloom_thr: float = 0.55
@export var bloom_taps: int = 10
## Rain streaks (count per frame, length px, slope, strength, brighten near lights).
@export var rain_count: float = 900.0
@export var rain_len_px: Vector2 = Vector2(18.0, 46.0)
@export var rain_slope: float = 0.28
@export var rain_k: float = 0.05
@export var rain_glow_gain: float = 7.0
@export var rain_color: Color = Color(0.55, 0.7, 1.0)
## Tilt-shift: the soft bands (share of the frame height, top and bottom) and the largest blur (px).
@export var tilt_top: float = 0.16
@export var tilt_bottom: float = 0.14
@export var tilt_px: float = 1.8

@export_group("Finish")
@export var aces: Vector3 = Vector3(2.51, 0.03, 2.43)
@export var aces_de: Vector2 = Vector2(0.59, 0.14)
@export var exposure: float = 1.0
## Street / ground body multiplier (linear rgb).
@export var ground_tint: Color = Color(1.0, 1.0, 1.0)
## G1 round 10: the same multiplier for open land (lots with no building, park, water or street: vacant ground, plazas).
@export var land_tint: Color = Color(1.0, 1.0, 1.0)
## G1 round 10: the shadow curve of the finished picture: pixels darker than `darks_y` (display luma) lose up to `darks_k` of their luma (smooth), so the percentiles p1 / p5 / p25 follow the plate.
@export var darks_k: float = 0.0
@export var darks_y: float = 0.38
## G1 round 9: the shore promenade (street pixels on land lower than `shore_dark_h`.y BU) is multiplied by this colour, fully under .x BU.
@export var shore_dark: Color = Color(1.0, 1.0, 1.0)
@export var shore_dark_h: Vector2 = Vector2(1.0, 4.0)
## Black point (display) and the luma it fades out by.
@export var black_level: float = 0.0
@export var black_fade: float = 0.35
## A colour trim on the linear picture before the filmic curve (1 = none).
@export var trim: Color = Color(1.0, 1.0, 1.0)
@export var vignette: float = 0.34
@export var vignette_from: float = 0.5
@export var vignette_pow: float = 1.6
@export var fringe_px: float = 1.6
@export var fringe_from: float = 0.72
@export var grain: float = 0.012
@export var scan: float = 0.04
@export var scan_every_px: float = 3.0
## Reference height the px values above are measured at (the plates are 1080 high).
@export var ref_height: float = 1080.0


@export_group("Ambient")
## The generated ambient / bounce light (replaces the fitted spill map: any seed, any camera). Colours are linear.
@export var amb_up: Color = Color(0.003, 0.010, 0.028)
@export var amb_wall: Color = Color(0.010, 0.010, 0.045)
@export var amb_up_warm: Color = Color(0.010, 0.020, 0.09)
@export var amb_wall_warm: Color = Color(0.008, 0.007, 0.014)
@export var amb_water: Color = Color(0.001, 0.013, 0.064)
@export var amb_sky: Color = Color(0.0, 0.0, 0.0)
@export var amb_gain: float = 1.0
@export var amb_wall_gain: float = 1.0
@export var amb_water_gain: float = 1.0
@export var amb_sky_gain: float = 1.0
@export var amb_sky_height_bu: float = 30.0
@export var amb_lamp_sigma_bu: float = 3.5
@export var amb_lamp_amp: float = 0.5
@export var amb_lamp_wall_reach_bu: float = 10.0
@export var amb_lamp_up_share: float = 1.0
## Screen-space occlusion of the ambient: ring radius px (at 1080 high), depth step BU, strength, taps.
@export var ao_radius_px: float = 16.0
@export var ao_depth_bu: float = 3.0
@export var ao_strength: float = 0.6
@export var ao_taps: int = 12
## Sky visibility from the roof height field (runtime, from the layout, any seed): strength on the ambient, strength on the body colour, first step BU, step growth, how much it darkens the body at zero visibility, the blocking elevation tan.
@export var skyvis_amb: float = 0.8
@export var skyvis_body: float = 0.5
@export var skyvis_step_bu: float = 5.0
@export var skyvis_growth: float = 1.8
@export var skyvis_body_dark: float = 0.5
@export var skyvis_block_tan: float = 8.0
## Lamp occlusion by the roof height field: strength 0..1 (0 = the old open pools), lamp head height BU, margin BU.
@export var lamp_occ: float = 1.0
## Shore smoothing ring radius px (at 1080 high), taps and the soft threshold edge; radius 0 = raw class edge.
@export var shore_radius_px: float = 14.0
@export var shore_taps: int = 12
@export var shore_soft: float = 0.3
@export var lamp_head_bu: float = 6.0
@export var lamp_occ_margin_bu: float = 1.0
## Light bleed of the scene's own bright parts: gain, screen mip, floor.
@export var bleed_gain: float = 0.0
@export var bleed_mip: float = 5.0
@export var bleed_floor: float = 0.15
## A/B debug: true uses the fitted plate maps (district warmth, fitted spill) of seed 7 at the plate camera instead of the generated model.
@export var use_fitted_maps: bool = false

@export_group("Plate lights")
## Light features laid out in the plate camera frame (px of the 1920x1080 plate; world-anchored through the frame mapping like the baked maps): the warm
## glow on the buildings round the hero light, the HOME beacon column and the rooftop searchlight cones of the first four hero towers (P3 shafts).
@export var hero_px: Vector2 = Vector2(1428.0, 640.0)
@export var hero_radius_px: float = 120.0
@export var hero_aspect: float = 1.4
@export var hero_gain: float = 0.9
@export var hero_add: float = 0.12
@export var hero_color: Color = Color(0.9, 0.35, 0.1)
@export var beacon_px: Vector2 = Vector2(355.8, 788.2)
@export var beacon_len_px: float = 420.0
@export var beacon_width_px: Vector2 = Vector2(18.0, 40.0)
@export var beacon_pow: float = 1.4
@export var beacon_gain: float = 0.14
@export var beacon_color: Color = Color(1.0, 0.86, 0.66)
@export var shaft_k: float = 0.7
@export var cone_px: Array[Vector2] = [Vector2(595.6, 228.0), Vector2(1145.0, 585.0), Vector2(265.0, 729.0), Vector2(1251.6, 143.0)]
@export var cone_colors: Array[Color] = [Color(0.78, 0.92, 1.0), Color(1.0, 0.48, 0.14), Color(0.12, 0.85, 0.62), Color(0.78, 0.92, 1.0)]
@export var cone_angle: Vector2 = Vector2(0.30, 0.10)
@export var cone_len_px: float = 330.0
@export var cone_width: Vector2 = Vector2(3.0, 0.16)
@export var cone_gain: float = 0.10
@export var cone_fall: float = 1.2
@export var cone_noise_cell_px: float = 30.0
## G1 round 10: the street lamps light the street and the foot of the facades beside it, in world space: the lamp field at the wall's footprint (gaussian sigma `lamp_wall_sigma_bu` BU: the reach from the kerb into the facade),
## at `lamp_wall_gain`, falling off exp(-h / `lamp_wall_h0_bu`) with the height above the local ground (about 3 floors to dark). Upper floors are lit by windows, crowns and signs only.
@export var lamp_wall_gain: float = 1.0
@export var lamp_wall_sigma_bu: float = 1.8
@export var lamp_wall_h0_bu: float = 3.0


@export_group("Facades")
## The plates lit hero facades and wordless signs (CityFacadeLook): quads `facade_lift_bu` off the wall, drawn at render priority `facade_priority` (after the post).
@export var facades_on: bool = true
@export var facade_lift_bu: float = 0.06
@export var facade_priority: int = 5
@export var facade_ink_bu: float = 0.35
@export var facade_depth_tol_bu: float = 0.5
@export var facade_sod: Color = Color(1.0, 0.48, 0.14)
@export var facade_ice: Color = Color(0.78, 0.92, 1.0)
@export var facade_jade: Color = Color(0.12, 0.85, 0.62)
@export var facade_lit_gain: float = 0.30
@export var facade_strip_gain: float = 0.55
@export var facade_atrium_gain: float = 0.95
@export var facade_top_gain: float = 2.4
@export var facade_mul_base: float = 0.18
@export var facade_mul_slab: float = 0.38
@export var facade_rim_gain: float = 0.38
@export var facade_ink_alpha: float = 0.8
@export var sign_rose: Color = Color(1.0, 0.30, 0.22)
@export var sign_body_alpha: float = 0.7
@export var sign_base: float = 0.12
@export var sign_gain: float = 2.6
@export var sign_hero_breath: float = 0.9
@export var sign_hero_wave: Vector2 = Vector2(0.22, 0.16)


static func _v3(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)


## The grade level for city quality tier `tier` (0 off, 1 lite, 2 full); 0 when `enabled` is off.
func level_for(tier: int) -> int:
	if not enabled or level_by_tier.is_empty():
		return 0
	return level_by_tier[clampi(tier, 0, level_by_tier.size() - 1)]


## The `city_post` uniforms (g1_*) for quality tier `tier`.
func uniforms(tier: int) -> Dictionary:
	return {
		&"g1_level": level_for(tier),
		&"g1_clean": Vector4(clean_radius_px, clean_luma_sigma, clean_depth_bu, float(clean_taps)),
		&"g1_ink": Vector3(ink_alpha_k, ink_wobble_k, grime_k),
		&"g1_hue": Vector4(hue_shift_deg, hue_range.x, hue_range.y, hue_soft_deg),
		&"g1_park": Vector2(park_class_rough, 0.05),
		&"g1_park_gain": _v3(park_gain),
		&"g1_hue_warm": hue_warm_keep,
		&"g1_tone": Vector3(saturation, contrast, dim),
		&"g1_warm_cells": warm_noise_cells_bu,
		&"g1_warm_weights": warm_noise_weights,
		&"g1_warm_noise": Vector3(warm_noise_gain, warm_noise_seed, lift_gain),
		&"g1_warm_bias": Vector4(warm_bias_down_per_bu, warm_bias_right_per_bu, warm_origin_bu.x, warm_origin_bu.y),
		&"g1_warm_tex": warm_map,
		&"g1_wmap_a": Vector4(warm_map_origin_bu.x, warm_map_origin_bu.y, warm_map_width_bu, warm_map_aspect),
		&"g1_wmap_b": Vector3(sin(deg_to_rad(warm_map_pitch_deg)), cos(deg_to_rad(warm_map_pitch_deg)), warm_map_feather if warm_map != null else 0.0),
		&"g1_spill_tex": spill_map,
		&"g1_spill_range": spill_range,
		&"g1_spill": Vector4(spill_fallback.r, spill_fallback.g, spill_fallback.b, spill_gain if spill_map != null else 0.0),
		&"g1_baked": 1.0 if use_fitted_maps else 0.0,
		&"g1_amb_up": _v3(amb_up), &"g1_amb_up_w": _v3(amb_up_warm), &"g1_amb_wall_w": _v3(amb_wall_warm) * amb_wall_gain, &"g1_amb_wall": _v3(amb_wall) * amb_wall_gain, &"g1_amb_water": _v3(amb_water) * amb_water_gain, &"g1_amb_sky": _v3(amb_sky) * amb_sky_gain,
		&"g1_amb_a": Vector4(amb_gain, amb_sky_height_bu, amb_lamp_sigma_bu, amb_lamp_amp),
		&"g1_amb_b": Vector2(amb_lamp_wall_reach_bu, amb_lamp_up_share),
		&"g1_skyvis": Vector4(skyvis_amb, skyvis_body, skyvis_step_bu, skyvis_growth),
		&"g1_lamp_occ": Vector3(lamp_occ, lamp_head_bu, lamp_occ_margin_bu),
		&"g1_wat_a": Vector4(wat_ripple, wat_cell_bu, wat_flow_bu_s, wat_stretch),
		&"g1_wat_b": Vector4(wat_streak_gain, wat_streak_reach_px, wat_streak_decay, wat_wobble_px),
		&"g1_wat_c": Vector3(wat_bank_glow, wat_streak_mip, wat_navy_mix),
		&"g1_wat_navy": _v3(wat_navy),
		&"g1_riv_col": _v3(river_color),
		&"g1_riv_a": Vector4(river_ripple, river_band, river_glint, river_band_freq),
		&"g1_riv_b": Vector3(river_lamp_gain, river_lamp_reach_px, river_lamp_width_k),
		&"g1_river": Vector2(river_class_rough, 0.03),
		&"g1_shore": Vector3(shore_radius_px, float(shore_taps), shore_soft),
		&"g1_skyvis_b": Vector2(skyvis_body_dark, skyvis_block_tan),
		&"g1_ao": Vector4(ao_radius_px, ao_depth_bu, ao_strength, float(ao_taps)),
		&"g1_bleed": Vector3(bleed_gain, bleed_mip, bleed_floor),
		&"g1_tint_cool": _v3(warm_tint_cool),
		&"g1_tint_warm": _v3(warm_tint_warm),
		&"g1_lift_cool": _v3(lift_cool),
		&"g1_lift_warm": _v3(lift_warm),
		&"g1_light_a": Vector4(light_thr, light_gain, light_blur_lod, light_pink_k),
		&"g1_light_b": Vector4(light_base, light_v_base, light_v_gain, light_mix),
		&"g1_light_c": Vector3(light_body_keep, pink_sat_min, 0.0),
		&"g1_pink_hue": pink_hue,
		&"g1_light_warm": _v3(light_warm),
		&"g1_light_cool": _v3(light_cool),
		&"g1_street": Vector4(street_hag_bu, street_class_max, green_sat_min, green_blur_lod),
		&"g1_green_hue": green_hue,
		&"g1_lamp_a": Vector4(lamp_cell_bu, 0.0, lamp_sigma_bu, lamp_pool_sigma_bu),
		&"g1_lamp_b": Vector4(lamp_pool_amp, lamp_core_gain, lamp_pool_gain, lamp_warm_floor),
		&"g1_lamp_pow": lamp_warm_pow,
		&"g1_lamp_color": _v3(lamp_color),
		&"g1_gloss_cool": _v3(gloss_cool),
		&"g1_gloss_warm": _v3(gloss_warm),
		&"g1_wet_a": Vector4(float(wet_taps), wet_reach_px, wet_decay, wet_strength),
		&"g1_wet_b": Vector4(wet_light_gain, wet_lamp_gain, wet_puddle_cell_bu, wet_puddle_gain),
		&"g1_wet_c": Vector3(float(wet_lamp_taps), wet_lamp_depth_tol_bu, wet_lamp_pool_k),
		&"g1_wet_edges": wet_puddle_edges,
		&"g1_wet_ripple": Vector4(wet_ripple_cell_bu.x, wet_ripple_cell_bu.y, wet_ripple_lo, wet_ripple_amp),
		&"g1_wet_ripple_b": Vector3(wet_ripple_scale, wet_ripple_min_max.x, wet_ripple_min_max.y),
		&"g1_wet_sheen": Vector3(wet_sheen_puddle, wet_sheen_top, 0.0),
		&"g1_wet_sheen_color": _v3(wet_sheen_color),
		&"g1_water": Vector4(water_class_rough, water_class_tol, water_sky_k, water_sky_fall),
		&"g1_water_color": _v3(water_color),
		&"g1_haze_color": _v3(haze_color),
		&"g1_haze": Vector4(haze_strength, haze_pow, haze_body, haze_add),
		&"g1_haze_range": Vector2(haze_range_k, 0.0),
		&"g1_bloom_sigma": bloom_sigma_px,
		&"g1_bloom_w": bloom_weight,
		&"g1_bloom": Vector2(bloom_thr, float(bloom_taps)),
		&"g1_rain_a": Vector4(rain_count, rain_len_px.x, rain_len_px.y, rain_slope),
		&"g1_rain_b": Vector2(rain_k, rain_glow_gain),
		&"g1_rain_color": _v3(rain_color),
		&"g1_tilt": Vector3(tilt_top, tilt_bottom, tilt_px),
		&"g1_aces": aces,
		&"g1_aces_de": Vector3(aces_de.x, aces_de.y, exposure),
		&"g1_trim": _v3(trim),
		&"g1_ground": _v3(ground_tint),
		&"g1_land": _v3(land_tint),
		&"g1_darks": Vector2(darks_k, darks_y),
		&"g1_shore_dark": _v3(shore_dark),
		&"g1_shore_dark_h": shore_dark_h,
		&"g1_black": Vector2(black_level, black_fade),
		&"g1_finish_a": Vector4(vignette, vignette_from, vignette_pow, fringe_px),
		&"g1_finish_b": Vector4(fringe_from, grain, scan, scan_every_px),
		&"g1_ref_height": ref_height,
		&"g1_hero_a": Vector4(hero_px.x, hero_px.y, hero_radius_px, hero_aspect),
		&"g1_hero_b": Vector4(hero_gain, hero_add, 0.0, 0.0),
		&"g1_hero_color": _v3(hero_color),
		&"g1_beacon_a": Vector4(beacon_px.x, beacon_px.y, beacon_len_px, beacon_gain * shaft_k),
		&"g1_beacon_b": Vector3(beacon_width_px.x, beacon_width_px.y, beacon_pow),
		&"g1_beacon_color": _v3(beacon_color),
		&"g1_cone_pos": _cone_pos(),
		&"g1_cone_col": _cone_col(),
		&"g1_cone_a": Vector4(cone_angle.x, cone_angle.y, cone_len_px, cone_gain * shaft_k),
		&"g1_cone_b": Vector4(cone_width.x, cone_width.y, cone_fall, cone_noise_cell_px),
		&"g1_lamp_wall": Vector3(lamp_wall_gain, lamp_wall_sigma_bu, lamp_wall_h0_bu),
	}


## The uniforms the facade shaders (hero_facade, sign_facade) share.
func facade_uniforms() -> Dictionary:
	return {
		&"col_sod": _v3(facade_sod), &"col_ice": _v3(facade_ice), &"col_jade": _v3(facade_jade), &"col_rose": _v3(sign_rose),
		&"gains": Vector4(facade_lit_gain, facade_strip_gain, facade_atrium_gain, facade_top_gain),
		&"mul_rim": Vector4(facade_mul_base, facade_mul_slab, facade_rim_gain, facade_ink_alpha),
		&"sign_a": Vector4(sign_body_alpha, sign_base, sign_gain, sign_hero_breath),
		&"sign_wave": sign_hero_wave,
		&"aces": aces, &"aces_de": Vector3(aces_de.x, aces_de.y, exposure),
		&"border_bu": facade_ink_bu, &"depth_tol_bu": facade_depth_tol_bu,
	}


func _cone_pos() -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 4:
		out.append(cone_px[i] if i < cone_px.size() else Vector2(-9999.0, -9999.0))
	return out


func _cone_col() -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in 4:
		var c: Color = cone_colors[i] if i < cone_colors.size() else Color.BLACK
		out.append(Vector3(c.r, c.g, c.b))
	return out
