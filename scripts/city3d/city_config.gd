class_name CityConfig
extends Resource
## The unified city's config (ART-5 5a, from ART-1 1D's spike config): every number the 3D
## city reads (bible §4.1, §4.2, §6.1; concept recipes art-concepts-r43 round 36-40
## `layout36.py`, `unified40.py`, `target_corps.py`, `post40.py`). Read-only at runtime.
## The game's values live in `content/config/city_config.tres` (the whole city); the
## render spike keeps its district in `tools/spike/city/city_spike_config.tres`.

@export_group("World")
## PG0 (one metre): the city's scale (`content/config/city/city_scale.tres`). Setting it derives `lot_bu` and `fr_m_per_bu`;
## every new CityConfig starts with the shipped one, so there is no second literal of the metre.
@export var scale: CityScaleConfigData = null:
	set(v):
		scale = v
		if v != null:
			lot_bu = v.lot_bu()
			fr_m_per_bu = v.m_per_bu
## World units (BU) per lot: derived from `scale` (block 60.6 m at 1.667 m per BU = 36.4 BU; before PG0 6 BU). The BU
## constants below that are tied to the composition (camera orthos, band edges, snaps, chunk size) were multiplied by the
## ratio of the two lots (CityScaleConfigData.retune_k).
@export var lot_bu: float = 36.355


func _init() -> void:
	scale = load(CityScaleConfigData.CONFIG_PATH) as CityScaleConfigData

## The game's iso height px -> BU (unified40.KH = U / 41.64 * 1.15).
@export var height_px_bu: float = 0.16571
## The district: centre (lots) and radius (lots) of the game's layout that is built.
@export var district_centre: Vector2 = Vector2(34, 22)
@export var district_radius: float = 50.0
## The layout's look seed (NeonCity.city_seed).
@export var city_seed: int = 7

## HQ stand-in (the five locked heroes are ART-5): a stepped tower on the HQ lot, tiers,
## tier height (BU), inset per tier (lots), first inset (lots).
@export var hq_tiers: int = 9
@export var hq_tier_bu: float = 42.0
@export var hq_tier_inset: float = 0.42
@export var hq_inset: float = 1.2

@export_group("Camera")
@export var yaw_deg: float = 135.0
@export var pitch_deg: float = 40.0
## Camera distance from its target along the view axis (BU; orthographic, only for clipping).
@export var camera_distance: float = 15754.0
@export var camera_far: float = 36356.0
## The views: name -> [target lot x, target lot y, ortho width BU].
@export var views: Dictionary = {
	"grid": [34.0, 24.0, 2666.0],
	"raid": [32.0, 30.0, 2303.0],
	"netrun": [30.0, 27.0, 1151.0],
	"close": [27.0, 27.0, 364.0],
}
## Whole-city pose (designer 2026-10-19: the zoomed-out views match the A2 golden plate's hero camera; the playable
## City Grid keeps yaw/pitch above). Perspective from the south over the bay looking north: yaw, pitch, horizontal
## field of view (the plate's 28 mm lens on a 36 mm sensor), eye distance from the target (BU) and the target's offset
## from the city's centre (lots, +x east, +y south).
@export var whole_pose_yaw_deg: float = 90.0
@export var whole_pose_pitch_deg: float = 33.0
@export var whole_pose_fov_deg: float = 65.47
@export var whole_pose_dist_bu: float = 5575.0
@export var whole_pose_target_lots: Vector2 = Vector2(2.0, 2.0)
## Whole-city look (CityView3D.whole_look): the AAA-2 look blend at full night (it follows the night share), and the
## day look's ramp gain and grade (the A2 day plate is about half as bright as the Grid's day and warmer).
@export var whole_night_look: float = 1.0
@export var whole_day_ramp_gain: float = 0.25
## ... tinted per band (shadow, mid, lit): the plate's low sun lights faces warm and leaves the shade cool.
@export var whole_day_ramp_tint: Array[Color] = [Color(0.94, 0.92, 1.0), Color(1.0, 0.97, 0.94), Color(1.10, 1.0, 0.90)]
## ... and its long shadows: the far-LOD blocks cast under the whole-city pose, the sun's shadow out to this many BU.
@export var whole_far_shadows: bool = true
## ... and the land's ramp softness there (city_ground band_soft; 0 = the Grid's hard bands).
@export var whole_ground_band_soft: float = 0.3
## LOOK L5 (the plate's cloud shadows on the land, by day): how deep (0 off; x day share), blob size (world units), the
## field offset and the noise edges (city_ground cloud_*).
## LOOK L5 (critic r7): the whole-city night land's wet-street overrides (the moon's streaks lit the mountains white).
@export var whole_wet: Dictionary = {"wet_specular": 0.12, "streak_k": 0.0, "spec_max": 3.5, "slope_spec": 1.0}
@export var whole_cloud_k: float = 0.75
@export var whole_cloud_scale: float = 515.0
@export var whole_cloud_off: Vector2 = Vector2(3.1, 7.4)
@export var whole_cloud_edge: Vector2 = Vector2(0.48, 0.58)
@export var whole_shadow_dist_bu: float = 13330.0
@export var whole_day_grade: Color = Color(1.0, 0.95, 0.88)
## ... and its sky, haze colour and haze strength (the plate's grey-blue sky; its haze only greys the far land).
@export var whole_day_sky: Color = Color(0.30, 0.32, 0.38)
@export var whole_day_haze: Color = Color(0.36, 0.38, 0.44)
## LOOK L5: the whole-city atmosphere (CityView3D._whole_fog): the fog / sky colour by day and night, density (day, night),
## the depth band as multiples of whole_pose_dist_bu (begin, end), the depth curve and the sun scatter by day.
@export var whole_fog_day: Color = Color(0.58, 0.58, 0.66)
@export var whole_fog_night: Color = Color(0.05, 0.08, 0.11)
@export var whole_fog_density: Vector2 = Vector2(0.45, 0.85)
@export var whole_fog_depth: Vector2 = Vector2(1.0, 2.6)
@export var whole_fog_curve: float = 1.6
## LOOK L5 (designer 2026-10-20): the far side of the city blurred under the whole-city pose (CameraAttributesPractical on
## the WorldEnvironment): the far blur starts at x whole_pose_dist_bu, ramps over x whole_pose_dist_bu, amount.
@export var whole_dof_far: Vector3 = Vector3(1.1, 0.7, 0.08)
## ... and the colour saturation there (Environment adjustment; day, night).
@export var whole_saturation: Vector2 = Vector2(1.35, 1.15)
@export var whole_fog_sun_scatter: float = 0.25
@export var whole_day_haze_k: float = 0.12
## The share of whole_pose_dist_bu the buildings' depth haze starts at under the whole-city pose.
@export var whole_haze_start: float = 0.85
## LOOK L5: the whole-city night's haze colour and strength and its grade (the plate's neutral charcoal, no violet).
@export var whole_night_haze: Color = Color(0.05, 0.07, 0.09)
@export var whole_night_haze_k: float = 0.22
@export var whole_night_grade: Color = Color(1.0, 1.0, 1.0)
## The corp HQ sky beams of the whole-city night (the A2 plate's six searchlight shafts): length, base height above the
## HQ lot, start radius (BU), spread half-angle, emission, lean (degrees, alternating per HQ) and the night share they
## show above.
@export var whole_beam_len_bu: float = 340.0
@export var whole_beam_base_bu: float = -0.5
@export var whole_beam_start_r_bu: float = 2.5
@export var whole_beam_half_deg: float = 2.2
@export var whole_beam_emit: float = 0.6
## LOOK L5 (designer 2026-10-20): the beams start on the HQ's roof (its landmark's top + whole_beam_base_bu); these HQs
## have none (Halcyon keeps only its eye's beam).
@export var whole_beam_skip: Array[StringName] = [&"halcyon"]
@export var whole_beam_lean_deg: Vector2 = Vector2(9.0, 4.0)
@export var whole_beam_night_from: float = 0.5
## Building uniforms the whole-city pose overrides (keys of city_shaders building; the facade wash and edge neon
## average into a pink carpet at ~1100 BU, the plate's blocks are black with pinpoint windows), and the day water ramp gain.
@export var whole_building: Dictionary = {"wash_gain": 0.0, "edge_emit": 0.08, "win_emit": 3.6, "win_share": 0.5, "trim_emit": 0.15, "haze_k": 0.0,
	"trim_px_min": 0.0, "foot_dark": 0.3, "foot_h_bu": 16.0, "trim_bu": 0.0, "plinth_blue": 0.0, "facade_albedo": 0.22,
	"sign_share": 0.1, "sign_emit": 2.8, "sign_w": 0.9, "sign_z0": 0.3, "sign_z1": 0.85}
## ... and its colour uniforms (the netrun look's cyan / pink edges and violet haze read as a purple carpet; the plate's
## blocks are charcoal with warm light).
@export var whole_building_colors: Dictionary = {"edge_a": Color(1.0, 0.78, 0.5), "edge_b": Color(1.0, 0.9, 0.75),
	"haze_col": Color(0.04, 0.05, 0.06)}
## LOOK L5: the whole-city night post (AAA): bloom threshold and per-scale weights, and an exposure gain.
@export var whole_bloom_thr: float = 0.55
@export var whole_bloom_w: Vector3 = Vector3(0.34, 0.34, 0.3)
@export var whole_exposure_k: float = 1.6
## ... its post overrides (AAA uniforms: no chromatic fringe, the three rain layers' alpha 0) and the moon's colour.
@export var whole_aaa_post: Dictionary = {"aaa_ca": Vector3(0.0, 0.3, 1.5), "aaa_rain0b": Vector3(0.0, 1.0, 0.6),
	"aaa_rain1b": Vector3(0.0, 1.0, 1.0), "aaa_rain2b": Vector3(0.0, 3.0, 1.6)}
@export var whole_moon_color: Color = Color(0.78, 0.8, 0.86)
## ... and its energy (the plate's night land and mountains read dark blue-grey, not black).
@export var whole_moon_energy: float = 0.15
## LOOK L5: at the whole-city night each territory reads in its corporation's colour (the plate's districts): the lit
## windows pulled this far toward it, and the facades lit faintly in it.
@export var whole_terr_win_k: float = 0.85
## LOOK Solace HQ (designer 2026-10-21: the city round the helix read flat and pink): over the whole-city look, the aaa2 HQ page's city is
## darker facades with warm and cool lit windows, less of the territory's pink on windows and roofs, and a cool haze with depth.
@export var hq_page_building: Dictionary = {"terr_win_k": 0.25, "terr_wall_emit": 0.0, "win_emit": 3.4, "win_share": 0.55, "pbr_spec_k": 0.15}
## The aaa2 page: the Solace kit bodies' albedo factor (dark bodies carrying lit stripes), the road glow's factor, the helix' extra glow.
@export var hq_page_kit_dark: float = 0.1
@export var hq_page_road_glow_k: float = 0.2
@export var hq_page_lane_k: float = 0.06
## Solace HQ page: the kit bands' and the park's lit lines' emission factors (the near plinth rings and setback bands), the lawn's albedo factor.
@export var hq_page_kit_band_k: float = 0.25
@export var hq_page_park_lit_k: float = 0.4
@export var hq_page_lawn_k: float = 0.6
## The helix' soft green pool (plate hq_solace_overview): colour x gain on the plinth (radius = this share of the plinth radius) and on the nearest
## facades (radius BU, centred at this height BU over the compound's origin).
@export var hq_page_pool_color: Color = Color(0.35, 1.0, 0.25)
@export var hq_page_pool_plinth: Vector2 = Vector2(0.25, 1.1)
@export var hq_page_pool_facade: Vector3 = Vector3(0.12, 30.0, 40.0)
@export var hq_page_ramp: Array[Color] = [Color(0.025, 0.025, 0.035), Color(0.05, 0.05, 0.07), Color(0.09, 0.09, 0.12)]
## The six concrete families of the HQ page's buildings (the plates' charcoal facades, warm and cool).
@export var hq_page_concrete: Array[Color] = [Color(0.035, 0.035, 0.04), Color(0.045, 0.042, 0.04), Color(0.03, 0.034, 0.042), Color(0.04, 0.04, 0.045),
	Color(0.028, 0.03, 0.035), Color(0.05, 0.046, 0.042)]
@export var hq_page_building_colors: Dictionary = {"haze_col": Color(0.05, 0.07, 0.1)}
@export var hq_page_window_colors: Array[Color] = [Color(1.0, 0.78, 0.45), Color(1.0, 0.86, 0.6), Color(0.72, 0.86, 1.0), Color(1.0, 0.72, 0.4),
	Color(0.8, 0.9, 1.0), Color(1.0, 0.92, 0.72)]
@export var whole_terr_albedo_k: float = 0.3
@export var whole_terr_wall_emit: float = 0.012
## LOOK L5: the values whole_building restores for keys the shipped building block lacks.
@export var whole_building_base: Dictionary = {"trim_px_min": 1.5, "foot_dark": 1.0, "foot_h_bu": 12.0, "trim_bu": 0.22, "plinth_blue": 1.2, "facade_albedo": 0.85,
	"sign_share": 0.0, "sign_emit": 3.0, "sign_w": 1.0, "sign_z0": 0.3, "sign_z1": 0.85}
## LOOK L5: the night toon ramp at the whole-city pose (the plate's charcoal blue-grey blocks, not the map's violet night).
@export var whole_night_ramp: Array[Color] = [Color(0.07, 0.08, 0.10), Color(0.15, 0.16, 0.19), Color(0.27, 0.28, 0.31)]
## LOOK L5: the window colours at the whole-city pose (the plate's warm white / gold speckle; six, as window_colors).
@export var whole_window_colors: Array[Color] = [Color(1.0, 0.78, 0.45), Color(1.0, 0.86, 0.6), Color(1.0, 0.45, 0.85),
	Color(1.0, 0.7, 0.35), Color(0.45, 0.95, 1.0), Color(1.0, 0.82, 0.55)]
## LOOK L5: the whole-city neon sign colours (city_building sign_colors; the plate's pink / cyan / gold / magenta signage).
@export var whole_sign_colors: Array[Color] = [Color(1.0, 0.35, 0.75), Color(0.3, 0.9, 1.0), Color(1.0, 0.8, 0.3),
	Color(0.85, 0.4, 1.0)]
@export var whole_day_water_gain: float = 0.6
## Water children hidden under the whole-city pose (CityWater node names).
@export var whole_hide_water: PackedStringArray = PackedStringArray(["Piers", "PierLamps", "ShoreReflections", "SeaWall", "SeaWallLight"])
## LOOK L5: the A2 feature parts hidden at the whole-city pose (the rail glow dashes read as a wireframe overlay, the
## port piers as black bars on the bay rim).
@export var whole_hide_features: PackedStringArray = PackedStringArray(["RailGlow", "Piers"])
## ... and the road glow lines there by night (CityView3D._whole_road_glow): their gain and the night share they show from.
@export var whole_road_glow_gain: float = 0.32
@export var whole_road_glow_tint: Color = Color(1.2, 1.05, 1.15)
@export var whole_road_glow_from: float = 0.5
## The sea's caustic gain share under the whole-city pose.
@export var whole_caustic_k: float = 0.12
## LOOK L5: the vein foam at the whole-city pose, and the seabed under the translucent water there (city_water bed_*).
@export var whole_vein_foam: float = 0.0
@export var whole_bed: Dictionary = {"bed_k": 0.0, "bed_slope": 0.35, "bed_max_bu": 24.0, "bed_noise_bu": 160.0,
	"bed_noise_k": 0.8, "bed_clear_bu": 5.0}
## The sea's day colours under the whole-city pose (the plate's deep blue bay and open sea).
@export var whole_water_deep_day: Color = Color(0.012, 0.07, 0.2)
@export var whole_water_shore_day: Color = Color(0.04, 0.18, 0.34)
## Ortho clamp for a raid fitted to the network (bible Appendix C #13) and its margin (BU).
@export var raid_fit_min: float = 1333.0
## ART-3 6w: the widest raid is 640 (round 39's 380 framed the x1 layout; 5e's x2 Site spread
## doubles the network, which needs ~540-600 on the setup's map part at text 1.0).
@export var raid_fit_max: float = 3878.0
@export var raid_fit_margin: float = 242.0
## Critic r1 (raid 5): every raid step frames the whole route (target, THEN, END . HQ) with this share of the framed
## extent as a safe margin on each side (the stop chips stand over their rings), up to the wider route clamp.
@export var raid_fit_route_always: bool = true
@export var raid_fit_margin_share: float = 0.15
@export var raid_fit_route_max: float = 5453.0
## ART-3 6w uplink pads (unified40 lines 404-434): the pad's half-size as a share of its roof's
## shorter side, and the lowest roof (BU) that carries one.
@export var uplink_pad_share: float = 0.32
@export var uplink_min_top: float = 3.0

@export_group("LOD")
## post40.lod_of anchors: lod 2 = city (ortho 820), 1 = raid (176), 0 = transit (88).
@export var lod_ortho_city: float = 4969.0
@export var lod_ortho_raid: float = 1066.0
@export var lod_ortho_transit: float = 533.0
## View band where buildings go see-through (lod), and the see-through look (v3).
@export var see_through_lod_from: float = 1.50
@export var see_through_lod_to: float = 1.595
@export var see_through_opacity: float = 0.68
@export var see_through_dark: float = 0.86
@export var see_through_chroma: float = 1.35
@export var see_through_window_gain: float = 0.15
## Street lane glow at management zooms (raid / netrun) and sky lanes there.
@export var lane_glow_management: float = 0.28
@export var sky_lane_management: float = 0.35
## Car LOD (ortho): FAR above car_far_above, CLOSE below car_close_below; hysteresis share.
@export var car_far_above: float = 2424.0
@export var car_close_below: float = 909.0
@export var lod_hysteresis: float = 0.06
## Building detail tiers (ortho): raid detail (ledges, facet ink) at or below, transit
## detail (shopfronts) at or below.
@export var detail_raid_below: float = 2545.0
@export var detail_transit_below: float = 1212.0

@export_group("Quality tiers (Settings.city_quality; Deck = 1)")
## Index = tier. -1 (renderer default) reads quality_default.
@export var quality_default: int = 2
@export var quality_render_scale: Array[float] = [0.6, 0.75, 1.0]
@export var quality_shadows: Array[bool] = [false, true, true]
@export var quality_shadow_size: Array[int] = [1024, 2048, 2048]
@export var quality_msaa: Array[int] = [0, 0, 0]
@export var quality_ink: Array[bool] = [true, true, true]
@export var quality_fog: Array[bool] = [false, true, true]
@export var quality_rain: Array[bool] = [false, true, true]
## Resolution share of the ground-only pass under see-through buildings (it shows at
## 1 - opacity = 32 %, so half resolution reads the same and saves ~55 MB at 1080p).
@export var ground_pass_scale: float = 0.5
## Frame budget for the city (ms, plan §5.2).
@export var budget_ms: float = 8.0

@export_group("Combat backdrop (D17 on the city, ART-8 8w)")
## Per quality tier: the combat backdrop is a close-up of this city (true) or the baked
## still (false; the cheaper fallback below the tier).
@export var backdrop_city_tiers: Array[bool] = [false, true, true]
## A boss fight's HQ close-up: ortho width (BU) and the camera target's height on the HQ
## lot (BU); the HQ fills the gap between the wheels.
@export var backdrop_hq_ortho: float = 848.0
@export var backdrop_hq_lift: float = 182.0
## A regular fight's Site close-up: its least ortho width (BU) and target height (BU).
@export var backdrop_site_ortho: float = 364.0
@export var backdrop_site_lift: float = 48.0
## The DISPATCH canyon's close-up: share of the HQ-run framing's ortho.
@export var backdrop_canyon_share: float = 1.0
## LOOK-TOOLBOX (art-pass 2026-10-21): the Cell canyon backdrop's pitch (the run page's is 19): an eye-level street
## tipped down until the canyon walls reach the frame's top (no sky band).
@export var backdrop_canyon_pitch_deg: float = 32.0
## LOOK-TOOLBOX (art-pass 2026-10-21): the close-up hides the whole-city dressing (port cranes, ships, helicopters).
@export var backdrop_hide_dress: bool = true
## Fight won without a won mask: the target's kept (undimmed) ellipse, share of the view's
## width, round the target's point.
@export var backdrop_keep_radius: float = 0.16
## Parity fix S-ARENA (CMB-01, BACKDROP-01/02, MOTION-07): the close-up's own lit night look
## (the concept stills' blue-grey rainy city, not the Grid's dark night grade), applied once
## through CityView3D.set_night_share (night share 0 = this look in full; rain and fog kept,
## the landmarks' look per focus below). Keys as CityViewMotion.day_look.
@export var backdrop_ramp: Array[Color] = [Color(0.34, 0.25, 0.38), Color(0.56, 0.43, 0.58), Color(0.92, 0.80, 0.88)]
@export var backdrop_sky: Color = Color(0.17, 0.16, 0.27)
@export var backdrop_window_gain: float = 1.4
@export var backdrop_neon_gain: float = 1.2
@export var backdrop_grade: Color = Color(0.96, 0.98, 1.04)
@export var backdrop_bloom: float = 0.6
@export var backdrop_glow_threshold: float = 0.8
## The landmarks' own look in the close-up (LandmarkLook), per focus: an HQ in its day
## materials (false: combat_solace.jpg's pale lit helix; rain and the night sky stay), a Site
## landmark in its night ones (site_solace_night.jpg's lit cross and neon trims).
@export var backdrop_hq_landmarks_night: bool = false
@export var backdrop_site_landmarks_night: bool = true
## The canvas grade over the close-up (combat_backdrop.gdshader `city_exposure` / `city_tint`,
## city only; the stills are the concept already): the sRGB close-up decoded to linear, times this exposure,
## encoded back to sRGB (1 = identity), then times the tint (LOOK-TOOLBOX 2026-10-21; was 1 - (1 - V)^5).
@export var backdrop_exposure: float = 8.0
## The grade's highlight shoulder: the exposed linear light that lands on white (extended Reinhard; 0: a plain
## clip). Keeps snow, cloud and lit roofs from blowing out at the close-up's exposure (LOOK-TOOLBOX 2026-10-21).
@export var backdrop_white: float = 3.0
## LOOK-TOOLBOX (2026-10-21): a Site fight's close-up exposure is backdrop_exposure times this: at the 30 degree pitch
## its wider frame of dark tower faces sits under the concept band where the HQ shots do not.
@export var backdrop_site_exposure_gain: float = 3.0
@export var backdrop_tint: Color = Color(0.96, 1.0, 1.04)
## Per corporation, in place of backdrop_tint (Halcyon's deep violet night sits under the
## concept band without a little more light).
@export var backdrop_tint_by_corp: Dictionary = {&"halcyon": Color(1.1, 1.12, 1.14), &"meridian": Color(1.2, 1.2, 1.22), &"orbital": Color(1.08, 1.08, 1.1)}
## ... and its saturation toward the grey (1 = kept). B2 (art director): 1: the 0.6 cap is the wheel
## pools' only (UiScrimPools); between the wheels the subject and its neon keep full saturation.
@export var backdrop_saturation: float = 1.0
## Concept-derived band for the settled close-up's mean relative luminance (linear, the frame
## between the top bar's and the hand's bands): the night stills (bakes of the concept
## generators) measure 0.053 (Solace HQ) .. 0.187 (Solace Site); main before the fix 0.017 .. 0.049.
@export var backdrop_luma_band: Vector2 = Vector2(0.05, 0.19)
## The soft blur pool behind each wheel (combat_backdrop.gdshader pool_falloff, stills and city
## alike) and the won look's keep ellipse: the edge's exponent, exp(-(d / reach) ^ falloff).
## B1a: the pool's darkening moved to the shared UiScrimPools layer (UiScrimLook wheel_pool_*:
## x0.55 in a soft disc of 1.25 R, review D1; it replaces backdrop_pool_dark 0.55 in this
## falloff); the HP numbers keep 4.5:1 and the wheel rims 3:1 over the settled close-up
## (test_parity_arena_backdrop).
@export var backdrop_pool_falloff: float = 4.0
## Per corporation: the HQ close-up's least ortho width (BU; else backdrop_hq_ortho) and the
## share of the view its landmark is fitted into (else backdrop_hq_frame).
@export var backdrop_hq_ortho_by_corp: Dictionary = {}
@export var backdrop_hq_frame_by_corp: Dictionary = {}
## Per corporation: the HQ landmark meshes the framing fits (else backdrop_fit_keep): Meridian's
## crane (combat_worst_case_v4.png's yellow crane between the wheels), not the whole yard and
## train, which spread 180 BU wide and would push the close-up out past the LOD and the budget.
@export var backdrop_hq_fit_keep_by_corp: Dictionary = {&"meridian": PackedStringArray(["crane_solid", "crane_lit"])}
## Where the HQ landmark's box is fitted for a boss fight (share of the view: between the
## wheels, under the top bar, its foot behind the hand as combat_solace.jpg), and where a Site
## fight's subject (the fought Site's building) is fitted (site_solace_night.jpg's clinic:
## large, between the wheels, above the hand). Only the meshes whose name holds a word of
## backdrop_fit_keep count toward a landmark's box (the body, not the light beams and neon
## rays spread over the ground). (The close-ups' camera: backdrop_close_* below.)
@export var backdrop_hq_frame: Rect2 = Rect2(0.32, 0.05, 0.36, 0.85)
@export var backdrop_site_frame: Rect2 = Rect2(0.33, 0.24, 0.34, 0.56)
@export var backdrop_fit_keep: PackedStringArray = PackedStringArray(["solid"])
## B2 (integration review D1, designer 2026-10-06: "a perspective close-up for every fight"): the
## close-ups' camera is a perspective view backdrop_close_pitch_deg down (designer 2026-10-21: 30 to 40, into the lit canyon of r11 / r26; supersedes D1's 6 to 10 for backdrops),
## looking at the facade, its horizontal field of view backdrop_close_fov_deg (D1: a 35 to 50 mm
## lens on a 36 mm frame = 54 to 40 degrees; 44 is a 44 mm lens), the canyon's `fov_deg` path
## (HQRUN-08). It replaces backdrop_hq_pitch_deg 24 / backdrop_site_pitch_deg 22 (the iso
## look). Depth haze past the subject toward the night sky (backdrop_sky) at backdrop_haze_k
## (D1: 15 to 20 %).
@export var backdrop_close_pitch_deg: float = 30.0
@export var backdrop_close_fov_deg: float = 44.0
@export var backdrop_haze_k: float = 0.18
## B2 (art director): the close-up's rain: thin streaks at this strength that never lift the blacks.
@export var backdrop_rain_alpha: float = 0.15
## B2 (D1): the low camera's view cut (BackdropCatalog.view_cut): buildings nearer the eye than the subject's near face
## less this margin (BU), in the wedge to its sides widened by it, give way where they rise over the sight line.
@export var backdrop_close_cut_margin: float = 14.0
## LOOK-TOOLBOX (designer 2026-10-21): the view cut also clears every building nearer than the subject whose screen box
## overlaps the subject's grown by this (px).
@export var backdrop_close_cut_screen_pad: float = 24.0
## B2 (D1): the cut keeps the sight line from the eye to this share of the subject's height clear
## (0, B2 art director: its foot: an open street in front of the subject; lower roofs stay).
@export var backdrop_close_sight_share: float = 0.0
## B2 (D1): how far past the subject (BU) the close-up still draws the city (its camera's far plane).
@export var backdrop_close_far_bu: float = 8483.0
## B2 (art director): a Site fight's subject building between the wheels: its middle at this
## share of the view, its height this share of the view's (35-45 %), its width at most this share.
@export var backdrop_site_close_centre: Vector2 = Vector2(0.5, 0.45)
@export var backdrop_site_close_height: float = 0.55
@export var backdrop_site_close_max_width: float = 0.6
## Per corporation (else the three above): a Site landmark that must read (Solace General's cross and helipad,
## art-pass 2026-10-22) is fitted larger / elsewhere. Only the corporations listed change; the other Sites keep the numbers above.
@export var backdrop_site_close_height_by_corp: Dictionary = {&"solace": 0.78}
@export var backdrop_site_close_max_width_by_corp: Dictionary = {&"solace": 0.62}
@export var backdrop_site_close_centre_by_corp: Dictionary = {&"solace": Vector2(0.5, 0.5)}
## Per corporation: the view cut also takes the procedural towers inside the Site landmark's footprint (they hide its
## front; the landmark itself stays).
## Per corporation: a lit cross panel on each end wall of the Site landmark that faces the camera (BackdropCatalog / CombatBackdrop.dress_site;
## the S2 glb has no cross, only a cross-shaped plan): `wall` (BU from the landmark's centre to the wing end), `y`, `panel`, `span`, `arm`
## (BU), `lift` (panel depth), `facing` (least cosine to the view), `panel_color` (the lit panel: a glowing square reads at any blur), `color` (the cross),
## optional `halo` (x panel) and `halo_color` (an additive glow past the panel).
@export var backdrop_site_cross_by_corp: Dictionary = {&"solace": {"wall": 17.62, "y": 5.6, "panel": 8.2, "span": 5.8, "arm": 2.0, "lift": 0.15, "facing": 0.3, "panel_color": Color(0.9, 1.0, 0.72), "color": Color(0.10, 0.62, 0.22)}}
## Per corporation: roof props (CityRoofProps names) the Site close-up leaves off (Solace: the billboard in the foreground).
@export var backdrop_site_hide_props_by_corp: Dictionary = {&"solace": PackedStringArray(["billboard_0", "billboard_1", "billboard_2", "billboard_3"])}
## Per corporation: the away cap (see backdrop_away_cap) for that corp's own Site close-up (Solace: the pale towers behind the hospital
## sit one tier below it). Only the corporations listed change.
@export var backdrop_site_away_cap_by_corp: Dictionary = {&"solace": 0.18}
@export var backdrop_site_cut_own_by_corp: Dictionary = {&"solace": true}
## ... and a low building's telephoto: the eye at least this far (BU) from it, the lens no narrower.
@export var backdrop_site_close_min_eye_bu: float = 364.0
@export var backdrop_site_close_min_fov_deg: float = 10.0
## ... and its focus: the city outside the block dims by this share, the ellipse (the block's
## shape) reaching this times its half width, the block lit by this factor.
@export var backdrop_site_focus_dim: float = 0.45
@export var backdrop_site_focus_reach: float = 1.2
@export var backdrop_site_focus_lift: float = 1.8
## B2 b (art director): the Site block lit by its own neon instead of backdrop_site_focus_lift (kept
## for the stills): its windows x this, a rim of the corp colour at this strength on its edges, the
## street in front catching it at this strength.
@export var backdrop_site_window_gain: float = 2.0
@export var backdrop_site_rim_gain: float = 0.35
## LOOK-TOOLBOX (art-pass 2026-10-21, ART_BIBLE 3.14): the Site's building is the brightest thing in frame: the
## close-up inside its focus ellipse times this (combat_backdrop.gdshader `subject_base`; was 0.72, a dim).
@export var backdrop_site_subject_lift: float = 1.35
## LOOK-TOOLBOX (ART_BIBLE 3.14): the city behind each wheel (the wheel pools) dims by this share, so the blocks
## there read low, dark and sparsely lit (shader `pool_dim`).
@export var backdrop_pool_dim: float = 0.5
## LOOK-TOOLBOX (art-pass 2026-10-21): outside the subject's focus ellipse, sRGB luma over this cap is squeezed
## (shader `away_cap`; 1: off), so snow, cloud or a lit roof never outshine the subject. HQ shots only (a Site frame is
## mostly "away": the cap would flatten its lit faces).
@export var backdrop_away_cap: float = 0.45
## LOOK-TOOLBOX (art-pass 2026-10-21): the CITY-A2 feature parts the close-up hides (CombatBackdrop.hide_features):
## the raised road decks read as a brown band across the wheels' gap.
@export var backdrop_hide_features: PackedStringArray = PackedStringArray(["Roads", "RoadGlow", "Ramps", "Pillars"])
@export var backdrop_site_street_gain: float = 1.2
## A Site fight's subject when the model has not measured the Site's building yet: a block of
## this many lots round the Site's point (half width) and this tall (BU); an HQ with no
## landmark is a block of backdrop_site_hq_height over its HQ lots.
@export var backdrop_site_reach: int = 2
## The measured subject is grown to at least this footprint (BU) round its centre: one
## procedural tower alone is too slight to carry the shot.
@export var backdrop_site_subject_span: float = 30.0
@export var backdrop_site_height: float = 24.0
@export var backdrop_site_hq_height: float = 60.0
## The HQ in a Site shot's back: the close-up zooms out round the subject by this step, while
## the subject keeps backdrop_site_subject_min of the view (its larger share: width or height), until the HQ's point at
## backdrop_site_hq_show of its height stands below backdrop_site_hq_top of the view.
@export var backdrop_site_zoom_step: float = 1.1
@export var backdrop_site_subject_min: float = 0.3
@export var backdrop_site_hq_show: float = 0.6
@export var backdrop_site_hq_top: float = 0.06
## The built city stops this many lots inside city_rect (a bare ground strip at the edge); the
## close-up re-records those cut chunks whole (backdrop_extend_lots).
@export var backdrop_site_edge_margin: float = 4.0
## A Site or HQ shot records the city past city_rect within this many lots of its target (its own
## copy of the model, CombatBackdrop._extend_city), so the frame is city all round.
@export var backdrop_extend_lots: int = 56
## The subject reads first: outside an ellipse of backdrop_focus_radius (share of the view's
## width) round the subject the close-up softens (blur, in texels) and dims (share taken off).
@export var backdrop_focus_radius: float = 0.18
@export var backdrop_focus_blur: float = 3.0
@export var backdrop_focus_dim: float = 0.22
## ... and inside it the subject is lit up by this gain (1 = as the city).
@export var backdrop_focus_lift: float = 1.3
## The close-up renders at most this many px tall (0: the view's own size) and is drawn scaled
## to the view (CombatBackdrop.render_px): the backdrop sits softened behind the wheels, and
## its wider lit framing keeps the 8 ms city budget at 1080p (budget_ms).
@export var backdrop_render_height: int = 0
## LOOK-TOOLBOX (2026-10-21): the close-up's own city_post uniforms (uniform -> value), set on the backdrop's view
## only (CityView3D.post_material) after its look, so the whole-city and map looks never move. The concept's
## (r11 / r26 combat) ink: one clean line on silhouettes and strong creases, no wobble doubling, no grime blots.
## LOOK-TOOLBOX (2026-10-21): the close-up's key light comes from this direction in the camera's own frame (x right,
## y up, z toward the viewer): from the upper left, a little in front, as the concepts light their facades (r11 / r26
## combat). The city's world sun (to_light) lit whatever faces it met at each close-up's yaw, often only the backs.
@export var backdrop_key_cam: Vector3 = Vector3(-0.55, 0.6, 0.55)
@export var backdrop_post: Dictionary = {"ink_wobble_px": 0.0, "ink_normal_edge": 0.8, "ink_depth_edge": 3.0,
	"ink_alpha": 0.9, "ink_width": 1.0, "grime": 0.0}
## plan1 1B-COMBAT F10 (one backdrop per fight): how long (s) a fight's backdrop waits on its
## night sky for the close-up; a close-up not ready by then is dropped and the still shows for
## the rest of the fight (the still is never swapped for the close-up mid-fight).
@export var backdrop_city_wait_s: float = 2.0

@export_group("Landmark footprints (parity S-ARENA round 2)")
## Inside a landmark's cleared box the procedural buildings give way only on the lots it
## stands on: lots under its triangles that reach below landmark_footprint_ground BU and rise
## above landmark_footprint_rise BU (walls, not ground plates or floating beams), grown by
## landmark_footprint_grow lots; meshes named with a word of landmark_footprint_skip (light
## beams over the ground) never count. Before, the whole box cleared: blank lots round
## Meridian's yard and under Halcyon's eye beam, on the Grid too.
@export var landmark_footprint_ground: float = 2.0
@export var landmark_footprint_rise: float = 3.0
## BASE2a (2026-11-19): 1 lot was 6 BU (10 m) of margin at the old lot; at the plate-scale lot (36.4 BU, 60 m) it cleared a 60 m ring round every landmark (Meridian: 34 lots under a 3-lot box). The lots under the walls are already whole lots, so no further margin.
@export var landmark_footprint_grow: int = 0
@export var landmark_footprint_skip: PackedStringArray = PackedStringArray(["beam"])

@export_group("Buildings")
## Facet cell (BU) the walls are split into, and the jitter (share of a cell / BU).
@export var facet_cell: float = 1.7
@export var facet_jitter: float = 0.28
## G1 round 10: building shape variety (CityShapeKit). Weights per territory ("" = the sprawl; the corporation id otherwise) over the kinds plain, setback, L, T, chamfered, rounded, cylinder, podium tower, slanted top
## (a kind below its least height is dropped); roof features (spire, antenna mast, rooftop units) shares for towers over `shape_roof_tall_from` BU (x spire, y mast, z units) and for low buildings (z units).
@export var shape_weights: Dictionary = {
	"": [0.18, 0.08, 0.14, 0.10, 0.10, 0.04, 0.02, 0.0, 0.06, 0.12, 0.16],
	"meridian": [0.56, 0.12, 0.12, 0.08, 0.06, 0.02, 0.0, 0.02, 0.02, 0.0, 0.0],
	"halcyon": [0.54, 0.18, 0.04, 0.04, 0.06, 0.08, 0.02, 0.02, 0.02, 0.0, 0.0],
	"orbital": [0.54, 0.10, 0.0, 0.0, 0.04, 0.08, 0.12, 0.08, 0.04, 0.0, 0.0],
	"rebel_cell": [0.56, 0.10, 0.14, 0.10, 0.04, 0.0, 0.0, 0.0, 0.06, 0.0, 0.0],
	"solace": [0.5, 0.10, 0.10, 0.08, 0.08, 0.08, 0.02, 0.02, 0.02, 0.0, 0.0]}
@export var shape_roof_tall_from: float = 30.0
## G1 round 10: the city's neon (CityNeonKit): hotspots per territory, the least traffic share and building count at one, their spacing and radius (lots); the storefront strips (share of busy-street walls, height BU, gain);
## the hotspot screens (least building height, share of walls, gain), roof screens (share), wet streaks (length BU, gain) and the LED crowns of the tallest towers.
## G1 round 10: pocket parks in the Solace sector (CitySolacePockets): how many, the tallest building (BU) that may give way to one, their spacing (lots), the path's width (BU) and colour.
@export var pocket_park_count: int = 5
@export var pocket_park_radius_lots: float = 26.0
@export var pocket_park_max_h: float = 40.0
@export var pocket_park_sep_lots: float = 5.0
@export var pocket_path_bu: float = 0.9
@export var pocket_path_color: Color = Color(0.52, 0.47, 0.40)
@export var neon_on: bool = true
## G1 round 17: at least this many holo ads per city (the tallest non-Solace towers of at least `neon_holo_floor_h` BU get the rest).
@export var neon_holo_min_count: int = 0
## Round 39: the bay bank highlight (gain, half width in lots).
@export var bay_bank_gain: float = 1.0
@export var bay_bank_half_lots: float = 0.06
## Round 39: park dressing (CityParkDress): on, the least connected park lots to dress, the share of park lots left as tree-free clearings, path half width (lots) / colour / lit core colour, pond colour.
@export var park_dress_on: bool = true
## PERF2 (designer 2026-11-23): the campaign views (map, netrun street) dress only the lots of the site network's box grown by
## `detail_margin_lots` (CityView3D.detail_rect): outside it the buildings, ground, roads and lamps stay; the neon, kit signs and
## the park / bare-lot / open-lot dressing are not built. Off: every view dresses the whole city.
@export var detail_zone_on: bool = true
@export var detail_margin_lots: int = 16
## PERF2: the campaign map draws each block of this many x this many chunks as one node per building family / ground / parks /
## lanes once its city is built (CityView3D.merge_chunks; ~25k draw calls -> a few thousand). 0: every chunk draws its own.
@export var map_merge_chunks: int = 8
## PERF3: the merge levels (CityView3D._block_of): level L (blocks of map_merge_chunks * 2^L chunks a side) is taken from this many
## chunks away from the site network (index 0 is unused: level 0 is the rest).
@export var map_merge_far_chunks: PackedInt32Array = PackedInt32Array([0, 2, 6])
## PERF3: a frame's budget (ms) for a staged view's model-arrival steps (CityView3D.staged_build); one step runs a frame at least.
@export var stage_budget_ms: float = 12.0
## PERF5f: the side (lots) of a bucket of CityPrismGrid, the prism index the street camera's per-pose reads use.
@export var prism_grid_lots: int = 8
## PERF5g: the street's city draws one frame in this many while a fight or reward board covers it (CityView3D.set_render_step).
## 0 (RenderStep.FROZEN; designer 2026-11-24 "Ok if it doesnt update"): it draws once and holds that picture.
@export var under_room_render_step: int = 0
## LIFE1: while the board covers the city, its moving lights (the motion groups `life_groups`) draw live over the held picture
## in a second viewport that shares the city's world: they carry render layer bit `life_layer_bit` (1 to 20, besides the world and
## ground bits), the viewport is `life_scale` of the city's size, and the composite is added over the picture at `life_alpha`.
@export var life_layer_bit: int = 3
@export var life_scale: float = 0.5
@export var life_alpha: float = 1.0
## LIFE2: the overlay's occluders (CityLifeMatte): a black copy of the static solids in the camera's frustum, so a car behind a building is hidden.
@export var life_matte_on: bool = true
## LIFE2: the overlay camera stands this much higher than the city camera (0: the same pose) and looks at the point `life_cam_focus_bu`
## ahead of it, so the street and the sky lanes are in its frame instead of the wall the docked pose faces.
## LIFE3: 0 now. No car lane is in the docked frustum at any lift (measured), so the lift found nothing, and the facade life has to sit
## exactly over the held picture's own windows (a lifted camera sees the roofs, not the wall the board covers).
@export var life_cam_lift_bu: float = 0.0
## LIFE3: the facade life (CityLifeMatte.FACADE_CODE): the lit windows and trim of the walls in frame pulse on the overlay. Gain scales the
## added light (0: the matte is black again), the shares are the windows that flicker off in bursts and that shift colour.
@export var life_facade_gain: float = 1.0
## Emission luminance under which a wall pixel stays black (the wall's spill; only lit windows and trim pulse). The docked street's
## windows are dim (measured: nothing passes 0.22).
@export var life_facade_lit_min: float = 0.04
@export var life_facade_flicker_share: float = 0.2
@export var life_facade_hue_share: float = 0.15
@export var life_cam_focus_bu: float = 60.0
@export var life_groups: PackedStringArray = PackedStringArray(["traffic", "sky", "props", "heat"])
@export var park_dress_min_lots: int = 20
@export var park_clearing_share: float = 0.22
@export var park_path_half_lots: float = 0.1
@export var park_path_color: Color = Color(0.34, 0.38, 0.30)
@export var park_path_glow: Color = Color(0.55, 0.95, 0.5)
@export var park_pond_color: Color = Color(0.04, 0.2, 0.42)
## Round 41: the path lit core (width factor, lamp spacing in lots, lamp colour) and the apron waterfront (CityApronDress): reach in lots from the rect edge, warehouse share, quay colour, warehouse colours, lamp colour.
@export var park_path_glow_k: float = 0.4
@export var park_path_lamp_every: float = 1.6
@export var park_lamp_color: Color = Color(1.0, 0.85, 0.5)
@export var apron_dress_on: bool = true
@export var apron_dress_reach: int = 6
@export var apron_warehouse_share: float = 0.35
@export var apron_quay_color: Color = Color(0.42, 0.44, 0.46)
@export var apron_warehouse_colors: PackedColorArray = PackedColorArray([Color(0.24, 0.27, 0.34), Color(0.30, 0.24, 0.30), Color(0.20, 0.30, 0.30)])
@export var apron_lamp_color: Color = Color(1.0, 0.8, 0.45)
## Round 39: the gap (BU) between a holo ad's base and its host's roof (the mount).
@export var neon_holo_gap_bu: float = 0.6
@export var neon_holo_floor_h: float = 14.0
## G1 round 14b: the tree underglow alpha, the holo projection beam gain, and whether the plan's own ground interchange stubs are hidden under the new flyovers.
@export var neon_tree_glow_alpha: float = 0.0
@export var neon_holo_beam: float = 0.22
@export var hide_plan_ramps: bool = true
## Round 37 (rule 16): draw the plan's own interchange ramps whose ends land on road lots (de-duplicated within this many metres of a drawn ramp); drop view-invented ramps that do not land on road lots; the largest deck-to-raster centre offset (BU) the audit accepts.
@export var plan_ramps_on: bool = true
@export var plan_ramp_dedup_m: float = 120.0
@export var ramp_road_only: bool = true
## BASE2a (2026-11-19): 12 BU was 2 lots at the 6 BU lot; PG0 made the lot 36.4 BU and left it, so a vertex inside a road lot (up to 0.71 lot from its centre, 25.7 BU) failed it. Restated as 0.75 lot (27.3 BU): a deck must still lie on its own road's raster lots, one lot off fails.
@export var road_deck_offset_bu: float = 27.3
## Round 42: the deck underside is this many BU under its walking surface (the clearance audit).
@export var deck_thick_bu: float = 1.0
## G1 round 14: per-territory body tints (territory -> Color) and their share, so districts read apart at a squint; hotspot buildings darken by `neon_body_dark` at the centre (the screens gain contrast from their surroundings).
@export var district_tints: Dictionary = {"halcyon": Color(0.20, 0.62, 0.66), "meridian": Color(0.72, 0.42, 0.24), "orbital": Color(0.26, 0.36, 0.95), "rebel_cell": Color(0.70, 0.22, 0.60), "": Color(0.45, 0.35, 0.80)}
@export var district_tint_k: float = 0.5
## Solace buildings (the blocks round the garden) are darkened so the park stays a dark void (no pale boxes).
@export var solace_body_dark: float = 1.0
## Solace campus buildings (the non-HQ Solace blocks): body tint toward lit teal glass and its share; roof gardens (green) and a teal lit edge on their roofs.
@export var solace_campus_tint: Color = Color(0.16, 0.5, 0.46)
@export var solace_campus_tint_k: float = 0.55
@export var roof_trim_dim: float = 0.6
@export var neon_body_dark: float = 0.4
## Avenue traffic: dashes of tail / head light per avenue lot (count per kerb lane per lot) and their brightness.
@export var avenue_traffic_per_lot: int = 4
@export var avenue_traffic_gain: float = 2.2
## G1 round 14: the round-12 neon look (screen content, per-channel tone map, white-hot glow, bloom in the district colour) on (true) or the round-13 look (false); and the dithered glow (true) instead of the smooth additive gradients.
@export var neon_r12: bool = true
@export var neon_dither: bool = false
## G1 round 13: the full neon avenue strip (a hotspot every N lots along one avenue, at least `min_lots` long) and the avenue glow line's strength.
@export var neon_strip_every_lots: int = 6
@export var neon_strip_min_lots: int = 12
@export var neon_avenue_alpha: float = 0.0
## G1 round 12: background signage outside hotspots: least building height, blade-sign share per avenue wall, roof logo share, holo ads (least height, share).
@export var neon_bg_min_h: float = 20.0
@export var neon_blade_share: float = 0.45
@export var neon_roof_logo_share: float = 0.15
@export var neon_holo_min_h: float = 24.0
@export var neon_holo_share: float = 0.0
## G1 round 11: the neon's spill (wall halo and street pool: coverage share and the pool's length BU), the streak (coverage), the crossings (lots radius round a hotspot, coverage), stepped-roof lit edges (gain, width BU) and green rooftop gardens (share of low flat roofs, tallest building, gain).
@export var neon_spill_alpha: float = 0.08
## G1 round 12: the hotspot colour haze (radius in lots, gain) and the body tint toward the hotspot colour (share at the centre).
@export var neon_haze_radius_lots: float = 5.0
@export var neon_haze_gain: float = 0.05
@export var neon_body_tint: float = 0.15
@export var neon_spill_len_bu: float = 14.0
@export var neon_streak_alpha: float = 0.35
@export var neon_cross_radius_lots: float = 4.5
@export var neon_cross_alpha: float = 0.05
@export var neon_edge_gain: float = 1.5
@export var neon_edge_bu: float = 0.35
## City HOUSE 1 (art 2026-11-20): the share of stepped (setback) roofs whose tier edges carry the lit edge. 0: none, the
## glowing roof outlines the HOUSE panel flags (A-208 recipe: no roof rims; a corp precinct tower wears a crown, the
## kit's wall-top band). 1 = every stepped roof (G1 round 11).
@export var neon_edge_share: float = 0.0
@export var neon_garden_share: float = 0.12
@export var neon_garden_max_h: float = 40.0
@export var neon_garden_gain: float = 0.8
@export var neon_hotspots_per_terr: int = 6
@export var neon_hotspot_min_traffic: float = 0.6
@export var neon_hotspot_min_built: int = 9
@export var neon_hotspot_sep_lots: float = 6.0
@export var neon_hotspot_radius_lots: float = 12.5
@export var neon_store_share: float = 0.55
@export var neon_store_h_bu: float = 2.4
@export var neon_store_gain: float = 1.4
@export var neon_screen_min_h: float = 12.0
@export var neon_screen_share: float = 1.0
@export var neon_strip_share: float = 0.3
@export var neon_screen_gain: float = 0.55
@export var neon_roof_share: float = 0.45
@export var neon_streak_bu: float = 20.0
@export var neon_streak_gain: float = 0.4
@export var neon_crown_min_h: float = 40.0
## PG4q: the traffic (0..1) a street class index gives a wall that looks onto it (CityStreetsConfigData.CLASSES order: motorway, arterial, collector, local, lane, service, stair), and the half side (lots) of the built-lot square a graph crossing needs `neon_hotspot_min_built` lots in.
@export var neon_class_tr: PackedFloat32Array = PackedFloat32Array([0.0, 0.9, 0.6, 0.3, 0.1, 0.1, 0.0])
@export var neon_hotspot_graph_radius: int = 3
@export var neon_crown_share: float = 0.8
@export var neon_crown_h_bu: float = 1.0
@export var neon_crown_gain: float = 1.2
@export var shape_roof_share_tall: Vector3 = Vector3(0.12, 0.22, 0.30)
@export var shape_roof_share_low: Vector3 = Vector3(0.0, 0.0, 0.55)
@export var facet_normal_jitter: float = 0.12
## Unit-mesh height classes (BU upper bounds) for the facet rows.
@export var height_classes: Array[float] = [8.0, 20.0, 45.0, 1000.0]
@export var height_class_rows: Array[int] = [3, 8, 18, 30]
@export var wall_columns: int = 4
## Tone jitter per triangle (toon colour multiplier range).
@export var tone_min: float = 0.86
@export var tone_max: float = 1.12
## Building families (unified40.FAMS_C), the territory tint share, roof lift.
@export var families: Array[Color] = [Color(0.42, 0.40, 0.52), Color(0.38, 0.44, 0.52), Color(0.52, 0.42, 0.40),
	Color(0.36, 0.42, 0.40), Color(0.48, 0.44, 0.36), Color(0.40, 0.38, 0.46)]
@export var territory_tint: float = 0.28
@export var roof_gain: float = 1.08
## Neon roof trim share and width (BU). City HOUSE 1 (art 2026-11-20): share 0 (was 0.07), no neon roof rims (A-208).
@export var roof_trim_share: float = 0.0
@export var roof_trim_bu: float = 0.12
## Window grid (BU): pitch, size, first floor, lit share, brightness floor.
@export var window_pitch: Vector2 = Vector2(1.6, 1.9)
@export var window_size: Vector2 = Vector2(0.8, 0.7)
@export var window_first: float = 1.6
@export var window_share: float = 0.3
@export var window_dim_min: float = 0.5
@export var window_colors: Array[Color] = [Color(1.0, 0.68, 0.28), Color(1.0, 0.68, 0.28), Color(1.0, 0.8, 0.5),
	Color(0.45, 0.9, 1.0), Color(1.0, 0.42, 0.72), Color(0.9, 0.9, 1.0)]
## Window emission gain (night).
@export var window_gain: float = 1.4
## G1: smooth the beach corners of the visual ground (CityMeshKit.shore_h) so the shoreline is a smooth curve; corners at or above `shore_beach_bu` (BU) keep the terrain height.
@export var shore_smooth_on: bool = true
@export var shore_beach_bu: float = 1.5
## Relaxation passes on the sea wall / river bank chains (0 = the lot-stepped wall; 28 passes is a Gaussian of about 1.3 lots).
@export var shore_chaikin: int = 28
## Ledge every N BU (the ink catches it at raid zoom).
@export var ledge_every: float = 6.0
@export var ledge_bu: float = 0.16

@export_group("Light (target_corps night mode)")
## 3-band toon ramp: shadow / mid / lit colours, band edges on N.L.
@export var ramp: Array[Color] = [Color(0.09, 0.08, 0.21), Color(0.20, 0.17, 0.36), Color(0.36, 0.30, 0.54)]
@export var ramp_edges: Vector2 = Vector2(0.118, 0.363)
## Direction toward the key light (Godot world; target_corps sun 48/-28/-38).
@export var to_light: Vector3 = Vector3(-0.705, 0.591, 0.392)
## LOOK L5 (designer 2026-10-20): the whole-city pose's sun, the plate's (city_preset A2: elevation 14 deg, azimuth 35 deg
## from east toward north = far right of the view, low): the direction toward it (world), blended in by the look.
@export var whole_to_light: Vector3 = Vector3(0.795, 0.242, -0.557)
## LOOK L5 (designer 2026-10-20): the landmarks' light cones under the whole-city pose (landmark_beam.gdshader uniforms;
## kept by night) and the HQs' glow gain there by landmark key (Meridian's gold read too loud).
@export var whole_lm_beam: Dictionary = {"beam_alpha": 0.30, "beam_soft": 2.2, "beam_shimmer": 0.35, "beam_gain": 1.3}
@export var whole_landmark_gain: Dictionary = {&"meridian": 0.45}
## LOOK L5 (designer 2026-10-20): the HQs' toon ramp toned under the whole-city pose, by landmark key: Vector3(saturation k,
## value k by day, value k by night) on ramp_shadow / ramp_mid / ramp_lit (Meridian's gold day, the A2 HQs' lilac night).
@export var whole_landmark_tone: Dictionary = {
	&"meridian": Vector3(0.45, 0.78, 1.0),
	&"aurelian": Vector3(0.25, 1.0, 0.7),
	&"tethys": Vector3(0.0, 1.0, 0.55),
	&"dress": Vector3(0.3, 0.85, 0.32),
}
## ... and their body colour there by landmark key: Vector2(saturation k, value k) (landmark_toon albedo_sat / albedo_k).
@export var whole_landmark_albedo: Dictionary = {&"meridian": Vector2(0.5, 0.72), &"dress": Vector2(0.75, 0.8)}
## LOOK L5 (designer 2026-10-20): the A2 HQs that are no game corporation's (CityA2Hqs), by A2 landmark style: size
## (radius_k x the A2 radius), their parts' colours, whether it floats ("on_water", "y" BU), the cleared lots (clear_k x
## its radius) and its sky beam's colour.
@export var a2_hq_look: Dictionary = {
	"colosseum_circus": {"radius_k": 0.62, "aspect": 0.8, "tiers": 3, "tier_h": 2.4, "bays": 56, "steps": 7, "arena": 0.42,
		"wall": 0.09, "stone": Color(0.86, 0.80, 0.68), "stone_dark": Color(0.60, 0.54, 0.46), "arch": Color(1.0, 0.80, 0.50),
		"rim": Color(1.0, 0.84, 0.55), "sand": Color(0.80, 0.70, 0.52), "clear_k": 1.08, "beam": Color(1.0, 0.86, 0.62)},
	"pier_city": {"radius_k": 1.0, "on_water": true, "y": 0.0, "deck_k": 0.26, "deck_h": 1.2, "dome_k": 0.14, "dome_h": 0.85,
		"satellites": 6, "piers": 8, "pier_k": 0.42, "pier_w": 2.0, "mast_h": 2.6,
		"towers": 6, "tower_h_k": 2.6, "tower_w_k": 0.22, "floor_bu": 0.9, "dome_tall": 1.5, "glass": Color(0.55, 0.66, 0.74), "white": Color(0.92, 0.94, 0.96),
		"deck": Color(0.70, 0.72, 0.74), "neon": Color(0.35, 0.9, 1.0), "win": Color(0.75, 0.95, 1.0), "clear_k": 0.3,
		"beam": Color(0.45, 0.75, 1.0)}}
## LOOK L5 (designer 2026-10-20): the whole-city pose's dressing (CityA2Dress): the port (pier deck lift BU, crane gap /
## span / reach m and height BU, the moored share, the yard's rows / bays m, fill share, container height BU and colours),
## ships (count, length m, beam share, freeboard and house BU, least depth BU, island clearance rho, spacing m, wake share
## of the length), the helicopters (count, altitude BU, reach from the district centre m, searchlight lead m, pool radius
## BU, the cone's strength top / bottom, the pool's), the police bars (per road, classes, bar size BU) and the lights'
## shader uniforms ("police": police_light.gdshader, "spot": spot_light.gdshader; their `on` follows the night).
@export var a2_dress: Dictionary = {
	"pier_lift_bu": 0.8, "concrete": Color(0.62, 0.62, 0.60), "lamp": Color(1.0, 0.8, 0.5),
	"crane_cols": [Color(0.85, 0.30, 0.18), Color(0.95, 0.70, 0.20), Color(0.25, 0.55, 0.75)], "crane_gap_m": 260.0,
	"crane_h_bu": 6.0, "crane_span_m": 70.0, "crane_reach_m": 110.0, "tip_light": Color(1.0, 0.15, 0.1),
	"moored_share": 0.8, "moor_gap_m": 40.0, "yard_row_m": 48.0, "yard_bay_m": 95.0, "yard_fill": 0.8,
	"container_h_bu": 0.6,
	"container_cols": [Color(0.42, 0.17, 0.13), Color(0.15, 0.24, 0.36), Color(0.20, 0.32, 0.24), Color(0.50, 0.40, 0.18),
		Color(0.52, 0.52, 0.50), Color(0.33, 0.22, 0.20), Color(0.30, 0.30, 0.32)],
	"ships": 16, "ship_len_m": Vector2(120.0, 320.0), "ship_beam_k": 0.16, "ship_freeboard_bu": 0.6, "house_h_bu": 1.4,
	"ship_isle_rho": 2.4, "ship_gap_m": 900.0, "wake_k": 0.9, "wake_w_k": 0.7,
	"hull_cols": [Color(0.18, 0.20, 0.24), Color(0.45, 0.14, 0.12), Color(0.20, 0.30, 0.38), Color(0.85, 0.85, 0.82)],
	"house": Color(0.90, 0.90, 0.88), "ship_win": Color(1.0, 0.85, 0.55), "wake": Color(0.42, 0.55, 0.60),
	"isle_stone": Color(0.66, 0.62, 0.55), "isle_roof": Color(0.55, 0.30, 0.22), "isle_win": Color(1.0, 0.82, 0.5),
	"helis": 6, "heli_alt_bu": 38.0, "heli_reach_m": 900.0, "heli_body": Color(0.12, 0.13, 0.16), "heli_scale": 1.8,
	"spot_col": Color(0.85, 0.92, 1.0), "spot_lead_m": 220.0, "pool_r_bu": 9.0, "spot_cone_a": Vector2(0.45, 0.08),
	"pool_a": 0.8,
	"cops_per_road": 3, "cop_classes": [&"ring", &"motorway"], "cop_bar_bu": Vector3(2.2, 0.9, 0.5),
	"police": {"gain": 5.0, "rate": 1.6}, "police_day_on": 0.5,
	"spot": {"gain": 0.6, "soft": 2.5}, "pool": {"gain": 0.7, "soft": 0.0},
}
@export var sky: Color = Color(0.03, 0.025, 0.06)
@export var neon_gain: float = 1.2
@export var ground: Color = Color(0.20, 0.20, 0.25)
@export var street: Color = Color(0.13, 0.13, 0.16)
@export var plaza: Color = Color(0.26, 0.25, 0.30)
## LOOK L5 (hybrid port of the Blender plate's `terrain_col`, CityTerrainColor): the land's palette (Blender day TCOL), the
## rule's thresholds (Blender BU; heights x terrain_h_scale for r2's lower mountains), and the share of `ground` mixed in.
@export var terrain_colors: Dictionary = {"forest": Color(0.10, 0.17, 0.07), "meadow": Color(0.25, 0.33, 0.13),
	"rock": Color(0.16, 0.16, 0.21), "snow": Color(0.30, 0.31, 0.38), "beach": Color(0.55, 0.50, 0.40)}
@export var terrain_rule: Dictionary = {"forest_from": 0.35, "forest_h": 90.0, "forest_noise": 0.7, "rock_slope": 0.10,
	"rock_slope_span": 0.35, "rock_h": 150.0, "rock_h_span": 120.0, "snow_h": 215.0, "snow_span": 40.0, "beach_h": 3.0,
	"beach_k": 0.7, "noise_lo": 0.92, "noise_span": 0.16, "curv_k": 0.14, "curv_lots": 3}
@export var terrain_h_scale: float = 0.3
## LOOK L5 (hybrid port, Blender city_preset DISTRICTS `mat` + DAY_MATS): the facade albedo per territory ("" the sprawl),
## the facade families ([weight, Color]; city for the corps, sprawl off-territory) and how far a family pulls the district
## colour. Empty district_mats keeps the old `families` + `territory_tint`.
@export var district_mats: Dictionary = {
	"meridian": [Color(0.30, 0.20, 0.14), Color(0.26, 0.22, 0.20), Color(0.34, 0.24, 0.16)],
	"solace": [Color(0.40, 0.46, 0.43), Color(0.34, 0.40, 0.38), Color(0.46, 0.50, 0.47)],
	"halcyon": [Color(0.36, 0.34, 0.46), Color(0.32, 0.30, 0.42), Color(0.40, 0.38, 0.50)],
	"orbital": [Color(0.30, 0.34, 0.42), Color(0.26, 0.30, 0.38), Color(0.36, 0.40, 0.48)],
	"aurelian": [Color(0.86, 0.78, 0.62), Color(0.80, 0.72, 0.56), Color(0.91, 0.84, 0.67)],
	"tethys": [Color(0.16, 0.20, 0.26), Color(0.14, 0.18, 0.24), Color(0.20, 0.24, 0.30)],
	"": [Color(0.32, 0.30, 0.36), Color(0.28, 0.27, 0.32), Color(0.36, 0.33, 0.38)]}
@export var day_mats: Dictionary = {
	"city": [[0.36, Color(0.52, 0.50, 0.47)], [0.20, Color(0.14, 0.20, 0.24)], [0.16, Color(0.46, 0.26, 0.19)],
		[0.12, Color(0.40, 0.25, 0.15)], [0.16, Color(0.62, 0.60, 0.56)]],
	"sprawl": [[0.22, Color(0.52, 0.50, 0.47)], [0.22, Color(0.48, 0.30, 0.24)], [0.20, Color(0.46, 0.32, 0.20)],
		[0.14, Color(0.62, 0.58, 0.56)], [0.12, Color(0.24, 0.32, 0.36)], [0.10, Color(0.58, 0.40, 0.42)]]}
@export var day_mats_k: float = 0.35
## LOOK L5: the share of buildings that take their day family colour whole, and the per-building value jitter (+/-).
@export var day_mats_pure_share: float = 0.3
@export var facade_value_jitter: float = 0.3
## LOOK L5 (hybrid port, Blender city_preset PARKS + city_world_a2 park_trees): park lawn colour and lift (BU), the share
## of park lots with trees, clumps per lot, trees per clump, clump spread (lots), tree radius range (BU), dome width and
## height factors, and the tree colours.
@export var park_lawn: Color = Color(0.06, 0.34, 0.06)
@export var park_lawn_lift: float = 0.004
## Designer 2026-10-20 (no hard lawn squares): the lawn's cells per lot side, its second tone, the colour it fades to
## where the park ends, and its noise (x the scale on lot points, y how far a cell's hash breaks the park's edge).
@export var park_lawn_div: int = 4
@export var park_lawn_b: Color = Color(0.10, 0.42, 0.08)
## Round 42: the least lawn share of a park lot's corners (1 = all lawn; the edge fade made grey diamonds).
@export var park_lawn_floor: float = 0.9
@export var park_edge: Color = Color(0.15, 0.16, 0.14)
## Round 43: the chunk ground under a lawn lot is sunk by how far its two-triangle surface rises over the lawn's terrain samples, plus this margin (BU), so the asphalt never pokes through as a grey diamond.
@export var park_ground_sink_margin: float = 0.02
## Round 43 switches (A/B captures: `--set=name=false`): the ground sink under lawn lots, and the dressing of the street lots under a raised deck.
@export var park_ground_sink_on: bool = true
@export var deck_street_dress_on: bool = true
## Art variant "traffic carries the corporation colour" (designer 2026-10-30; CityTrafficCorp): ON turns the saturated avenue strips off and gives every car its corporation (weighted like the buildings, seeded per car). Default ON in the port (designer ruling B-085, 2026-11-14).
@export var traffic_corp_colour_on: bool = true
## Headlight = the corp hue at value `traffic_head_value`; taillight = the same hue darker, at `traffic_tail_value` (both at `traffic_tail_saturation`), with `traffic_tail_gain` extra emission so it still glows; `traffic_corp_salt` seeds the per-car draw.
@export var traffic_head_value: float = 0.55
@export var traffic_tail_value: float = 0.38
@export var traffic_tail_gain: float = 1.45
@export var traffic_tail_saturation: float = 1.0
@export var traffic_corp_salt: int = 7331
## Glow (designer follow-up 2): a multiplier on every car light's emission (street and deck cars, avenue dashes; intensity, not size) and a soft halo quad under each avenue dash: its half width is the core's times `traffic_halo_width`, its strength `traffic_halo_gain` of the core's.
@export var traffic_glow_gain: float = 2.6
@export var traffic_halo_width: float = 1.6
@export var traffic_halo_gain: float = 0.12
## Roads carry no colour but the car lights: the lane glow strips of the street lots become this neutral (a dim white-grey, brightness `traffic_lane_neutral_gain`), and the road glow / highway rail colours their own luminance in grey times `traffic_road_neutral_gain`.
@export var traffic_lane_neutral: Color = Color(0.80, 0.82, 0.90)
@export var traffic_lane_neutral_gain: float = 0.45
@export var traffic_road_neutral_gain: float = 0.8
## Speeds: a street car runs `traffic_street_speed` x the base street speed (lot size over 2.4 s per lot; 14 = 10x the 1.4 of round 2); a deck car `traffic_deck_speed_mult` x the street car's.
@export var traffic_street_speed: float = 14.0
@export var traffic_deck_speed_mult: float = 3.5
## Random traffic (CityTrafficGen), x street, y deck: the gap between two cars of a lane is the minimum gap plus an exponential of the mean gap / density (BU); `traffic_platoon_share` of the gaps are tight (min to 2 x min) so cars bunch;
## a share of the streets are quiet; the other densities lie in `traffic_density_range`; each lane's speed varies by +/- `traffic_speed_var`; `traffic_lane_spread` is the lateral spread of a street's two lanes (BU).
@export var traffic_gap_mean: Vector2 = Vector2(9.0, 16.0)
@export var traffic_min_gap: Vector2 = Vector2(3.0, 6.0)
@export var traffic_platoon_share: float = 0.45
@export var traffic_quiet_share: float = 0.2
@export var traffic_quiet_density: float = 0.12
@export var traffic_density_range: Vector2 = Vector2(0.5, 1.6)
@export var traffic_speed_var: float = 0.25
@export var traffic_lane_spread: float = 0.45
## The light-streak swap: above `traffic_streak_px_per_s` (screen px per second) a car turns into a streak (head colour at the front fading into the tail colour), fully at that times `traffic_streak_blend`; the streak
## is `traffic_streak_time` seconds of travel long (but at least the car's `street_streak`); below the swap the streak is a faint trail of `traffic_streak_base_alpha`.
@export var traffic_streak_px_per_s: float = 200.0
@export var traffic_streak_blend: float = 1.5
@export var traffic_streak_time: float = 0.10
@export var traffic_streak_base_alpha: float = 0.35
@export var park_lawn_noise: Vector2 = Vector2(1.0, 0.45)
@export var park_tree_share: float = 0.55
@export var park_clumps: int = 2
@export var park_trees: Vector2i = Vector2i(3, 5)
@export var park_clump_spread: float = 0.67
@export var park_tree_r: Vector2 = Vector2(0.63, 1.32)
@export var park_tree_w: float = 1.6
@export var park_tree_h: float = 2.1
@export var park_tree_colors: Array[Color] = [Color(0.12, 0.22, 0.07), Color(0.16, 0.26, 0.09), Color(0.10, 0.18, 0.08),
	Color(0.20, 0.27, 0.10)]
@export var terrain_ground_mix: float = 0.0

@export_group("Streets")
## Lane glow strip (unified40 GLANE): base glow, traffic gain, stroke count.
@export var lane_glow_base: float = 0.10
@export var lane_glow_traffic: float = 0.16
@export var lane_stroke_bu: float = 0.18
@export var lane_bed_px: float = 38.0

@export_group("Post (post40.MODE night)")
@export var ink: Color = Color(0.05, 0.04, 0.09)
@export var ink_normal_edge: float = 0.42
@export var ink_depth_edge: float = 1.2
@export var ink_alpha_near: float = 0.85
@export var ink_alpha_far: float = 0.6
@export var ink_wobble_px: float = 1.4
## Edge sample radius (px at 1080p): lines come out about twice as wide.
@export var ink_width_px: float = 1.0
## Share of rain columns carrying a drop.
@export var rain_density: float = 0.06
@export var haze: Color = Color(0.08, 0.06, 0.16)
@export var haze_k: float = 0.34
@export var bloom: float = 0.75
## Godot has no emission-only buffer: the frame's bright part (display value over
## glow_threshold) stands in for post40's glow pass; glow_mip is the screen mip of post40's
## 8 px blur at 2880 (the 30 / 90 px blurs are 2 and 3.6 mips further).
@export var glow_threshold: float = 0.62
@export var glow_mip: float = 1.3
@export var spill: float = 0.5
@export var grime: float = 0.15
@export var fog: Color = Color(0.20, 0.17, 0.33)
@export var fog_amount: float = 0.22
@export var rain: Color = Color(0.75, 0.82, 1.0)
@export var rain_alpha: float = 0.11
@export var grade: Color = Color(0.94, 0.92, 1.04)

@export_group("Traffic (bible §4.2 sky lanes v4)")
## Lane colours (pink, cyan, amber, violet, mint, orange).
@export var lane_colors: Array[Color] = [Color(1.0, 0.27, 0.75), Color(0.31, 0.86, 1.0), Color(1.0, 0.77, 0.24),
	Color(0.67, 0.47, 1.0), Color(0.35, 1.0, 0.78), Color(1.0, 0.47, 0.24)]
## Sky lanes run over the district's busiest avenues (the game's street lines, busiest
## first, ties by line): one lane per height, two directions each (BU above the street).
@export var sky_lane_heights: Array[float] = [22.0, 34.0, 52.0, 28.0, 44.0, 40.0]
## Sideways offset of the two directions (BU).
@export var sky_lane_side: float = 0.9
## Car gap (BU), gaps travelled per loop, loop seconds, skip share, car length range (BU).
@export var car_gap: float = 14.0
@export var car_speed_gaps: float = 4.0
@export var car_loop_s: float = 3.84
@export var car_skip: float = 0.22
@export var car_length: Vector2 = Vector2(8.0, 14.0)
## Street cars on busy streets: share base + traffic gain.
@export var street_car_base: float = 0.08
@export var street_car_traffic: float = 0.25
## Medium-LOD box alpha.
@export var car_box_alpha: float = 0.65


@export_group("Whole city (ART-5 5a)")
## The whole city the model is built for (lots): every territory, HQ and the Sprawl round
## them (bible §4.1: ~14 100 extrusions).
@export var city_rect: Rect2i = Rect2i(-80, -80, 165, 165)
## Chunk size (lots): one MultiMesh per building family per chunk, so frustum culling
## drops what the camera does not see.
@export var chunk_lots: int = 4
## CITY-A2 step 2: fixed-point steps a screen pick takes to land on the terrain (CityModel.ground_point).
@export var ground_pick_steps: int = 3
## CITY-A2 step 2: the network decal's lift (BU) over the terrain (its grid is flat between lot points: the lift keeps it
## over the ground's bends).
@export var net_terrain_lift_bu: float = 0.15
## Building LOD by camera ortho (bible §6.1, never distance): LOD0 (full facet grid) at or
## below lod0_below, LOD2 (plain extrusion) above lod2_above, LOD1 between; the swap keeps
## lod_hysteresis.
@export var lod0_below: float = 2424.0
@export var lod2_above: float = 4605.0
## Facet rows per LOD (share of the height class's rows; 0 = one row) and wall columns.
@export var lod_rows_share: Array[float] = [1.0, 0.5, 0.0]
@export var lod_cols: Array[int] = [4, 2, 1]

@export_group("Far LOD (M14 perf slice)")
## M14 perf slice (art director's approach): a view may name a keep rect (world X/Z) where the
## city stays at full quality (the HQ idle: the network rect and its vignette; a fight's
## close-up: the subject block and its neighbours). Buildings whose footprint (grown by their
## lean on screen) misses it use building LOD `far_lod_level` at least, cast no shadow unless
## `far_lod_shadows`, and carry no roof props. Off when `far_lod_on` is false.
@export var far_lod_on: bool = true
@export var far_lod_level: int = 2
@export var far_lod_shadows: bool = false
## The keep rect is snapped outward to this grid (BU), so a camera pan (which unprojects the same
## world rect with float noise) never moves a building across the line: no popping at rest.
@export var far_lod_snap_bu: float = 97.0
## HQ idle: the keep rect is the network rect grown by the vignette's margin + feather
## (UiScrimLook.map_dim_margin_px / map_dim_feather_px) and this pad (px at the scrim's
## reference height), so the LOD line lies in the fully dimmed city.
@export var far_lod_pad_px: float = 40.0
## HQ idle: the ink edge pass runs only inside the keep rect's screen box (when
## `far_lod_skip_ink`); it fades out over this share of the view's height past the box.
@export var far_lod_skip_ink: bool = true
@export var far_ink_feather_share: float = 0.03
## A fight's close-up: full quality within this many BU of the subject block (its neighbours).
@export var backdrop_far_lod_reach_bu: float = 545.0

@export_group("Zoom and pan (ART-5 5a)")
## The City Grid's own zoom (bible §4.1: ortho ~440) and the continuous zoom's range.
@export var grid_ortho: float = 2666.0
@export var zoom_ortho_min: float = 364.0
@export var zoom_ortho_max: float = 8483.0
## Ortho factor per wheel notch / zoom key press (log-linear: equal steps in log ortho).
@export var zoom_step: float = 1.18
## Pan speed of the keys / stick (screen widths per second).
@export var pan_screens_s: float = 0.6
## View bands the views live in (ortho): the netrun transit below band_netrun_below, the
## raid between it and the see-through band's top, the City Grid above.
@export var band_netrun_below: float = 1212.0
## Minimap: its size (px at text scale 1), the share of the city it shows, the view box
## and marker colours come from the palette.
@export var minimap_size: Vector2 = Vector2(232, 148)

@export_group("Network decal (bible §6.1; ART-5 5a)")
## Nodes and link points the decal's buffers hold (data texture rows).
@export var net_nodes_max: int = 64
@export var net_points_max: int = 1024
## City-zoom trace: core width and halo (screen px), node disc and tier ring radius (px).
@export var net_trace_px: float = 3.0
@export var net_halo_px: float = 12.0
@export var net_node_px: float = 13.0
@export var net_ring_px: float = 3.0
## Management zooms: the 3-trace bus spacing (px) and the packets' speed (BU / s) and gap.
@export var net_bus_gap_px: float = 4.0
## B1a b: how far past a trace's core or a node's disc (px, its dark keyline) the UI scrim keeps
## the network at full strength (UiScrimPools keep).
@export var net_keep_edge_px: float = 2.0
@export var net_packet_speed: float = 24.0
@export var net_packet_gap: float = 30.0
## Dash length / gap (BU) of border and not-yet links.
@export var net_dash_bu: Vector2 = Vector2(4.0, 3.0)
## Strengths: the ground decal, the halo, and the x-ray pass through buildings at the City
## Grid zoom (solid at city lod).
@export var net_gain: float = 1.6
@export var net_halo: float = 0.25
@export var net_xray: float = 0.85

@export_group("City integration (ART-5 5e)")
## The Site layout's spread round each corporation's Grid origin (CityLayout.site_points):
## 1 = 5a's +/-7.5 x 5 lots; 2 frames the Grid at ortho ~440 as round 39 (presentation only).
@export var site_spread: float = 2.0
## The heading (degrees, lot space) each corporation's Site layout is turned round its HQ so
## the spread layout stays in its own territory (0 = 5a's: the boss end to the Grid's right).
@export var site_aim_deg: Dictionary = {}
## Corporations whose Site layout is mirrored across its run axis (true), for the same reason.
@export var site_mirror: Dictionary = {}
## The Site that stands in 5b's `<corp>_site.glb` per corporation (content id), until the
## designer names them (DECISIONS "ART-5 5e", open question).
@export var site_landmarks: Dictionary = {&"solace": &"t1_c", &"halcyon": &"lose_the_case_file", &"orbital": &"o1_d"}
## NA-02 ruling O7: a Site whose lot holds no building takes the nearest building within
## this many lots (Chebyshev) in the netrun-art contract; past it the export fails.
@export var art_site_bid_reach_lots: int = 4
## PG4s (designer 2026-11-18): corporation id -> true while that corporation's HQ fight and design are stubbed. Every corp is stubbed,
## Solace included; its HQ gets the first dedicated HQ pass, the others later. While the flag is on, the street-route checks skip the
## links that end on the corporation's HQ approach (the boss site and the sites of tier `hq_stub_min_tier` or above) and count them as a
## stub (`CityGenFixture.hq_stub_links`); the HQ fight itself runs as it did (no content added, none deleted).
@export var hq_stub: Dictionary = {&"halcyon": true, &"meridian": true, &"orbital": true, &"solace": true}
@export var hq_stub_reason: String = "All corp HQ fights and designs stubbed; Solace is the only playable campaign and gets the first dedicated HQ design pass, the others later (designer 2026-11-18)."
@export var hq_stub_min_tier: int = 3
## NA-11: the layout rules (frontage floors, border street width, street r2 height passes) shape the full city at build time.
@export var layout_rules_on: bool = true
## Roof props (the concept's AC units, water tanks, antennas, roof billboards; bible 4.1:
## from raid zoom): shown at and below this ortho.
@export var roof_props_below: float = 420.0
## Where the roof props stand (unified40.py's own rules, round 40): flat roofs only (top
## scale at least this), both footprint sides over this (BU); AC units 0..roof_ac_max per
## roof; a water tank on this share; an antenna on roofs over this top (BU) at this share;
## a holo billboard on roofs over this top at this share.
@export var roof_prop_min_top_scale: float = 0.99
@export var roof_prop_min_side: float = 2.0
@export var roof_ac_max: int = 2
@export var roof_tank_share: float = 0.18
@export var roof_antenna_above: float = 22.0
@export var roof_antenna_share: float = 0.45
@export var roof_billboard_above: float = 14.0
@export var roof_billboard_share: float = 0.16

@export_group("Map mode (S-MAPVIEW: the city as a map in raid and netrun views)")
## Designer ruling 2026-10-05: on a raid view and a netrun route the city and its buildings are
## slightly greyed out and lowered in opacity so the nodes and links pop (round 40
## raid_view_v3, round 37 city_default). On while the host holds the RAID or NETRUN band
## (CityView3D.map_band); off everywhere else. The night look stays underneath.
@export var map_mode_on: bool = true
## The share of its colour the city keeps (display values; 1 = unchanged, 0 = grey).
@export var map_saturation: float = 0.7
## The city's contrast round `map_mid` (display values; 1 = unchanged).
@export var map_contrast: float = 0.8
## The display value the contrast pivots round (the night city's mid-tone).
@export var map_mid: float = 0.22
## The share of the post's bloom (the neon glow) the map keeps.
@export var map_bloom: float = 0.45
## The veil over the whole city, its ambient motion included (sky lanes, searchlights, holo
## signs, pools: they draw after the post), before the network and the map's marks: the
## city shows through at 1 - `map_veil_alpha` (its opacity lowered toward the night sky).
@export var map_veil: Color = Color(0.09, 0.07, 0.15)
@export var map_veil_alpha: float = 0.22
## The network decal's glow halo kept on the map (its traces, discs and rings stay full: the
## concept's thin cable links; GRID-01's veil under the network read as part of the mess).
@export var map_net_halo: float = 0.35
## B3 (review D14, round 44 `route_page.png`, bible 4.6): the netrun route's map mode keeps the
## city's hue: its own saturation and contrast (display values) and no veil; the darkening and
## see-through come from the translucency rule (bible 4.1: `see_through_*`). The raid view
## keeps `map_saturation`, `map_contrast` and the veil (round 40 raid_view_v3).
## B3 (review D5): on the map views a node's decal glow disc (the lime "spray" pools under the
## owned nodes) gives way to a thin halo ring round its socket or marker: width (px) and alpha.
@export var map_node_halo_px: float = 2.0
@export var map_node_halo_alpha: float = 0.35
@export var netrun_map_saturation: float = 0.85
@export var netrun_map_contrast: float = 1.0
@export var netrun_map_veil: bool = false
## B3 b (art director, round 44 `route_page.png`): the route page's camera frames the walked
## path, the current options and one layer ahead between these orthos (the TARGET need not be in
## frame: off frame it gets the red pencil edge arrow).
@export var route_ortho_near: float = 788.0
@export var route_ortho_far: float = 1151.0
## NA-26: unused since the 2D route page retired (kept so city_config.tres loads). A netrun route along its link: a layer's nodes side by side across the
## link this far apart (lots), and the shortest link the route is laid on (lots; a shorter one
## reaches back along its heading from the target).
@export var route_link_lateral: float = 2.0
@export var route_link_min_lots: float = 6.0

@export_group("HQ run page (parity S-HQRUN: the round 43 compound views)")
## Per-corporation framing of the HQ run's page over the compound manifest's reference camera
## (HqCompoundStage.run_camera; the combat backdrop's canyon keeps the manifest's own). Keys are
## corporation ids. The reference ortho times `hq_run_ortho_scale_by_corp` (the concept's
## distance), the reference target moved by `hq_run_target_by_corp` (compound frame, BU), and
## the pitch / yaw replaced by `hq_run_pitch_by_corp` / `hq_run_yaw_by_corp` (degrees). B4 (review
## D18): the orthographic pages take their width from `hq_run_landmark_share` (the S-HQRUN scales
## Halcyon 1.4, Meridian 1.15, Orbital 1.15 went); the DISPATCH canyon keeps round 34 / 43's
## raking telephoto down the street (CAM27) in the solid city look (HqRunView: GRID band), where
## its facades show their blade signs (0.45 of the width was tried: the run no longer fits).
## S9c (designer 2026-11-21, "Solace HQ building is too small, increase at least 100 percent"): per corporation, the uniform
## linear scale of its HQ landmark and compound (glb, slots, entry, central server, footprint, crown holo). Absent = 1.0.
@export var hq_scale_by_corp: Dictionary = {&"solace": 4.0}
@export var hq_run_ortho_scale_by_corp: Dictionary = {&"rebel_cell": 0.6}
@export var hq_run_target_by_corp: Dictionary = {&"rebel_cell": Vector3(10.0, -2.0, 0.0)}
@export var hq_run_pitch_by_corp: Dictionary = {&"rebel_cell": 19.0}
@export var hq_run_yaw_by_corp: Dictionary = {}
## A perspective view's horizontal field of view (degrees; absent = the orthographic iso
## camera). The DISPATCH canyon is round 34's elevated telephoto down the street (hq34.py
## CAM27: a 54 mm lens, 36.9 degrees, about 19 degrees down), the concept of
## dispatch_idea_1_sync_strike.
@export var hq_run_fov_by_corp: Dictionary = {&"rebel_cell": 36.9}
## B4 (review D18): an orthographic page frames its compound so the landmark stands this share
## of the frame's height (55 to 65 %; the per-corp ortho scales above then only apply to a
## perspective page), and a wide, low compound at most this share of the frame's width.
@export var hq_run_landmark_share: float = 0.6
@export var hq_run_landmark_width_max: float = 0.9
## A page whose run does not fit steps back by this factor of its width at a time.
@export var hq_run_fit_step: float = 1.05
## A page whose run does not fit first aims at the run's middle, up to this many passes (a
## perspective view's projection is not linear, so one pass can fall short).
@export var hq_run_fit_pans: int = 3
## A perspective page steps back at most this times its width (further back the canyon's far
## rows crowd into the core: the run keeps its top in view instead).
@export var hq_run_fit_share_perspective: float = 1.25
## A pan that keeps the run's top in aims this far (px) inside the free part (a perspective
## pan is not exact).
@export var hq_run_fit_slack_px: float = 4.0

@export_group("A2 features (CITY-A2 step 2: roads by class, rails, walls, port)")
## CityA2Features: A2's roads as decks over the ground by class (art-pass city_preset A2: lift BU, a Vector2 alternates
## between its two values road by road; `a2_road_lift_ids` overrides one road (the outer ring); deck width BU by class,
## exaggerated to read, else the A2 width but at least `a2_road_min_half_bu` half wide), a glow line down each in its class
## colour (the lane material); decks from `a2_deck_skirt_from` BU get side faces to the ground, from `a2_pillar_from` BU
## pillars instead (`a2_pillar_bu` square, every `a2_pillar_every_bu` along).
@export var a2_road_lift: Dictionary = {&"ring": 12.0, &"motorway": Vector2(22.0, 26.0), &"truck": 16.0, &"arterial": 0.06,
	&"collector": 0.05}
@export var a2_road_lift_ids: Dictionary = {&"road_001": 10.0}
@export var a2_road_width: Dictionary = {&"ring": 6.4, &"motorway": 5.4, &"truck": 4.6}
@export var a2_road_width_ids: Dictionary = {&"road_001": 5.6}
@export var a2_pillar_from: float = 3.0
## G1 round 10: interchange ramps where two elevated highways meet (CityInterchangeKit): on, the join distance from the crossing (BU), the smallest sine of the crossing angle, the snap distance (m) for a road
## that ends just short of another (a T), the ramp deck's half width, its edge thickness (BU) and edge shade, the pillar spacing (BU).
@export var interchange_on: bool = true
## G1 round 10: traffic dashes on the elevated highways and their ramps: on, dash and gap length (BU), lane offset (share of the deck half width), dash width (share), tail-light and headlight colours.
@export var traffic_on: bool = true
@export var traffic_dash_bu: float = 2.2
@export var traffic_gap_bu: float = 0.0
@export var traffic_lane_share: float = 0.45
@export var traffic_dash_width_share: float = 0.34
@export var traffic_tail: Color = Color(2.2, 0.28, 0.1)
@export var traffic_head: Color = Color(2.2, 2.1, 1.9)
## G1 round 27 (designer rulings 9 / 10): city colour per CORPORATION (CityCorpColor). On; the corporations in colour order (kind = index + 1) and their light colours (ART_BIBLE 2.4 primaries: Solace lime, Halcyon violet, Meridian orange,
## Orbital ice, Aurelian verdigris); the base weights (uniform, Solace leads in this case study), the HQ boost (weight x (1 + boost x exp(-lots / falloff))), the most one corporation may take at any spot, the share of signs in the
## corporation's complementary sign colour and those colours. Bodies: a dark value range (x = darkest, y = lightest, per-building hash) tinted toward the light colour by `corp_body_tint`; windows: the lit share range and gain.
@export var corp_color_on: bool = true
@export var corp_order: Array[StringName] = [&"solace", &"halcyon", &"meridian", &"orbital", &"aurelian"]
@export var corp_colors: Dictionary = {&"solace": Color(0.588, 1.0, 0.275), &"halcyon": Color(0.69, 0.43, 1.0), &"meridian": Color(1.0, 0.55, 0.10), &"orbital": Color(0.80, 0.94, 1.0), &"aurelian": Color(0.16, 0.86, 0.65)}
@export var corp_base_weight: Dictionary = {&"solace": 1.6}
@export var corp_hq_boost: float = 3.0
@export var corp_hq_falloff_lots: float = 28.0
@export var corp_max_share: float = 0.65
@export var corp_sign_complement: float = 0.25
@export var corp_complement: Dictionary = {&"solace": Color(0.20, 0.85, 1.0), &"halcyon": Color(0.95, 1.0, 0.30), &"meridian": Color(0.25, 0.60, 1.0), &"orbital": Color(1.0, 0.62, 0.20), &"aurelian": Color(1.0, 0.85, 0.30)}
@export var corp_body_tint: float = 0.38
@export var corp_body_value: Vector2 = Vector2(0.10, 0.75)
@export var corp_window_gain: float = 0.3
@export var corp_window_lit: Vector2 = Vector2(0.4, 1.0)
## The corporation neon outlines: the share of buildings with vertical neon on their corner edges, the share with a roof-top outline, the edge width (BU) and emission.
@export var corp_neon_share: float = 0.3
## City HOUSE 1 (art 2026-11-20): no roof-top outline (was 0.85, the corp-colour rim round nearly every corp roof the
## HOUSE panel reads as glowing roof outlines); the vertical corner neon (`corp_neon_share`) stays.
@export var corp_neon_roof_share: float = 0.0
@export var corp_neon_bu: float = 0.22
@export var corp_neon_emit: float = 1.0
## G1 round 28 (designer: the city returns to the round-6 look): on; the grade level the raid city's post runs at (0 = the cel + ink post, no realism grade); sparse small square windows (pitch, pane size, lit share, gain); the facet tone jitter range;
## the ink's base width (px at the plan zoom, scaled up as the camera zooms in); the concrete families (mauve, teal, slate, dusty rose) and their value range; the antenna-mast share and height range (BU).
@export var r6_look: bool = true
## Round 29: the r6 post (saturation, contrast, haze, fog, ink alpha / depth threshold / wobble) and the ground multiplier (near-black navy streets and lots).
@export var r6_saturation: float = 1.3
@export var r6_contrast: float = 1.15
@export var r6_haze_k: float = 0.06
@export var r6_fog: float = 0.04
@export var r6_ink_alpha: float = 0.8
@export var r6_ink_depth: float = 3.0
@export var r6_ink_wobble: float = 0.7
@export var r6_ground_mul: Color = Color(0.9, 1.0, 0.85)
## Round 30: the open sea plane / void under the bay (deep water, not the land multiplier).
## Round 31: the seabed blue (display colour after the ground multiplier), the height under which the land blends to it and the blend span (BU).
@export var r6_seabed_on: bool = true
@export var r6_land_mul: Color = Color(1.0, 1.0, 1.0)
## Round 34: the bay (the OuterLand expanse as water): on, the open-water colour (the river's blue, a little deeper), the variation (x low-frequency, y ripple).
@export var r6_bay_on: bool = true
@export var r6_bay: Color = Color(0.07, 0.19, 0.47)
@export var r6_bay_var: Vector2 = Vector2(0.22, 0.05)
## CY8 (CEN3: the hills read as lit lavender): the ground above world y x..y (BU, smoothstep) is the hills past the city, drawn as dark cool rock (its albedo times `r6_hills_mul`) with ridge relief (`r6_hills_relief` x = normal bend, y = albedo swing, z = BU a blob).
@export var r6_hills_from: Vector2 = Vector2(12.0, 60.0)
@export var r6_hills_mul: Color = Color(0.28, 0.32, 0.42)
@export var r6_hills_relief: Vector3 = Vector3(1.3, 0.8, 26.0)
@export var r6_seabed: Color = Color(0.05, 0.22, 0.55)
@export var r6_seabed_from: float = 0.4
@export var r6_seabed_span: float = 1.2
@export var r6_ground_ramp: Array[Color] = [Color(0.14, 0.15, 0.13), Color(0.22, 0.24, 0.21), Color(0.34, 0.36, 0.32)]
@export var r6_sea_mul: Color = Color(0.09, 0.30, 0.80)
@export var r6_bloom: float = 0.3
@export var r6_ramp: Array[Color] = [Color(0.16, 0.16, 0.34), Color(0.42, 0.40, 0.60), Color(0.80, 0.76, 0.92)]
@export var r6_grade_level: int = 0
@export var r6_window_pitch: Vector2 = Vector2(3.0, 3.6)
@export var r6_window_size: Vector2 = Vector2(1.1, 0.95)
@export var r6_window_share: float = 0.3
@export var r6_window_gain: float = 3.0
@export var r6_tone: Vector2 = Vector2(0.72, 1.22)
@export var r6_ink_width: float = 0.8
@export var r6_families: PackedColorArray = PackedColorArray([Color(0.50, 0.34, 0.62), Color(0.14, 0.56, 0.52), Color(0.22, 0.34, 0.72), Color(0.62, 0.38, 0.42), Color(0.20, 0.55, 0.40)])
@export var r6_value: Vector2 = Vector2(0.6, 1.0)
@export var r6_mast_share: float = 0.4
@export var r6_mast_h: Vector2 = Vector2(3.0, 9.0)
## A-213 (2026-11-20): mast pole half width, tip bar half length and tip bar height (BU). The tip is a flat bar much wider than tall and wider than the pole, never a diamond (which read as a head on a body).
@export var r6_mast_pole_w: float = 0.08
@export var r6_mast_tip_half: float = 0.55
@export var r6_mast_tip_h: float = 0.18
@export var r6_avenue_strength: float = 1.0
@export var r6_avenue_half_lots: float = 0.4
@export var r6_avenue_core_half_lots: float = 0.17
@export var r6_avenue_core_cap: float = 1.05
## Round 36: pieces per lot along an avenue (the band follows the ground) and its lift over the highest ground under it (BU).
@export var r6_avenue_sub: int = 4
## Round 42: a street lot with traffic of at least this share of the busiest is an arterial: its avenue strip needs no buildings beside it and bridges open stretches (water, parks and highway zones still stop it).
@export var r6_arterial_frac: float = 0.6
@export var r6_avenue_lift: float = 0.3
@export var r6_avenue_palette: Array[Color] = [Color(0.05, 1.0, 0.25), Color(0.0, 0.8, 1.0), Color(0.30, 0.22, 1.0), Color(1.0, 0.6, 0.0)]
@export var r6_avenue_core_gain: float = 1.0
@export var r6_avenue_halo_gain: float = 0.6
## G1 round 19 (ART CALL 18): the lit highway. Lane offset (share of the deck half width), the two stripe offsets per direction (x lane), stripe half width (share of the half width), tail-light and headlight colours (HDR),
## the lit deck edge (half width BU, colour by class, gain), and the additive glow beside the deck (width BU, colour, gain).
@export var hwy_lane_share: float = 0.5
@export var hwy_stripe_offsets: Vector2 = Vector2(0.75, 1.4)
@export var hwy_stripe_half_share: float = 0.1
@export var hwy_tail: Color = Color(6.0, 0.10, 0.04)
## Round 27: one car's streak length (BU, min / max) and the gap to the next car on its lane (BU), and whether the highway decks draw their tunnel stretches (the designer sees a tunnel stretch as a random break).
@export var hwy_car_len: Vector2 = Vector2(1.4, 3.0)
@export var hwy_car_gap: Vector2 = Vector2(2.5, 11.0)
## Round 28: the colour rail along each deck edge (half width BU, gain, the colours a highway picks from).
@export var hwy_rail_half_bu: float = 0.28
@export var hwy_rail_gain: float = 1.0
@export var hwy_rail_colors: PackedColorArray = PackedColorArray([Color(0.25, 0.95, 0.55), Color(0.2, 0.75, 1.0), Color(1.0, 0.62, 0.15), Color(0.65, 0.4, 1.0)])
@export var a2_highway_tunnels_drawn: bool = true
## Round 27: a highway whose end segment crosses another highway within this many BU of its end is cut at the crossing (it overhung the interchange).
@export var a2_trim_overhang: bool = true
@export var a2_overhang_max_bu: float = 40.0
@export var hwy_head: Color = Color(5.0, 4.8, 4.4)
@export var hwy_edge_half_bu: float = 0.14
@export var hwy_edge: Dictionary = {&"ring": Color(2.4, 1.1, 0.25), &"motorway": Color(2.4, 0.38, 0.15), &"truck": Color(2.2, 1.0, 0.3)}
@export var hwy_edge_gain: float = 0.0
@export var interchange_reach_bu: float = 30.0
@export var interchange_min_sin: float = 0.42
@export var interchange_snap_m: float = 160.0
@export var interchange_half_bu: float = 1.0
@export var interchange_thick_bu: float = 0.5
@export var interchange_edge_shade: float = 0.7
@export var interchange_pillar_every_bu: float = 12.0
@export var a2_pillar_bu: float = 1.2
@export var a2_pillar_every_bu: float = 18.0
@export var a2_road_glow: Dictionary = {&"ring": Color(0, 0, 0), &"motorway": Color(0, 0, 0),
	&"truck": Color(0, 0, 0), &"arterial": Color(0.55, 0.45, 0.40), &"collector": Color(0.40, 0.36, 0.34)}
## LOOK L5 (whole-city plate parity): the deck colour by road class (the plate's light concrete ring and motorways); others
## keep `street`.
@export var a2_deck_color: Dictionary = {&"ring": Color(0.16, 0.15, 0.16), &"motorway": Color(0.14, 0.135, 0.15), &"truck": Color(0.12, 0.115, 0.13)}
@export var a2_road_glow_share: float = 0.5
@export var a2_road_min_half_bu: float = 0.6
@export var a2_deck_skirt_from: float = 0.3
## Rails by kind (lift BU, glow colour), at least `a2_rail_min_half_bu` half wide; their colour; tunnels are not drawn.
@export var a2_rail_lift: Dictionary = {&"freight": 5.0, &"commuter": 9.0, &"metro": 14.0}
@export var a2_rail_glow: Dictionary = {&"freight": Color(0.2, 0.6, 0.8), &"commuter": Color(0.15, 0.75, 1.0), &"metro": Color(0.2, 0.9, 1.0)}
@export var a2_rail_min_half_bu: float = 0.4
@export var a2_rail_color: Color = Color(0.04, 0.045, 0.06)
## Station boxes by kind (x along, y across, z high; BU), standing at the lift of their kind's line (`a2_station_line`).
@export var a2_station_line: Dictionary = {&"rail": &"commuter", &"metro": &"metro", &"hub": &"commuter", &"freight": &"freight"}
@export var a2_station_box: Dictionary = {&"rail": Vector3(3.0, 1.5, 1.2), &"metro": Vector3(2.0, 1.2, 1.4),
	&"hub": Vector3(5.0, 3.0, 2.5), &"freight": Vector3(4.0, 2.0, 1.0)}
## Corporate walls (height, half thickness BU, their colour), open `a2_gate_gap_m` metres round each gate; checkpoint
## boxes on the gates; undercity entrance boxes; a road or rail point within `a2_tunnel_tol_m` metres of a tunnel is
## underground.
@export var a2_wall_h_bu: float = 6.0
@export var a2_wall_half_bu: float = 1.4
@export var a2_wall_color: Color = Color(0.05, 0.055, 0.075)
## G1 round 15: the corporate district walls are not drawn (a lit brown arc through the core at the plan camera; the walls are plan flavour, not part of the raid view).
@export var a2_walls_draw: bool = true
## Round 35: a wall route draws as an elevated highway at this lift (BU) (the Solace ring is not drawn at all).
@export var a2_wall_hwy_lift: float = 19.0
## Round 17: the plan's elevated rails and their stations are not drawn: they cut through building lots at the plan camera (a thin grey pole on pillars). Build spec: re-route or lower them clear of buildings.
@export var a2_rails_draw: bool = false
## Round 18: the rail deck's cyan underglow half width (BU) and gain; lit station platforms (colour, gain).
@export var a2_rail_under_half_bu: float = 1.1
@export var a2_rail_under_gain: float = 1.3
@export var a2_station_light: Color = Color(0.3, 0.9, 1.0)
@export var roof_trim_tint: float = 0.65
## The wall's top light strip colours (red / cyan, by wall), its gain, and the gate lights' colour and size (BU).
@export var a2_wall_strip_red: Color = Color(1.0, 0.12, 0.2)
@export var a2_wall_strip_cyan: Color = Color(0.1, 0.85, 1.0)
@export var a2_wall_strip_gain: float = 2.4
@export var a2_gate_light: Color = Color(0.3, 1.0, 1.0)
@export var a2_gate_light_bu: float = 4.0
## The wall's light strip half width (BU) and the dim glow band beside it.
@export var a2_wall_strip_half_bu: float = 0.7
@export var a2_wall_glow_half_bu: float = 1.6
@export var a2_gate_gap_m: float = 160.0
@export var a2_checkpoint_box: Vector3 = Vector3(2.0, 2.0, 2.2)
@export var a2_entrance_box: Vector3 = Vector3(1.0, 1.0, 0.6)
@export var a2_tunnel_tol_m: float = 5.0
## The port's terminal slab and piers (lift BU over the ground / sea level); the drowned quarter's water sheet (lift BU).
@export var a2_port_lift_bu: float = 0.25
@export var a2_pier_lift_bu: float = 0.35
@export var a2_drowned_lift_bu: float = 0.2

@export_group("Water")
## NA-12 r2 (art-pass item 17): a generated city's sea (CityWater; the fixed city has none). The sea's deep and
## near-shore tones by night and by day (night_share blends them), the void past the city (darker than the sea),
## the ripple (world BU per cell, speed, brightness swing), the shore-light reflections (reach into the sea in lots,
## gain, streak width along the shore in lots, their colours), the netrun look's gain (look_blend 1), and how far the
## sea runs past the city rect (lots).
@export var water_deep_night: Color = Color(0.02, 0.13, 0.42)
@export var water_deep_day: Color = Color(0.03, 0.15, 0.42)
@export var water_shore_night: Color = Color(0.05, 0.30, 0.62)
@export var water_shore_day: Color = Color(0.12, 0.42, 0.66)
@export var water_void_night: Color = Color(0.02, 0.09, 0.32)
@export var water_void_day: Color = Color(0.035, 0.05, 0.07)
@export var water_ripple_bu: float = 55.0
@export var water_ripple_speed: float = 0.12
@export var water_ripple_gain: float = 0.35
@export var water_reflect_reach_lots: float = 4.0
@export var water_reflect_gain: float = 5.0
## NA-12 r3: a shore light's reflection is a soft smear hanging straight down the screen under it (width BU), fading
## within `water_reflect_reach_lots`; `water_reflect_share` of the shore edges carry a light.
@export var water_smear_w_bu: float = 3.5
@export var water_reflect_share: float = 0.8
## NA-12 r3: the sea's marbled caustic and foam (readable at whole-city zoom): cell size (BU), speed, gain, the
## caustic tones by night / day, the shallows' reach from the shore (lots) and the foam line's width (lots) and gain.
@export var water_caustic_bu: float = 606.0
@export var water_caustic_speed: float = 0.04
@export var water_caustic_gain: float = 0.25
@export var water_caustic_night: Color = Color(0.06, 0.3, 0.36)
@export var water_caustic_day: Color = Color(0.4, 0.7, 0.9)
@export var water_shallow_lots: float = 14.0
## LOOK L5 (A2 plate): the cap (lots) of the sea's distance-to-land field (UV.x past it is deep water; runs merge).
@export var sea_field_cap_lots: float = 60.0
## LOOK L5 (A2 plate): the bay islands (CityWater.islands_of): how many, the least lots to land, radius share of that and
## cap (lots), the spacing in radii, the crown height (BU) and the rim wobble.
@export var island_count: int = 2
## LOOK L5: light vegetation on the green land (CityVegetationKit, whole-city pose): a sample every `veg_step` lots, the
## kept share from meadow to forest, the least ground height (BU) and the steepest slope, the share of the city's bare lots
## with a tree, and the tree radius range (lots of BU; park_tree_w / park_tree_h shape them).
@export var veg_step: int = 2
@export var veg_density: Vector2 = Vector2(0.15, 0.6)
@export var veg_min_h: float = 0.4
@export var veg_max_slope: float = 0.25
@export var veg_bare_share: float = 0.8
@export var veg_r: Vector2 = Vector2(0.9, 1.8)
## Designer 2026-10-20 (the coast's dark tree dots): no tree within this many lots (Chebyshev) of a sea lot.
@export var veg_coast_clear: int = 3
## Designer 2026-10-20 (the stepped coast): weld the ground / land meshes' shared corners so slopes shade smooth.
@export var ground_smooth_normals: bool = true
## Designer 2026-10-20: the A2 road classes on raised decks, whose lots draw ground rather than a street square.
@export var ground_deck_classes: Array[StringName] = [&"ring", &"motorway", &"truck"]
@export var island_min_d: float = 10.0
@export var island_r_k: float = 0.25
@export var island_r_max: float = 8.0
@export var island_gap_k: float = 1.8
@export var island_h_bu: float = 5.0
@export var island_wobble: float = 0.35
## ... the aspect range (long / short axis) the islands draw from (1 = round).
@export var island_aspect: Vector2 = Vector2(1.7, 2.6)
## LOOK L5 (the designer's water ruling: real ground under the sea, one transparent water plane over it), ported from the
## Blender plate (city_world_a2.sea_depth / isl_bed, city_render.water_fade): the seabed (CitySeabedKit) is a grid every
## `seabed_step` lots, a `seabed_shelf_bu` shelf at the shore falling on a smoothstep over `seabed_reach` lots of the shore
## field to `seabed_max_bu`, broken by the terrain noise (`seabed_noise_k`); sand to rock over `seabed_tone` lots. Each island
## stands on a shoal `island_shoal_bu` deep out to `island_shoal_k` x its radius, falling `island_shoal_slope` BU per BU past it;
## its hill reaches `island_spread` x the radius.
@export var seabed_step: int = 2
@export var seabed_shelf_bu: float = 3.0
## Designer 2026-10-20: how far (BU) a dry seabed vertex sits under the ground, so the bed never shows through the shore.
@export var seabed_under_bu: float = 0.15
@export var seabed_max_bu: float = 170.0
@export var seabed_reach: Vector2 = Vector2(2.0, 30.0)
@export var seabed_noise_k: float = 0.15
@export var seabed_sand: Color = Color(0.34, 0.31, 0.24)
@export var seabed_deep: Color = Color(0.17, 0.19, 0.20)
@export var seabed_tone: Vector2 = Vector2(1.0, 13.0)
@export var island_shoal_bu: float = 7.0
@export var island_shoal_k: float = 1.3
@export var island_shoal_slope: float = 0.55
@export var island_spread: float = 1.6
## The seabed shader (city_seabed.gdshader): the plate's clear-water fade and caustics (Colors go in as vec3).
@export var seabed_water: Dictionary = {"sigma": Color(0.090, 0.034, 0.016), "inscatter": Color(0.003, 0.018, 0.055),
	"inscatter_gain": 2.0, "inscatter_day_gain": 5.0, "caustic_day_k": 0.25, "path_cap": 600.0, "caustic_k": 0.6, "caustic_scale": 0.05, "caustic_width": 0.22,
	"caustic_distort": 0.9, "caustic_floor": 0.12, "caustic_patch": 0.05, "caustic_patch_scale": 0.025,
	"caustic_depth_bu": 70.0, "caustic_col": Color(0.22, 0.72, 0.78), "caustic_speed": 0.02, "band_soft": 0.14,
	"land_night_lift": 0.45}
## The water plane (city_water_plane.gdshader) draws after the city post (-100), before the beams (10).
@export var water_plane_priority: int = -50
## The drowned quarter at the whole pose: water this deep over its ground in the plane's bake, and at least this far
## (lots) from the shore there, so the surf band stays on the sea's coast.
@export var whole_drowned_depth_bu: float = 3.0
@export var whole_drowned_shore_lots: float = 2.0
## Its shader parameters (Colors go in as vec3).
@export var water_plane: Dictionary = {"wave_k": 0.35, "wave_speed": 0.05, "ior": 1.33, "fresnel_boost": 0.2,
	"sky_horizon_day": Color(0.34, 0.46, 0.60), "sky_zenith_day": Color(0.10, 0.22, 0.42),
	"sky_horizon_night": Color(0.10, 0.08, 0.16), "sky_zenith_night": Color(0.01, 0.02, 0.05), "sun_col": Color(1.0, 0.92, 0.80),
	"glint_pow": 220.0, "glint_gain": 0.6, "deep_day": Color(0.0, 0.050, 0.170), "shallow_day": Color(0.05, 0.30, 0.38),
	"body_emit_day": Color(0.0, 0.01, 0.025), "body_alpha": 0.4, "body_alpha_shallow": 0.12, "shallow_lots": Vector2(0.5, 9.0),
	"night_body": Color(0.012, 0.035, 0.065), "night_alpha": 0.55, "marble_col": Color(0.09, 0.36, 0.40), "marble_scale": 0.05,
	"marble_width": 0.18, "marble_distort": 0.9, "marble_floor": 0.15, "marble_shore": 0.6, "caustic_depth": Vector2(4.0, 90.0), "caustic_deep_k": 0.12,
	"night_alpha_deep": 0.4, "marble_day_k": 0.45, "marble_col_day": Color(0.30, 0.62, 0.66), "coast_cut": Vector2(0.22, 0.42), "coast_blur_lots": 1.5,
	"beach_col": Color(0.80, 0.77, 0.66), "beach_band": Vector2(0.3, 0.62), "beach_k": Vector2(0.75, 0.45),
	"far_shore_lots": 60.0, "surf_lots": Vector2(0.45, 0.8), "surf_gain": 0.5, "surf_col": Color(0.85, 0.93, 1.0),
	"surf_period": 2.0}
## LOOK L5 (whole city, A2 plate): the outer land and A2 decks blend their toon bands over +/- this much N.L (city_ground
## band_soft), so the terrain relief reads as shading, not as hard dark blobs (the "giant shadow").
@export var outer_land_band_soft: float = 0.14
@export var water_foam_lots: float = 1.5
@export var water_foam_gain: float = 0.3
@export var water_reflect_colors: PackedColorArray = PackedColorArray([Color(1.0, 0.69, 0.0), Color(1.0, 0.24, 0.66),
	Color(0.36, 0.88, 1.0), Color(0.69, 0.3, 1.0)])
@export var water_look_gain: float = 1.6
@export var water_extend_lots: int = 110
## The sea wall along the shore: height above the water and depth below it (BU), its face colour, and its lit coping
## (strip height BU, emission colour).
@export var seawall_h: float = 2.4
@export var seawall_drop: float = 1.0
@export var seawall_color: Color = Color(0.16, 0.17, 0.2)
@export var seawall_light_h: float = 0.35
@export var seawall_light_color: Color = Color(1.0, 0.78, 0.45)
## G1 round 9: the river's quay. A river bank wall stands this high over the water (BU; the bay keeps `seawall_h`), so the surface lies just under the street, the bridge decks
## ride at the same level (plus `river_deck_h`), and the river's coping is `river_coping_k` times the sea wall's width.
@export var river_wall_h: float = 0.55
@export var river_deck_h: float = 0.04
@export var river_coping_k: float = 0.5
## The quay top along the river: stone strip width on the land side (BU) and colour.
@export var river_quay_bu: float = 1.2
## Relaxation passes on the river quay chain (0 = it follows the lot edges exactly, so the water, the quay and the ground meet without a gap).
@export var river_chaikin: int = 12
## The quay edge stands this far (BU) over the water from the smoothed bank line, so the stone hides the lot staircase of the ground and the water's lot-stepped edge.
@export var river_out_bu: float = 1.6
@export var river_quay_color: Color = Color(0.24, 0.25, 0.31)
## RIV1 (rivers at full width): the river's quay chain may stand at most this far (lots) from the nearest edge of the river's raster lots; the test pins it,
## so the water meets the wall and the wall stands on the raster edge, not a channel inside it.
@export var river_edge_tol_lots: float = 0.5
## A bridge's parapet (BU high) and its lit top (share of a lot from the deck edge).
@export var river_rail_h: float = 0.5
@export var river_rail_w_bu: float = 0.5
@export var river_rail_color: Color = Color(0.12, 0.13, 0.17)
@export var river_rail_light: Color = Color(1.0, 0.62, 0.28)
## The coping and pier lamps' emission gain (their own, not the streets' lane gain the map zooms step back).
@export var seawall_light_gain: float = 3.0
## NA-12 r3: the coping reads at whole-city zoom. Its top strip is `seawall_coping_bu` wide at `coping_ref_ortho`
## (the shore close) and nearer, growing in step with the zoom-out (ortho / ref) up to `coping_zoom_max` times, its
## emission gain rising to `coping_gain_far` times at that most-zoomed-out width.
@export var seawall_coping_bu: float = 0.9
@export var coping_ref_ortho: float = 1454.0
@export var coping_zoom_max: float = 2.5
@export var coping_gain_far: float = 0.6
## Piers where a street meets the water: length and width (lots), deck height (BU), deck colour, and the lamp at the
## end (size BU, emission colour).
@export var pier_len_lots: float = 3.0
@export var pier_w_lots: float = 0.5
@export var pier_h: float = 0.9
@export var pier_color: Color = Color(0.2, 0.19, 0.18)
@export var pier_lamp_bu: float = 0.7
@export var pier_lamp_color: Color = Color(0.55, 0.95, 1.0)


@export_group("Solace kits")
## LOOK Solace S1 (DIRECTION_REVIEW 2026-10-20): the Solace district's buildings are three kits (A capsule tower, B cell cluster,
## C clinic tower) in deterministic bundles of neighbouring lots, one kit per bundle. Off: every prism draws its family mesh.
@export var solace_kits: bool = true
## LOOK Solace S2: the helix HQ's 3-tier plinth with cardinal stairs (the node `solace_hq__plinth` of solace_hq.glb, 70 BU across).
## Off until build answers A-069 (the HQ lot may not hold a 70 BU circle); the HQ stands on its plain round pad.
@export var solace_plinth: bool = false
## Prisms under this height (BU) keep the ordinary family mesh (a kit needs room for its cap).
@export var solace_kit_min_h: float = 4.0
## Bundle seeds sit on a triangular lattice of this spacing (lots; 15 for the layout's 12-18 BU blocks: 3-8 blocks a bundle), each jittered by
## `solace_bundle_jitter` of the spacing; the lattice is 3-coloured, so touching bundles always differ.
@export var solace_bundle_pitch: float = 15.0
@export var solace_bundle_jitter: float = 0.18
## Salt of the layout-seed hash that places the lattice, permutes the kits and picks a lot's variant.
@export var solace_kit_salt: int = 4711
## Variants per kit (A: plain cap / cap with mast and pink beacon; B: cell layouts; C: crown twists).
@export var solace_kit_variants: Vector3i = Vector3i(2, 3, 2)
## Mesh segments round a kit's cylinder at building LOD 0 and at the far LOD.
@export var solace_kit_segments: Vector2i = Vector2i(14, 8)
## Shapes in units of the lot's shorter side (1 = the lot). A: body radius, cap rise, podium radius and rise, ring height.
@export var solace_a_radius: float = 0.47
@export var solace_a_cap_rise: float = 0.40
@export var solace_a_podium: Vector2 = Vector2(0.5, 0.16)
@export var solace_a_ring_h: float = 0.07
## A: the mast (height, radius) and the beacon radius on the variant with one.
@export var solace_a_mast: Vector3 = Vector3(0.9, 0.025, 0.07)
## B: core radius, share of the height the core reaches, cells (min, max), cell radius range, nucleus share of the cell radius,
## the share of the cells with a nucleus and the angular size (cos) of the nucleus patch.
@export var solace_b_core_r: float = 0.13
@export var solace_b_core_share: float = 0.92
@export var solace_b_cells: Vector2i = Vector2i(5, 8)
@export var solace_b_cell_r: Vector2 = Vector2(0.11, 0.17)
@export var solace_b_nucleus_share: float = 0.3
@export var solace_b_patch_cos: float = 0.8
## C: tier half widths (the lot's shorter side), tier tops (share of the height), setback slab thickness, crown slab count,
## slab thickness, twist per slab (degrees) and shrink per slab.
@export var solace_c_tiers: PackedFloat32Array = PackedFloat32Array([0.46, 0.38, 0.30])
@export var solace_c_tier_tops: PackedFloat32Array = PackedFloat32Array([0.50, 0.76])
@export var solace_c_slab: float = 0.07
@export var solace_c_crown: Vector3 = Vector3(4.0, 0.085, 11.0)
@export var solace_c_crown_shrink: float = 0.06
## Material: lime glass and ribbons #96FF46, pink nuclei #FF4696, warm porcelain, leaf-green glass, dark capsule glass, the cap,
## the terraces.
@export var solace_lime: Color = Color(0.588, 1.0, 0.275)
@export var solace_pink: Color = Color(1.0, 0.275, 0.588)
@export var solace_porcelain: Color = Color(0.88, 0.84, 0.76)
@export var solace_leaf: Color = Color(0.40, 0.86, 0.30)
@export var solace_body: Color = Color(0.12, 0.26, 0.22)
@export var solace_dome: Color = Color(0.14, 0.34, 0.24)
@export var solace_terrace: Color = Color(0.20, 0.42, 0.22)
## Ribbon bands on the capsule and core (BU pitch, lit share of the pitch, share of bands in pink, share left dark) and the
## clinic's green glass bands (pitch, glass share).
@export var solace_band: Vector4 = Vector4(1.7, 0.30, 0.16, 0.12)
@export var solace_clinic_band: Vector2 = Vector2(2.2, 0.34)
## Emission at night and by day (the day look blends by night share), and the share of it the glass spheres, the nuclei and the
## clinic's green bands carry.
@export var solace_kit_emit: Vector2 = Vector2(0.8, 0.45)
@export var solace_glass_emit: float = 0.5
@export var solace_nucleus_emit: float = 1.1
@export var solace_clinic_emit: float = 0.6
## The faint light the clinic's porcelain carries (share of its colour at full emission): it reads against the dark city.
@export var solace_porcelain_glow: float = 0.12

## LOOK Solace park (CitySolaceParkKit, from the layout's `solace_park`): the switch, the lift over the ground (BU), the lawn's two tones, the
## gravel, lane, water and stone colours, the lit line's width (BU), the plinth's top (BU: the helix compound stands 2 BU above its origin), its
## tier radius ratios, the pink / lime ring ratios on the top and the stair flight's (half width, foot) ratios of the plinth radius.
@export var solace_park_draw: bool = true
@export var solace_park_lift: float = 0.06
@export var solace_park_lawn_a: Color = Color(0.10, 0.34, 0.13)
@export var solace_park_lawn_b: Color = Color(0.15, 0.44, 0.17)
## CY11 (designer: the park glows, one green): the lawn's tones (dark, mid, light, yellow-green, blue-green, olive; muted), sampled along the list by a
## hash that is `solace_park_lawn_lot_mix` per lot (patches the size of a lot) and the rest per cell; empty = the two tones above.
@export var solace_park_lawn_tones: Array[Color] = [Color(0.040, 0.100, 0.055), Color(0.060, 0.135, 0.065), Color(0.090, 0.160, 0.075), Color(0.115, 0.155, 0.055), Color(0.045, 0.135, 0.110), Color(0.085, 0.120, 0.060)]
@export var solace_park_lawn_lot_mix: float = 0.7
@export var solace_park_gravel: Color = Color(0.46, 0.50, 0.40)
@export var solace_park_lane: Color = Color(0.10, 0.09, 0.16)
@export var solace_park_water: Color = Color(0.10, 0.34, 0.46)
@export var solace_park_stone: Color = Color(0.22, 0.25, 0.24)
@export var solace_park_line_w: float = 0.7
## The park's dressing (concept r5): the share of park lots with a feature (a glass dome or a petri plaza), the dome share of those,
## the dome / plaza radius (BU) and the share of the park lots that carry tree clumps (CityParkKit).
@export var solace_park_features: Vector2 = Vector2(0.22, 0.6)
@export var solace_park_feature_r: Vector2 = Vector2(1.7, 2.6)
@export var solace_park_tree_share: float = 0.95
## SOLACE PARK A (designer 2026-11-23, "treat Solace park like NYC central park"): tree clumps per Solace park lot; the weights
## of the tree types (CityParkKit.SPECIES: round, conifer, columnar, spreading) and each type's colour multiplier; meadows:
## a lot stays open lawn where the terrain noise (sampled at `solace_meadow.x` per lot) is under `solace_meadow.y`.
@export var solace_park_clumps: int = 4
@export var solace_tree_species: PackedFloat32Array = PackedFloat32Array([0.35, 0.25, 0.2, 0.2])
@export var solace_tree_tint: PackedColorArray = PackedColorArray([Color(1, 1, 1), Color(0.55, 0.75, 0.8), Color(1.15, 1.2, 0.75), Color(0.8, 0.9, 0.75)])
@export var solace_meadow: Vector2 = Vector2(0.18, 0.32)
@export var solace_park_tree_colors: Array[Color] = [Color(0.12, 0.40, 0.16), Color(0.17, 0.48, 0.19), Color(0.10, 0.34, 0.18)]
@export var solace_plinth_top: float = 2.0
@export var solace_plinth_tiers: PackedFloat32Array = PackedFloat32Array([1.0, 0.843, 0.686])
@export var solace_plinth_rings: Vector2 = Vector2(0.486, 0.343)
@export var solace_plinth_stair: Vector2 = Vector2(0.1486, 1.0286)


## ART switch (art/netrun-zoom): per-zoom detail layers, view only (CityZoomPlan quads, the building shader's window panes). OFF by default: nothing in an existing view changes.
## Every layer fades in by the screen scale of the fragment, in pixels per BU (`ppb`): fade = smoothstep(in.x, in.y, ppb) * (1 - smoothstep(out.x, out.y, ppb)); (x, y, z, w) = (in lo, in hi, out lo, out hi).
@export var zoom_layers_on: bool = false
## Below this ppb at the camera focus no layer geometry is built at all (the plan frame costs nothing).
@export var zl_build_ppb: float = 7.0
## Half size (BU) of the square of buildings dressed round the eye (perspective) and the margin added to an orthographic view's footprint.
@export var zl_radius_bu: float = 150.0
@export var zl_ortho_margin_bu: float = 30.0
## Radius (BU) of the near classes (storefront bays, blade signs, props, wet streaks, haze) round the eye / the view centre.
@export var zl_near_bu: float = 90.0
## Share of the buildings that carry neon (sign frames, blade neon, roof neon, awning glow); the rest get unlit signs. 1 in 3 per the v2 notes.
@export var zl_neon_share: float = 0.34
## Per-class fades, see above. Classes: strip, roof sign, storefront, blade sign, props, wet streaks, haze.
@export var zl_fade_strip: Vector4 = Vector4(8.0, 14.0, 30.0, 42.0)
@export var zl_fade_roof: Vector4 = Vector4(8.0, 14.0, 0.0, 0.0)
@export var zl_fade_store: Vector4 = Vector4(24.0, 38.0, 0.0, 0.0)
@export var zl_fade_blade: Vector4 = Vector4(14.0, 26.0, 0.0, 0.0)
@export var zl_fade_props: Vector4 = Vector4(16.0, 30.0, 0.0, 0.0)
@export var zl_fade_wet: Vector4 = Vector4(18.0, 34.0, 0.0, 0.0)
@export var zl_fade_haze: Vector4 = Vector4(18.0, 36.0, 0.0, 0.0)
## Storefront geometry (BU; 1 BU = 2 m): bay width range, ground floor height, sign board height, awning depth, the least wall width that takes bays, the lift off the wall.
@export var zl_bay_w: Vector2 = Vector2(1.8, 2.6)
@export var zl_floor_h: float = 2.1
@export var zl_sign_h: float = 0.8
@export var zl_awning_d: float = 0.8
@export var zl_min_wall: float = 3.0
@export var zl_lift: float = 0.06
## Shares per street-facing wall: a shop front (else a blank wall), a shutter among the shops, a blade sign; per building: a roof sign (needs a roof at least `zl_roof_min_h` high).
@export var zl_store_share: float = 0.8
@export var zl_shutter_share: float = 0.16
@export var zl_blade_share: float = 0.4
@export var zl_roof_share: float = 0.5
@export var zl_roof_min_h: float = 18.0
## Blade sign size (width, height, projection) BU and the height of its foot over the ground.
@export var zl_blade_size: Vector3 = Vector3(1.1, 4.4, 1.2)
@export var zl_blade_foot: float = 3.2
## Emission gains: a lit shop window, a neon sign frame, the unlit sign (share of the neon colour), the awning, the ground strip.
@export var zl_gain_window: float = 1.5
@export var zl_gain_neon: float = 2.6
@export var zl_gain_dim: float = 0.22
@export var zl_gain_awning: float = 0.55
@export var zl_gain_strip: float = 1.0
## Street props: a lamp every `zl_lamp_every` street lots (by lot hash), height and head size (BU), the kerb strip width and colour, lamp head colour.
@export var zl_lamp_every: int = 3
@export var zl_lamp_h: float = 4.2
@export var zl_lamp_head: float = 0.5
@export var zl_kerb_w: float = 0.35
@export var zl_kerb_color: Color = Color(0.20, 0.18, 0.30)
@export var zl_lamp_color: Color = Color(1.0, 0.72, 0.38)
## Wet street: length (BU) of a window's streak along the ground and its strength; ground haze height (BU), colour and strength.
@export var zl_wet_len: float = 5.0
@export var zl_wet_gain: float = 1.1
@export var zl_haze_h: float = 1.0
@export var zl_haze_color: Color = Color(0.16, 0.07, 0.26)
@export var zl_haze_gain: float = 0.35
## Building shader: windows grow (size x) and split into panes with mullions as the screen scale rises (ppb in .x -> full at .y); the facet tone jitter calms to this share; pane mullion width as a share of the window.
@export var zl_win_ppb: Vector2 = Vector2(16.0, 36.0)
@export var zl_win_grow: float = 2.0
@export var zl_win_calm: float = 0.8
@export var zl_pane_mullion: float = 0.07
## Extra lit share of the windows at full zoom: (everywhere, added at street level fading out by 14 BU), air-conditioner / pipe clutter height (BU over the shop floor).
@export var zl_win_lit: Vector2 = Vector2(0.18, 0.3)
@export var zl_clutter_h: float = 14.0
## The street-level window boost fades out between these heights (BU over the building base).
@export var zl_win_low: Vector2 = Vector2(2.0, 14.0)
## Ink width in perspective views under the layers, as a factor on r6_ink_width (the ortho formula 0.6 + 160 / ortho over-thickens a low camera).
@export var zl_ink_persp: float = 1.6

## ART switch 2 (art/netrun-zoom round 1, docs ZOOM_RULES.md): the street-level zoom RULES, view only, OFF by default. With it off every view (and the City band of a view with it on) is the r43 pixels.
## Bands by focus ppb (px per BU at a 1080 px viewport): CITY < x, DISTRICT < y, NEAR < z, STREET < w, else CLOSE. Cross-fade zone = +-20% of an edge.
@export var zoom_rules_on: bool = false
@export var zr_band_edges: Vector4 = Vector4(8.0, 16.0, 28.0, 56.0)
@export var zr_fade_zone: float = 0.2
## Hysteresis on the way out (share of the edge) and the least dwell (s) before a band may change again.
@export var zr_hyst_out: float = 0.12
@export var zr_dwell_s: float = 0.5
## The final street camera: vertical fov (deg), eye height (BU), horizon as a share of the frame height from the top, near plane (BU), the ppb wanted at the far frontage.
@export var zr_fov: float = 40.0
@export var zr_eye_bu: float = 2.0
@export var zr_horizon: float = 0.74
@export var zr_near: float = 0.25
@export var zr_ppb_target: float = 38.0
## The dolly: the perspective swap starts at this focus ppb with this fov (deg), the street pose is reached at zr_dolly_ppb.y.
@export var zr_dolly_fov0: float = 8.0
@export var zr_dolly_ppb: Vector2 = Vector2(13.0, 24.0)
## Ink width in px at 1080p per band (city/district, near, street, close) and the r43 ink px it is measured against (r6_ink_width).
@export var zr_ink_px: Vector4 = Vector4(2.0, 1.6, 1.4, 1.2)
## Occluders: route window half length along the street (BU), hide distance from the eye (BU), corridor padding (BU), footprint share in the corridor that hides (else flattens), podium height (BU), the focus ppb range the hide/flatten melts over.
@export var zr_window_bu: float = 30.0
@export var zr_occ_on: bool = true
## Per-item switches for the before / after sheets (all on by default): the facade grammar (item 4), the storefront band, signs and lamps (items 5, 7, 8), the wet road (item 6).
@export var zr_facade_on: bool = true
@export var zr_store_on: bool = true
@export var zr_road_on: bool = true
@export var zr_hide_dist_bu: float = 12.0
@export var zr_corridor_pad_bu: float = 3.0
@export var zr_hide_share: float = 0.25
@export var zr_podium_bu: float = 4.0
@export var zr_occ_ppb: Vector2 = Vector2(16.0, 26.0)
## Lens clutter: suppress depth (BU), central frame share, height share, near distance (BU); push-aside central share.
@export var zr_lens_depth_bu: float = 6.0
@export var zr_lens_centre: float = 0.6
@export var zr_lens_tall: float = 0.35
@export var zr_lens_near_bu: float = 12.5
@export var zr_lens_push: float = 0.4
## Sky (3 stops), fade by ppb and pitch (deg), fog curve (D in BU, exponent, clamp), fog colour, horizon height tint.
@export var zr_sky_zenith: Color = Color(0.102, 0.047, 0.157)
@export var zr_sky_mid: Color = Color(0.173, 0.071, 0.2)
@export var zr_sky_horizon: Color = Color(0.345, 0.161, 0.31)
@export var zr_fade_sky: Vector2 = Vector2(16.0, 28.0)
@export var zr_sky_pitch: Vector2 = Vector2(8.0, 40.0)
@export var zr_fog_d_bu: float = 105.0
@export var zr_fog_pow: float = 1.4
@export var zr_fog_max: float = 0.9
@export var zr_fog_color: Color = Color(0.21, 0.075, 0.25)
@export var zr_fog_sky_h_bu: float = 15.0
## Haze cards: distances (BU) behind the focus, height (BU), additive colour and gain.
@export var zr_haze_d: PackedFloat32Array = PackedFloat32Array([30.0, 90.0, 225.0])
@export var zr_haze_h_bu: float = 24.0
@export var zr_haze_color: Color = Color(0.30, 0.12, 0.42)
@export var zr_haze_gain: Vector3 = Vector3(0.05, 0.05, 0.04)
## Ambient searchlights (not the Heat rig): count, colours, off-vertical range (deg), length and widths (BU), alpha, sway amplitude (deg) and period range (s).
@export var zr_beam_count: int = 3
@export var zr_beam_colors: Array[Color] = [Color(0.2, 0.9, 1.0), Color(1.0, 0.25, 0.65), Color(1.0, 0.95, 0.9)]
@export var zr_beam_angle: Vector2 = Vector2(8.0, 20.0)
@export var zr_beam_len_bu: float = 150.0
@export var zr_beam_width_bu: Vector2 = Vector2(1.5, 10.0)
@export var zr_beam_alpha: float = 1.0
@export var zr_beam_sway: float = 6.0
@export var zr_beam_period: Vector2 = Vector2(60.0, 90.0)
## Facade grammar: wall tone steps by height (BU, share of the wall colour), the cell of the street-scale window module (BU), mechanical band period (BU) and height, lit share per zone.
@export var zr_tone_h_bu: PackedFloat32Array = PackedFloat32Array([4.0, 9.0, 16.0, 24.0, 36.0])
@export var zr_tone_k: PackedFloat32Array = PackedFloat32Array([1.0, 0.8, 0.62, 0.48, 0.38, 0.30])
@export var zr_cell_bu: Vector2 = Vector2(1.5, 1.8)
@export var zr_mech_every_bu: Vector2 = Vector2(11.0, 15.0)
@export var zr_lit_zone: Vector4 = Vector4(0.6, 0.38, 0.24, 0.12)
@export var zr_panel_kinds: PackedFloat32Array = PackedFloat32Array([0.56, 0.15, 0.06, 0.04, 0.05, 0.04, 0.04, 0.06])
@export var zr_fade_facade: Vector2 = Vector2(22.4, 33.6)
@export var zr_ribbon_every: int = 8
## Storefront band: bay width range (BU), pilaster (BU), fascia height (BU), neon bay share, lantern share, door share.
@export var zr_bay_w: Vector2 = Vector2(1.8, 2.6)
@export var zr_pilaster_bu: float = 0.15
@export var zr_fascia_h: float = 1.2
@export var zr_door_share: float = 0.33
@export var zr_open_share: float = 0.25
@export var zr_lantern_share: float = 0.2
@export var zr_pave_w_bu: float = 1.25
@export var zr_kerb_h_bu: float = 0.075
@export var zr_fade_store: Vector2 = Vector2(22.4, 33.6)
## Signs: hero billboard share of tall towers, hero screen cap (share of the frame), tier caps per frame (T2 roof, T3 blade, T4 panel, T6 small), text min px, neon share.
@export var zr_hero_share: float = 0.125
@export var zr_hero_cap: float = 0.06
@export var zr_hero_max_bu: float = 8.0
@export var zr_sign_caps: Vector4 = Vector4(4.0, 14.0, 10.0, 30.0)
@export var zr_text_min_px: float = 7.0
@export var zr_neon_share: float = 0.34
@export var zr_lit_box_k: float = 0.35
## Road: wetness map (periods in BU, puddle threshold, gutter boost), cross-section widths, markings, plate spacing (BU), fade by ppb, reflection (viewport scale, gain, smear, warp).
@export var zr_wet_period: Vector2 = Vector2(12.0, 3.0)
@export var zr_wet_thresh: float = 0.62
@export var zr_gutter_bu: Vector2 = Vector2(0.3, 0.3)
@export var zr_fade_road: Vector2 = Vector2(5.0, 6.0)
## CY8 (CEN3: the asphalt read near black, luma 5): the wet road's base asphalt (linear; the shader's value, noise and wear scale it), the lane paint (white, yellow) and the wet sheen's tint.
@export var zr_asphalt: Color = Color(0.17, 0.16, 0.23)
@export var zr_paint_white: Color = Color(0.85, 0.82, 0.92)
@export var zr_paint_yellow: Color = Color(0.95, 0.72, 0.2)
@export var zr_sheen: Color = Color(0.06, 0.04, 0.12)
@export var zr_refl_scale: float = 0.25
@export var zr_refl_gain: float = 1.6
@export var zr_refl_smear: float = 3.0
## The mirror camera's far plane as a share of the eye distance (the reflection of what lies far behind the frontage is lost in the fog anyway).
@export var zr_refl_far_k: float = 1.9
## Frames between mirror renders once the camera is still (0 = every frame).
@export var zr_refl_idle_frames: int = 30
@export var zr_refl_warp: float = 0.15
## PTN1 NR18: the road's mirror strength looking steeply down and the exponent of its rise toward grazing (Fresnel): a puddle is clear
## from above and mirrors the sky only at grazing angles.
@export var zr_refl_fres_min: float = 0.05
@export var zr_refl_fres_pow: float = 2.0
@export var zr_plate_every_bu: float = 7.5
@export var zr_streak_count: int = 24
@export var zr_streak_len_bu: Vector2 = Vector2(6.0, 15.0)
@export var zr_streak_colors: Array[Color] = [Color(1.0, 0.55, 0.15), Color(1.0, 0.12, 0.1), Color(1.0, 0.95, 0.85), Color(1.0, 0.85, 0.2), Color(0.75, 0.55, 1.0)]
@export var zr_streak_w: PackedFloat32Array = PackedFloat32Array([0.28, 0.22, 0.2, 0.15, 0.15])
## Lamps and clutter (real size in BU; min px): pole height, head size, pole width, spacing along a frontage, jitter, min px head/pole/wire.
@export var zr_lamp_h_bu: float = 3.5
@export var zr_lamp_head_bu: Vector2 = Vector2(0.4, 0.15)
@export var zr_lamp_every_bu: float = 9.0
@export var zr_lamp_cap: int = 60
@export var zr_min_px: Vector3 = Vector3(4.5, 1.5, 1.2)
@export var zr_lamp_outage: float = 0.083
@export var zr_prop_cap: int = 80
## Emission gains of the street dressing: shop window, neon tube sign, lit-box face, text.
@export var zr_gain_window: float = 1.2
@export var zr_gain_neon: float = 2.6
@export var zr_gain_box: float = 0.9
@export var zr_gain_text: float = 3.0

## ---- Round 2 (art/netrun-zoom, DIRECTION_REVIEW "Zoom rules round 1 review"): framing, tower fade, text scale, hero cap, brightness, traffic, tiers, capture. ----
## Framing (CityZoomFrame): the plate's frontage is a row of ~33 m mid-rises (target height BU, spread BU), towers (>= zr_frame_tower_bu) behind it in `zr_frame_back_rows` rows covering about
## `zr_frame_tower_share` of the frame width; the weights are (frontage row, open wedge, road width, backdrop). A frame is gated out when the eye lot is a prism, the wedge between the eye
## and the facade is less than `zr_frame_min_open` clear (a void lot counts `zr_frame_void_k`), or the ground differs by more than `zr_frame_flat_bu` between the eye and the frontage.
@export var zr_frame_h_bu: float = 16.5
@export var zr_frame_h_spread_bu: float = 6.0
@export var zr_frame_tower_bu: float = 22.0
@export var zr_frame_tower_share: float = 0.5
@export var zr_frame_back_rows: int = 5
@export var zr_frame_w: Vector4 = Vector4(0.35, 0.2, 0.2, 0.25)
@export var zr_frame_min_open: float = 0.9
@export var zr_frame_min_fill: float = 0.6
@export var zr_frame_near_lots: float = 4.0
## The plaza the camera makes: the wedge between the eye and the frontage that no visible prism covers is wet forecourt (margin lots either side of the frame); cars run on the lots within `zr_plaza_cars_lots` of the frontage line.
@export var zr_plaza_on: bool = true
@export var zr_clear_k: float = 1.12
## Round 3 staged street (ART CALL 48): in the street-level netrun view only, the road in front of the frontage is `zr_stage_rows` lots wide (3 x a one-lot street), margin lots either side of the frame;
## the lots under it lose their buildings (view only); nodes and markers use floors the frame shows (`zr_floor_bu` per floor, `zr_node_floor_margin_bu` under the frame top); the highway pillars are hidden.
@export var zr_stage_on: bool = true
@export var zr_stage_rows: int = 3
@export var zr_stage_margin_lots: float = 2.0
@export var zr_floor_bu: float = 1.8
@export var zr_node_floor_margin_bu: float = 1.0
@export var zr_stage_hide_pillars: bool = true
@export var zr_stage_kerb_bu: float = 1.0
## Round 4 value and mood (ART CALL 48 review): the facade shaft goes near-black plum (zr_plum_color share zr_plum_k over the body above the shop zone, then x zr_body_dim), signs lean to
## magenta / pink (zr_pink_share) with cyan accents (zr_cyan_share), the rest keeps the corp colour; lamps get thick poles (zr_stage_pole_px minimum, 0.2 BU real), warm-white heads and compact
## strong pools; markers are ground discs + a ribbon (zr_marker_*), one pole-less selected marker.
@export var zr_plum_color: Color = Color(0.11, 0.035, 0.14)
@export var zr_plum_k: float = 0.9
@export var zr_pink_share: float = 0.5
@export var zr_cyan_share: float = 0.15
@export var zr_pink_color: Color = Color(1.0, 0.18, 0.62)
@export var zr_cyan_color: Color = Color(0.2, 0.9, 1.0)
@export var zr_stage_pole_px: float = 4.0
@export var zr_lamp_head_color: Color = Color(1.0, 0.9, 0.72)
## Grade black point at the street camera (level, the luma it fades out by): the display value that maps to black.
@export var zr_black: Vector2 = Vector2(0.12, 0.45)
@export var zr_marker_count: int = 4
@export var zr_marker_r_bu: float = 1.4
@export var zr_marker_gain: float = 0.7
@export var zr_car_gain: float = 5.0
@export var zr_plaza_margin_lots: float = 1.0
@export var zr_plaza_cars_lots: float = 2.0
@export var zr_frame_void_k: float = 0.4
@export var zr_frame_wide_extra: float = 2.0
@export var zr_frame_flat_bu: float = 0.25
@export var zr_frame_row_flat_bu: float = 0.6
## Tower fade (the plate's towers sit behind as dark fogged silhouettes): tower bodies above `zr_tfade_h_bu` (35 m) blend toward the sky value with height (x: from, y: full, BU over
## the ground) and with distance from the eye (BU); `zr_tfade_k` is the largest share, `zr_tfade_lit` the lit-window share multiplier at full fade, `zr_tfade_crown` keeps crown accents.
@export var zr_tfade_h_bu: Vector2 = Vector2(17.5, 40.0)
@export var zr_tfade_dist_bu: Vector2 = Vector2(30.0, 150.0)
@export var zr_tfade_k: float = 0.8
@export var zr_tfade_lit: float = 0.35
@export var zr_tfade_crown_bu: float = 3.0
## The Solace kit body (ribbon bands, the one white-hot slab of the round-1 street frame; ~5.7 % of the frame, so under the 6 % hero cap but blown out) keeps this share of its emission at the street camera.
@export var zr_kit_k: float = 0.3
## The facade body above the storefront zone (ramping over zr_body_dim_h BU over the base) keeps this share of its albedo (x) and lit emission (y): the band is the brightest horizontal.
@export var zr_body_dim: Vector2 = Vector2(0.2, 0.1)
@export var zr_body_dim_h: Vector2 = Vector2(3.0, 8.0)
@export var zr_tfade_color: Color = Color(0.13, 0.065, 0.17)
## Text at real scale: the letter height range (BU; 0.4-0.6 m = 0.2-0.3 BU); the fascia board that carries it is zr_fascia_h tall.
@export var zr_text_h_bu: Vector2 = Vector2(0.2, 0.3)
## Brightness: the storefront band gain (x the shop window gains) and the wet reflection gain over the road, the pavement spill gain, the lamp pool gain and radius (BU), the ground mist
## (height BU, alpha, colour) and the car lights (corp-colour traffic: head = lerp(corp, white, zr_car_head_white), tail = corp at value zr_car_tail_v).
@export var zr_band_gain: float = 3.0
@export var zr_pool_gain: float = 1.3
@export var zr_pool_r_bu: float = 2.6
@export var zr_mist_h_bu: float = 2.0
@export var zr_mist_alpha: float = 0.1
@export var zr_mist_color: Color = Color(0.42, 0.16, 0.5)
@export var zr_car_count: int = 260
@export var zr_car_head_white: float = 0.6
@export var zr_car_tail_v: float = 0.38
@export var zr_car_head_v: float = 0.55
@export var zr_car_len_bu: Vector2 = Vector2(14.0, 50.0)
@export var zr_car_w_bu: float = 0.25
## Round 5: car slots tried per street lot and the share of them that run (the rest are skipped), so the wet road carries more streaks.
@export var zr_car_slots: int = 8
@export var zr_car_keep: float = 0.85
## TR1: moving fast-traffic lanes on the jack-in road plane (spread across its width, directions alternate) and the lane height over the ground (BU).
@export var zr_moving_lanes: int = 4
@export var zr_moving_lift_bu: float = 0.3
## TR1b: shortest lane piece (kit meters) the road plane's cars run on, between the under rooms' cut-outs.
@export var zr_moving_min_piece_m: float = 6.0
## TR1b (designer 2026-12-02 "Shorten them some, then ship it"): the jack-in road cars' streak length in seconds of travel (the map's traffic_streak_time drew them near road-wide at this zoom).
@export var zr_moving_streak_time: float = 0.006
## Sign tiers T2 roof / T3 blade / T4 wall panel: minimum building height (BU), shares (roof, blade per wall, panel per wall), real sizes (BU, width x height of each) and caps per frame come
## from zr_sign_caps. A neon tube frame only on `zr_neon_share` of the buildings; the rest are lit boxes.
@export var zr_tier_roof_min_h: float = 18.0
@export var zr_tier_roof_share: float = 0.5
@export var zr_tier_blade_share: float = 0.4
@export var zr_tier_panel_share: float = 0.17
@export var zr_tier_roof_size: Vector2 = Vector2(3.5, 1.2)
@export var zr_tier_blade_size: Vector2 = Vector2(0.55, 2.6)
@export var zr_tier_panel_size: Vector2 = Vector2(2.4, 0.9)
## Round 6 shop band layout (street camera): the brightest horizontal moves UP from the window bottoms / base props / kerb to the fascia sign row. Window glow gradient (bottom, top share of the
## lit colour; round 5 was 1.0 / 0.4), goods share, fascia gain multiplier (sign faces, tube frames), pavement spill and kerb multipliers, the ground floor height (BU).
## The staged street hides the r43 street cars (toy boxes on the kerb; the car streaks replace them). TR1: off, the moving street cars
## stay on at the jack-in zoom (the shader turns them into colored streaks at that speed per pixel), the static streaks no longer
## being the only traffic there (the static long exposures never moved; CEN3: no fast traffic on the road).
@export var zr_stage_hide_cars: bool = false
## The facade foot (under zr_body_dim_h.x over the base) keeps this share of its albedo (a) and lit emission (e) in the street; 1 = round 5.
@export var zr_base_dim_a: float = 0.5
@export var zr_base_dim_e: float = 0.4
@export var zr_win_bot: float = 0.1
@export var zr_win_top: float = 0.3
@export var zr_goods_k: float = 0.3
@export var zr_fascia_gain: float = 3.0
@export var zr_spill_k: float = 0.3
@export var zr_kerb_k: float = 0.3
@export var zr_shop_h_bu: float = 2.4
## Round 6 far towers: in the staged street the near-black plum / dim rule (zr_far_dim) and the tower fade (zr_far_tf) also apply to the far, low-ppb towers, which the facade fade left in their
## blue city look. Weights at a fragment whose facade fade is 0 (the shader takes max(fade, weight)).
@export var zr_far_dim: float = 0.4
@export var zr_far_tf: float = 0.0
## Round 6 city-view highlight of the target street (CityZoomTarget), only when a target is set on the zoom node (`CityZoomStreet.set_target`): outline width (px, minimum), fill gain, colour gain,
## beam height (BU), the focus ppb range over which it fades out (the District band start).
@export var zr_hl_line_px: float = 4.0
@export var zr_hl_fill: float = 0.22
@export var zr_hl_gain: float = 2.2
@export var zr_hl_beam_bu: float = 60.0
@export var zr_hl_fade: Vector2 = Vector2(8.0, 16.0)
## Round 7 (ART ruling O-16): the highlight reads ON the street. The faint fill (zr_hl_fill, was 0.35 over the whole segment) covers only the road cells of the segment, at ground level, depth tested
## (`zr_hl_fill_roads`; false = the old whole-segment rect, drawn depth tested); the light column is `zr_hl_beam_px` px half-width (was 1.5 x line px) at `zr_hl_beam_k` x the colour gain.
@export var zr_hl_fill_roads: bool = true
@export var zr_hl_beam_px: float = 2.5
@export var zr_hl_beam_k: float = 3.0
## Round 7b: the outline colour (default cyan, as before); set apart from the highway cyan line.
@export var zr_hl_edge_color: Color = Color(1.0, 0.18, 0.62)
## Campaign B street depth (art call 2026-11-15 "zoom window for 8 / 10 layers"; CityZoomTarget.for_layers, CityZoomSegment): a street of N layers is a target segment of N x
## `zr_layer_pitch_lots` lots (3.5 layers fit inside the street camera's 8.4-lot frame at a pitch of 2 lots) plus `zr_segment_margin_lots` at each end (1 lot keeps the end layer inside the
## frame's 8% edge margin when the camera is clamped to the segment). CityZoomSegment.pick looks for such a run within `zr_segment_search_lots` (square radius) of a site's anchor lot.
@export var zr_layer_pitch_lots: float = 2.0
@export var zr_segment_margin_lots: float = 1.0
@export var zr_segment_search_lots: int = 12
## A strict run allows `zr_segment_max_cross_lots` street lots in its frontage row (0: no cross street at all). The seed-7 city has 3-lot blocks between 1-lot local streets and no ungated
## street frame (CityZoomFrame.score) anywhere in the dense core, so no strict 16+ lot run exists there; with `zr_segment_relaxed` the picker then takes the run with the fewest cross-street
## lots, then the fewest gated camera poses, then the fewest prism lots between the camera line and the staged rows (the occluders the view must melt), then the best frame score.
@export var zr_segment_max_cross_lots: int = 0
@export var zr_segment_relaxed: bool = true
## Campaign B staged run (B-103, build's call for option 1 of A-132; CityZoomRun): with a target of N layers set on the zoom node (CityZoomStreet.set_target), the staged street covers the WHOLE
## run once per target, not one camera pose: the staged rows run the segment length plus `zr_run_margin_lots` at each end, every building between the staged rows and the camera line (and
## `zr_run_back_lots` behind it) melts as an occluder, the near side reads as wet forecourt, and every gap in the frontage row (a cross street, an empty lot) gets a view-only infill building
## (the nearest frontage building within `zr_run_fill_search_lots` lots is its facade template; its height the mean of the nearest buildings either side). CityZoomSegment.pick then accepts a
## run the staging makes clean (after a strict run, before the relaxed fallback). Street band only (CityZoomStage.active); off: the round-3 per-camera staging.
@export var zr_run_on: bool = true
@export var zr_run_margin_lots: float = 1.0
@export var zr_run_back_lots: float = 1.0
@export var zr_run_fill_search_lots: int = 4
## Campaign B netrun street (S8f plate match, art/street-plate-match): the corporation HQ whose rect centre anchors the street's staged run (CityZoomSegment.pick near it), as art's
## staged-run plates (nr_zoom --run=L --anchor=hq:meridian). Meridian is the only HQ on flat ground the run staging accepts (B-103 NOTES); empty or unknown: the default target's centre.
@export var zr_b_street_anchor_hq: StringName = &"meridian"
## A staged pick (CityZoomSegment.check_staged) fills at most this share of its frontage row: the staging closes cross streets in a street wall (the core: 1 lot in 4), it never invents a whole one.
@export var zr_run_max_fill_share: float = 0.35
## Campaign B zoom to an exact building (designer 2026-11-16: "we zoom to those exact building. Nothing faked"; CityZoomTo): the path starts on the lot at this focus ppb (the City band), pushes
## straight in (log ppb) to the dolly's start (zr_dolly_ppb.x, at the near-ortho zr_dolly_fov0) over `zr_to_push_share` of the path, then dollies (CityZoomRules.dolly_cam) to the lot's own street pose.
@export var zr_to_city_ppb: float = 4.0
@export var zr_to_push_share: float = 0.4
## The final street pose (CityZoomTo.street_pose_for_lot) stands IN the lot's real street and looks down it at the frontage, so the frame is a street (the target and its neighbours' shopfronts,
## the road, sky up the street), not a lone tower: the eye stands `zr_to_across_share` of the street's depth out from the face (the street counted up to `zr_to_street_max_lots` lots), up to
## `zr_to_back_lots` lots back along the street (only on street lots; the side with the most street behind wins, ties the first tangent), and aims at the face line `zr_to_aim_ahead_lots` past the
## lot, at most `zr_to_yaw_max_deg` off the face's normal (the B street has no widened road, so the look may pass 45). The focus (on the face) never nearer than zr_to_d_min_bu (BU),
## the horizon at `zr_to_horizon` of the frame from the top by CityIsoCamera's measure (a lens shift, verticals stay vertical). Tuned on captures: the rendered lens shift is about
## 2.5x CityIsoCamera.project's (open, DECISIONS 2026-11-16), so 0.2 shows the shop row at mid-frame with the wet road below it.
## BASE2a (2026-11-19): PG0 grew the lot from 6 to 36.4 BU but left these three lot counts at the 6 BU grain (street max 4, back 5, ahead 1 lot = 24 / 30 / 6 BU then, 145 / 182 / 36 BU now), so the final pose stood 2 to 4 lots from the face and landed in the Near band (ppb 20 and 7) instead of the Street band. Restated at the new grain: one street lot deep, 0.85 lot (31 BU) back, 0.25 lot (9 BU) ahead.
@export var zr_to_across_share: float = 0.75
@export var zr_to_street_max_lots: int = 1
@export var zr_to_back_lots: float = 0.85
@export var zr_to_aim_ahead_lots: float = 0.25
@export var zr_to_yaw_max_deg: float = 68.0
@export var zr_to_d_min_bu: float = 9.0
@export var zr_to_horizon: float = 0.2
## The street's two walls the camera stands between (CityZoomTo.host_keys): the prisms this many lots either way along the street on both sides, kept out of the occluder melt.
@export var zr_to_row_lots: int = 8
## The Campaign B netrun street's in-street pose (BStreetStage.street_pose, RC1b's rooms on their real buildings): the camera stands ON the netrun street (BCityMap.street_polyline), behind
## the room it zooms to (the current room; before the first step the first option) and looks down the street at it and its options, `zr_to_net_eye_bu` BU over the street, pitched down
## `zr_to_net_pitch_deg` (a low look down the street: the rooms' buildings spread up the frame instead of stacking on the horizon), the street camera's lens (zr_fov, zr_near). It backs off
## from `zr_to_net_back_lots.x` to `.y` lots behind the room in `zr_to_net_back_step` steps until every counted room (the current one and its options) lands inside the view's safe rect;
## none fits: the RC1b iso framing (BStreetStage.city_camera).
@export var zr_to_net_eye_bu: float = 9.0
@export var zr_to_net_pitch_deg: float = 18.0
@export var zr_to_net_back_lots: Vector2 = Vector2(1.0, 10.0)
@export var zr_to_net_back_step: float = 0.5
## ... and when no pose at that eye holds them (both sides' rooms right at the street's start), the eye rises in steps of
## zr_to_net_eye_bu up to this much more, looking down at the rooms' middle (never flatter than zr_to_net_pitch_deg).
@export var zr_to_net_rise_max_bu: float = 63.0
## Art (the integrated street): of the poses that hold the counted rooms, the first whose eye stands in front of every street
## room's open front at least this cosine off the wall wins (the cutaways read; BStreetStage._faces); none: the first that holds.
@export var zr_to_net_face_min: float = 0.3
## Art (the ruling: the frontage pose, BStreetStage.foreground_keys): the band flattened between the camera and the netrun
## frontage reaches this many lots past the frame's sides and behind the eye.
@export var zr_net_flat_margin_lots: float = 1.5
## Art (designer: the golden plate hq_rebel_cell_decision is the target): the netrun street's camera (BStreetStage.plate_cam):
## the plate's pitch, its 30 mm lens as a horizontal fov on a 36 mm sensor, the frame's width across at the aim, the aim
## `zr_net_aim_lots` lots in front of the street lot centre toward the camera and `zr_net_aim_bu` over the ground.
@export var zr_net_pitch_deg: float = 23.8
@export var zr_net_fov_h_deg: float = 61.93
@export var zr_net_frame_w_bu: float = 727.0
@export var zr_net_aim_lots: float = -0.5
@export var zr_net_aim_bu: float = 30.0
## Art (pass 2, designer: tall buildings run off the top; the camera only keeps every room node in frame): the plate camera
## fitted to the run's rooms (BStreetStage.fit_cam): every room's box and hit rect inside the view's safe rect less
## `fit_margin_k` of its height; the pitch, lens and yaw stay the plate's, only the target and the distance move: the distance
## from the plate's (1.0) up to `fit_dist_max_k` in `fit_dist_step_k` steps, the target slid in the image plane over up to
## `fit_iters` tries per distance; `fit_passes` rounds of fit -> section -> re-placed rooms (the lower slots sit by the section).
@export var zr_net_fit_margin_k: float = 0.03
@export var zr_net_fit_dist_max_k: float = 1.8
@export var zr_net_fit_dist_step_k: float = 0.05
@export var zr_net_fit_iters: int = 6
@export var zr_net_fit_passes: int = 3
## The netrun street's neon (CityZoomStreet.filter_neon while a band is flattened): the categories it drops (the plate: facades
## are dark with fine lit windows; no glowing facade panels or holograms; blades, crowns and rooftop signs stay).
@export var zr_net_neon_drop: PackedStringArray = PackedStringArray(["screen", "holo", "holo_beam", "avenue_strip", "avenue_traffic"])
## The ground's section along the street's near side (BStreetStage.section_of, CityStreetRooms.show_section): `depth` BU
## below grade, as long as the frame's width times `len_k`, reaching toward the camera `w_k` of the eye's ground distance;
## its two tiers (the mid ledge at `ledge_k` of the depth, `ledge_w_k` of the width deep), lamps every `lamp_bu`.
@export var zr_net_section_depth_bu: float = 16.0
@export var zr_net_section_len_k: float = 1.6
@export var zr_net_section_w_k: float = 0.55
@export var zr_net_section_ledge_k: float = 0.45
@export var zr_net_section_ledge_w_k: float = 0.12
@export var zr_net_section_lamp_bu: float = 6.0
## The route on the frontage (BStreetRooms.walk_path, CityStreetRooms._walkway; the plate's lit stairs and walkways): the gallery
## `walk_off` BU out from the facades, `walk_w` wide, rails `walk_rail` over the deck and `walk_rail_w` thick, the deck at `walk_deck_k`
## of the route colour, stairs at `stair_deg` taking at most `stair_span_k` of the way between the rooms, treads every `stair_tread`.
@export var zr_walk_off_bu: float = 0.8
@export var zr_walk_w_bu: float = 1.0
@export var zr_walk_rail_bu: float = 0.9
@export var zr_walk_rail_w_bu: float = 0.07
@export var zr_walk_deck_k: float = 0.35
@export var zr_stair_deg: float = 38.0
@export var zr_stair_span_k: float = 0.8
@export var zr_stair_tread_bu: float = 0.35
## The plate's rooms: the kit colour mixed `zr_room_white_k` toward white (lit white cutaways).
@export var zr_room_white_k: float = 0.08
## The rooms' emission under the netrun look's exposure (the street post holds about a quarter stop of the city's): their energy times this.
@export var zr_room_net_gain: float = 3.4
## The plate's lit interiors: the kit's furniture in this colour (not near-black), the warm light under the room `spill` BU down the
## facade at `spill_gain` in `spill_col`.
@export var zr_room_prop: Color = Color(0.2, 0.14, 0.11)
@export var zr_room_spill_bu: float = 4.5
@export var zr_room_spill_gain: float = 0.0
## Pass 5 (the room-label chips over the integrated street, BStreetView._draw_chip; the plate's labels are small, quiet signs):
## a chip is the room's word (BWords.node_word) in the caption size times `tag_font_k` with a kind-colour bar `tag_bar_px` wide at
## its left, `tag_pad_px` padding, on a panel at `tag_panel_a`; centred `tag_gap_px` over the room's open front (under it when
## another chip is there). The next rooms and the hovered one at full alpha; the others at `tag_quiet_a`.
@export var zr_net_tag_font_k: float = 0.85
@export var zr_net_tag_bar_px: float = 3.0
@export var zr_net_tag_pad_px: float = 4.0
@export var zr_net_tag_panel_a: float = 0.55
@export var zr_net_tag_gap_px: float = 3.0
@export var zr_net_tag_quiet_a: float = 0.6
## Pass 5 (designer, open: do all rooms show lit at the landing, as on the plate?): true opens every counted room not yet
## reachable (the AHEAD state) with its interior lit; false (the default, the ruling for now) keeps their walls shut until
## reachable. BStreetView.all_lit starts from it.
@export var zr_room_all_lit: bool = false
## Pass 3 (rooms the hero): each lit room's glow pool on the floor in front of it (the street at its door, the gallery floor
## under a section slot): `pool_bu` out from the opening, the room's width plus `pool_bu` across, `pool_lift_bu` over the
## floor, centred on the opening (radial, fall `pool_fall`; the inner half lights the room's floor), at `pool_gain` of the room's colour (a slot's at `zr_net_section_slot_pool_k` of that).
@export var zr_room_pool_bu: float = 3.5
@export var zr_room_pool_lift_bu: float = 0.3
@export var zr_room_pool_gain: float = 0.9
@export var zr_room_pool_fall: float = 1.6
## Pass 4 (the plate's lit interiors, not flat pastel boxes): the netrun rooms' kit in its lit-interior look
## (StreetRoomKit.interior_cfg; false = the NA-23 flat shell): the lit white `in_base` `in_tint_k` toward the kind colour; the
## back wall `in_back` (foot, top) of it with `in_wash` of the kind colour at its foot; side walls `in_side` (window, back);
## the ceiling `in_ceil`; the floor `in_floor` (window, back); the furniture `in_prop`; the lit props (screens) the kind colour
## times `in_lit_k`; a dark frame `in_frame` `in_frame_bu` wide. Light values before the room's energy.
@export var zr_room_in_on: bool = true
@export var zr_room_in_base: Color = Color(1.0, 0.92, 0.82)
@export var zr_room_in_tint_k: float = 0.6
@export var zr_room_in_back: Vector2 = Vector2(0.42, 0.14)
@export var zr_room_in_wash: float = 1.0
@export var zr_room_in_side: Vector2 = Vector2(0.07, 0.16)
@export var zr_room_in_ceil: float = 0.05
@export var zr_room_in_floor: Vector2 = Vector2(0.5, 0.3)
@export var zr_room_in_prop: Color = Color(0.012, 0.011, 0.014)
@export var zr_room_in_lit_k: float = 1.2
@export var zr_room_in_frame: Color = Color(0.01, 0.009, 0.012)
@export var zr_room_in_frame_bu: float = 0.22
@export var zr_room_spill_col: Color = Color(1.0, 0.78, 0.5)
## The warm lamp each lit room carries (OmniLight3D just outside its opening): range and energy.
@export var zr_room_light_range_bu: float = 7.0
@export var zr_room_light_energy: float = 2.0
## The shop band (BStreetRooms.shop_fronts, CityStreetRooms.show_shops; the plate's continuous lit storefronts at street level):
## storefronts `sb_side` in from each building's corners (none on a face under `sb_min`), the window `sb_h` tall from `sb_sill`,
## `sb_out` proud of the wall at `sb_window_k` of its colour; the fascia `sb_fascia` tall, `sb_fascia_white` toward white; the
## awning `sb_awning` deep dropping `sb_awning_drop` at `sb_awning_k`; the light pooled `sb_spill` out (`sb_spill_gain`);
## `sb_gain` the band's emission; the colours by building.
## Pass 2 (the plate's band is dense): each face split into bays about `bay` BU wide `bay_gap` apart, the colour stepping
## `bay_col_step` along the palette per bay, the signs picked by key x `bay_key_k` + bay; the window `window_white` toward white
## (a lit interior), poles at every `pole_every`-th bay, the sign rows on every `row_every`-th bay.
@export var zr_sb_bay_bu: float = 3.2
@export var zr_sb_bay_gap_bu: float = 0.25
@export var zr_sb_bay_col_step: int = 3
@export var zr_sb_bay_key_k: int = 16
@export var zr_sb_window_white: float = 0.15
@export var zr_sb_pole_every: int = 2
@export var zr_sb_row_every: int = 2
## Pass 2: frontage lots with no building (not streets) get a low shop pavilion (`infill`): the lot inset `infill_inset_bu`,
## `infill_h_bu` tall, `infill_depth_bu` deep behind its storefront, walls `infill_col`.
@export var zr_sb_infill: bool = true
@export var zr_sb_infill_inset_bu: float = 0.8
@export var zr_sb_infill_h_bu: float = 4.4
@export var zr_sb_infill_depth_bu: float = 4.0
@export var zr_sb_infill_col: Color = Color(0.07, 0.055, 0.075)
## Pass 3: a frontage building standing more than `setback_bu` back from the lot's street edge gets a shop strip in its
## forecourt (the gap less `setback_gap_bu` deep, at most zr_sb_infill_depth_bu); 0 = off.
@export var zr_sb_setback_bu: float = 3.0
@export var zr_sb_setback_gap_bu: float = 0.8
@export var zr_sb_side_bu: float = 0.25
@export var zr_sb_min_bu: float = 1.5
@export var zr_sb_sill_bu: float = 0.1
@export var zr_sb_h_bu: float = 2.2
@export var zr_sb_out_bu: float = 0.06
@export var zr_sb_window_k: float = 1.0
@export var zr_sb_fascia_bu: float = 0.7
@export var zr_sb_fascia_white: float = 0.6
## The fascia board behind its word at `board_k` of the shop's colour; the letters `letter_k` of the fascia's height.
@export var zr_sb_board_k: float = 0.5
## The shop band's blade signs (`blade_in` from the shop's right end, standing `blade_out` from the wall, `blade_h` tall, `blade_gap`
## over the fascia) and its poles (`pole_out` from the wall at each shop's left end, `pole_h` tall, `pole_w` thick, `pole_col`) with
## `wires` sagging wires `wire_gap` apart (`wire_sag` at mid span, `wire_seg` segments, `wire_w` thick; none over `wire_max`).
@export var zr_sb_blade_in_bu: float = 0.5
@export var zr_sb_blade_out_bu: float = 1.0
@export var zr_sb_blade_h_bu: float = 2.6
@export var zr_sb_blade_gap_bu: float = 0.5
@export var zr_sb_pole_out_bu: float = 2.2
@export var zr_sb_pole_h_bu: float = 5.5
@export var zr_sb_pole_w_bu: float = 0.14
@export var zr_sb_pole_col: Color = Color(0.03, 0.03, 0.04)
@export var zr_sb_wires: int = 2
@export var zr_sb_wire_gap_bu: float = 0.35
@export var zr_sb_wire_sag_bu: float = 0.6
@export var zr_sb_wire_seg: int = 6
@export var zr_sb_wire_w_bu: float = 0.05
@export var zr_sb_wire_max_bu: float = 12.0
## The netrun street's facades (building uniforms held over the street look's): the pink street wash and the floor bands off.
@export var zr_net_building: Dictionary = {"wash_gain": 0.0, "band_emit": 0.0}
@export var zr_sb_letter_k: float = 0.75
## The shop band's second sign row (golden plate hq_rebel_cell_decision: 2-3 stacked rows of signs over the storefronts): a lit
## board with a small neon word on each of these floors, `row_w_k` of the shop's width, `row_h_bu` tall, `row_lift_bu` over the
## floor line, standing `row_out_bu` out from the wall, the board at `row_board_k` of its colour.
@export var zr_sb_row_floors: PackedInt32Array = PackedInt32Array([1, 2])
@export var zr_sb_row_w_k: float = 0.55
@export var zr_sb_row_h_bu: float = 0.9
@export var zr_sb_row_lift_bu: float = 0.4
@export var zr_sb_row_out_bu: float = 0.35
@export var zr_sb_row_board_k: float = 0.45
## Sidewalk kiosks / stalls: a lit box in front of every `kiosk_every`-th shop (by its key; 0 none), `kiosk_out_bu` out from the
## wall, `kiosk_w_bu` wide, `kiosk_d_bu` deep, `kiosk_h_bu` tall.
@export var zr_sb_kiosk_every: int = 2
@export var zr_sb_kiosk_out_bu: float = 1.0
@export var zr_sb_kiosk_w_bu: float = 1.0
@export var zr_sb_kiosk_d_bu: float = 0.7
@export var zr_sb_kiosk_h_bu: float = 1.1
@export var zr_sb_awning_bu: float = 0.7
@export var zr_sb_awning_drop_bu: float = 0.3
@export var zr_sb_awning_k: float = 0.45
@export var zr_sb_spill_bu: float = 4.5
@export var zr_sb_spill_gain: float = 1.0
## Pass 5 (the plate's sidewalk pools: soft warm-white light, tinted only slightly by each storefront): the pool's colour is
## `pool_col` with `pool_tint` of the storefront's colour, faded in over `pool_soft` of its length at both ends (street_glow
## edge_soft) and along its depth with `pool_fall` (street_glow fall). Replaces pass 4's zr_sb_spill_white.
@export var zr_sb_pool_col: Color = Color(1.0, 0.86, 0.7)
@export var zr_sb_pool_tint: float = 0.18
@export var zr_sb_pool_soft: float = 0.35
@export var zr_sb_pool_fall: float = 1.6
## Pass 3 (the shop row's light as one lit sidewalk band): each storefront's pool runs `spill_join_bu` past both its ends, over
## the gaps between bays and buildings.
@export var zr_sb_spill_join_bu: float = 1.4
@export var zr_sb_gain: float = 3.0
@export var zr_sb_cols: PackedColorArray = PackedColorArray([Color(1.0, 0.62, 0.25), Color(1.0, 0.22, 0.6), Color(0.2, 0.78, 1.0),
	Color(1.0, 0.8, 0.3), Color(0.62, 0.42, 1.0), Color(0.35, 1.0, 0.55), Color(1.0, 0.35, 0.3)])
## The netrun street's upper floors (building shader win_top_fade / win_top_keep; the plate reads as a band, the eye on the street and
## the rooms): window rows from x over y rows lose their lit windows down to `keep`.
@export var zr_net_win_top_fade: Vector2 = Vector2(6.0, 6.0)
@export var zr_net_win_top_keep: float = 0.2
## The netrun street's post exposure (the plate's value band: median about 0.17); 0 = the street route look's DECISION exposure.
@export var zr_net_exposure: float = 1.32
## Pass 3 (seed 11's green / teal cast: the Solace hotspots' neon haze, drawn after the post, over the ground behind the
## frontage): the netrun look keeps `haze_k` of the neon haze (fewer lit veils, darker upper city) and takes `haze_green_pull`
## of its green over red and blue back (city_neon_haze net_k / green_pull). 1, 0 = the city's own.
@export var zr_net_haze_k: float = 0.7
@export var zr_net_haze_green_pull: float = 0.9
## Pass 3 (the plate's dark upper city, darks toward its 32%): faces more than x BU behind the frontage line keep z of their lit
## light, reached over y BU (city_building deep_dim); w 0 = off. The frontage itself never dims (the ruling).
@export var zr_net_deep_dim: Vector4 = Vector4(145.0, 218.0, 0.55, 1.0)
## The lamp pools on the apron (CityStreetRooms.show_apron): `pool` BU across under each curb light, `pool_gain` its light.
@export var zr_net_pool_bu: float = 4.0
@export var zr_net_pool_gain: float = 0.6
## The section's parts (CityStreetRooms.show_section): the road slab `slab` thick (its cut face in `poche`), the cut reaching `over`
## BU over grade (the ground's own relief) with a face reach of `eps`; rails at shares `rails` of the upper floor (wall colour times
## `rail_k`), the dashed platform edge `edge` BU wide, lamps and pipes `proud` off the wall, pipes at shares `pipes` of the wall's
## height, `pipe` thick at `pipe_k`; the drop wall and lower floor at `drop_k`; an opening every `open_every` lamp pitches, `open_w_k`
## of a pitch wide and `open_h_k` of the drop tall at `open_k`; the underground room slots at `room_k` (sides `side_k`); the gains.
@export var zr_net_section_slab_bu: float = 0.6
@export var zr_net_section_poche: Color = Color(0.2, 0.18, 0.22)
@export var zr_net_section_over_bu: float = 3.0
@export var zr_net_section_eps_bu: float = 0.001
@export var zr_net_section_rails: PackedFloat32Array = PackedFloat32Array([0.35, 0.45, 0.6, 0.7])
@export var zr_net_section_rail_k: float = 2.5
@export var zr_net_section_edge_bu: float = 0.25
@export var zr_net_section_proud_bu: float = 0.05
@export var zr_net_section_pipes: PackedFloat32Array = PackedFloat32Array([0.55, 0.62])
@export var zr_net_section_pipe_bu: float = 0.18
@export var zr_net_section_pipe_k: float = 2.0
@export var zr_net_section_drop_k: float = 0.7
@export var zr_net_section_open_every: int = 1
@export var zr_net_section_open_w_k: float = 0.45
@export var zr_net_section_open_h_k: float = 0.5
@export var zr_net_section_open_k: float = 0.14
@export var zr_net_section_room_k: float = 1.4
@export var zr_net_section_side_k: float = 0.7
@export var zr_net_section_gain: float = 0.32
@export var zr_net_section_lit_gain: float = 1.6
## The underground room slots' light against the street rooms' (zr_room_net_gain): the lower tiers read quieter than the street.
@export var zr_net_section_slot_k: float = 0.9
## Pass 3: a slot room's glow pool on the gallery floor (zr_room_pool_gain times this) and whether its screens / lamps glow.
@export var zr_net_section_slot_pool_k: float = 0.7
@export var zr_net_section_slot_glow: bool = true
## The underground slots as recessed rooms (the plate's lit cutaways below grade): `slot_depth_k` of zr_room_depth_bu deep (side
## walls read in perspective), the kit colour mixed `slot_warm_k` toward the warm interior `slot_warm` (not toward white).
@export var zr_net_section_slot_depth_k: float = 1.8
@export var zr_net_section_slot_warm: Color = Color(1.0, 0.72, 0.42)
@export var zr_net_section_slot_warm_k: float = 0.1
## The apron in front of the street (CityStreetRooms.show_apron): the paving `apron_lift` over grade, the sidewalk along the curb
## `walk` wide and `walk_rise` higher, the curb line colour, curb lights `lamp` BU long every zr_net_section_lamp_bu.
@export var zr_net_apron_lift_bu: float = 0.12
@export var zr_net_walk_bu: float = 2.4
@export var zr_net_walk_rise_bu: float = 0.15
@export var zr_net_lamp_bu: float = 0.5
@export var zr_net_curb_col: Color = Color(0.35, 0.3, 0.45)
## Its colours: the tier wall, the floors, the lamps, the yellow curb stripe.
@export var zr_net_section_wall: Color = Color(0.15, 0.11, 0.13)
@export var zr_net_section_floor: Color = Color(0.16, 0.12, 0.1)
@export var zr_net_section_lamp: Color = Color(1.0, 0.9, 0.7)
@export var zr_net_section_stripe: Color = Color(0.95, 0.75, 0.15)
## Art (netrun plate pass 10, the lower third as two tiers with light and depth): the tunnel tier's back wall recessed `recess` BU
## under the road (the slab's lip hides its top; the ceiling under the slab `ceil_k` of the wall colour), a lit ceiling strip
## `strip` BU tall hung under the lip, lamp sprites `lamp_sz` BU every `lamp_pitch` BU on it, each lamp's pool `tpool` BU across on
## the platform floor (street_glow, `pool_gain`).
@export var zr_net_section_recess_bu: float = 3.0
@export var zr_net_section_ceil_k: float = 0.5
@export var zr_net_section_strip_bu: float = 0.3
@export var zr_net_section_strip: Color = Color(0.42, 0.38, 0.32)
@export var zr_net_section_lamp_pitch_bu: float = 7.0
@export var zr_net_section_lamp_sz_bu: float = 0.55
@export var zr_net_section_tpool_bu: float = 4.5
@export var zr_net_section_tpool: Color = Color(1.0, 0.8, 0.55)
@export var zr_net_section_pool_gain: float = 0.55
## The halo round each tunnel lamp, opening and road lamp head: `halo_k` of its size (street_glow, radial).
@export var zr_net_section_halo_k: float = 3.0
## The tier floors (street_floor): the lower tier's floor colour (a dark room), and per floor (`refl_u` the tunnel platform, `refl_l`
## the lower tier) x the puddles' reflection gain of its lights, y the reflection length BU, z the puddle cover (noise threshold,
## higher = fewer), w the tile size BU.
@export var zr_net_section_floor_low: Color = Color(0.022, 0.017, 0.016)
@export var zr_net_floor_refl_u: Vector4 = Vector4(0.12, 2.5, 0.52, 1.5)
@export var zr_net_floor_refl_l: Vector4 = Vector4(0.35, 4.0, 0.5, 1.5)
## The frontage band fade over the frontage block's whole depth (to the next street behind, counted in the fixture) instead of
## zr_net_band_fade_depth_bu.
@export var zr_net_band_fade_block: bool = true
## The netrun plate view's post overrides (city_post uniforms held by the fixture; {} = the look's own): a gentler contrast curve
## lifting the mids, a softer highlight knee (no clipped whites), a lighter bloom. Pass 5 (crispness: the plate is crisp): no
## chromatic aberration (`aaa_ca`), no film grain (`aaa_grain`); the wet reflection without its column jitter (`aaa_wr_bokeh`.w),
## less mip blur along its streaks (`aaa_wr_rough`.w) and its hit bisected (`aaa_wr_refine` steps), so it no longer jumps in
## horizontal bands (the ghosting under the shop row).
@export var zr_net_post: Dictionary = {"aaa_contrast": Vector2(0.92, 0.18), "aaa_knee": Vector3(0.6, 0.88, 0.22), "aaa_bloom_w": Vector3(0.08, 0.07, 0.05),
	"aaa_ca": Vector3.ZERO, "aaa_grain": Vector2.ZERO, "aaa_wr_bokeh": Vector4(60.0, 0.8, 0.5, 0.0), "aaa_wr_rough": Vector4(0.03, 0.3, 0.5, 0.2),
	"aaa_wr_refine": 6}
## Pass 5 (crispness): the G1 2D finish on the netrun view's picture (city_finish, the tex's material): its tilt-shift blur px,
## edge colour fringe px, grain and scanlines times x, y, z, w (1 = the finish's own; the vignette is kept). Held by
## CityNetrunPlate while the plate shows and given back on clear.
@export var zr_net_finish_k: Vector4 = Vector4.ZERO
## The lower tier: darker (`low_k` on top of drop_k), warm openings (`warm_open`, times open_k; a pool `open_pool_k` of it on the
## floor), stairs down from the platform edge at `stair_at` of the section (`stair_w` BU wide, a riser every `stair_rise` BU, a run
## `stair_run_k` of the drop, treads `stair_col`, risers `stair_riser_k` of it, lit rails `stair_rail`).
@export var zr_net_section_low_k: float = 0.6
## Pass 2, the lower tier as the plate's lit gallery: a lit walkway strip `low_walk_bu` wide along the foot of the drop wall
## (`low_walk`), a lit ceiling strip `low_strip_bu` tall along the drop's top (`low_strip`) with lamps every `low_lamp_pitch_bu`
## (0 width = none).
@export var zr_net_section_low_walk_bu: float = 2.2
@export var zr_net_section_low_walk: Color = Color(0.16, 0.11, 0.08)
@export var zr_net_section_low_strip_bu: float = 0.3
@export var zr_net_section_low_strip: Color = Color(0.55, 0.42, 0.3)
@export var zr_net_section_low_lamp_pitch_bu: float = 6.0
@export var zr_net_section_warm_open: Color = Color(1.0, 0.62, 0.3)
@export var zr_net_section_open_pool_k: float = 0.25
## Pass 3, the lower gallery as furnished bays, not a picket fence (CityStreetRooms.show_section; each bay hashed from its
## index and the section's length, CityStreetRooms.gal_hash): `gal_gap_share` of the bays left dark; a lit bay `gal_w_k`
## (min, max) of its width and `gal_h_k` of its height, its light `gal_warm_k` (min, max) of warm_open, `gal_cool_share` of them
## in `gal_cool` instead; a dark counter `gal_counter_k` of its height, a shutter down `gal_shutter_k` (min, max) of it on
## `gal_shutter_share` of them, a lit sign `gal_sign_h_bu` tall over `gal_sign_share` of them (the shop band's colours, at
## `gal_sign_k`); dark piers `gal_pier_w_bu` wide between bays; a dark rail `gal_rail_bu` high along the walkway's edge;
## one bright glass block per run near the section's middle, `gal_glass_w_bu` wide in `gal_glass` with mullions every
## `gal_mullion_bu` (all dark-coloured parts in `gal_dark`).
@export var zr_net_gal_gap_share: float = 0.18
@export var zr_net_gal_w_k: Vector2 = Vector2(0.7, 1.3)
@export var zr_net_gal_h_k: Vector2 = Vector2(0.6, 1.0)
@export var zr_net_gal_warm_k: Vector2 = Vector2(0.6, 1.25)
@export var zr_net_gal_cool_share: float = 0.25
@export var zr_net_gal_cool: Color = Color(0.4, 0.62, 0.78)
@export var zr_net_gal_counter_k: float = 0.3
@export var zr_net_gal_shutter_share: float = 0.35
@export var zr_net_gal_shutter_k: Vector2 = Vector2(0.25, 0.55)
@export var zr_net_gal_shutter: Color = Color(0.1, 0.085, 0.09)
@export var zr_net_gal_sign_share: float = 0.5
@export var zr_net_gal_sign_h_bu: float = 0.35
@export var zr_net_gal_sign_k: float = 0.7
@export var zr_net_gal_pier_w_bu: float = 0.5
@export var zr_net_gal_rail_bu: float = 1.0
@export var zr_net_gal_glass_w_bu: float = 6.0
@export var zr_net_gal_glass: Color = Color(0.24, 0.38, 0.44)
@export var zr_net_gal_mullion_bu: float = 1.3
@export var zr_net_gal_dark: Color = Color(0.02, 0.018, 0.022)
## Pass 4 (a bay is a lit interior with depth, as the plate's gallery rooms): each lit bay a shallow box `gal_depth_bu` out
## from the drop wall: its back wall zr_room_in_base `gal_back` (foot, top) of it, `gal_tint_k` toward the bay's hue (warm or
## cool), its floor `gal_floor_k` and side walls `gal_side_k` of the back's foot, a roof slab `gal_roof`, dark frame bars
## `gal_frame_bu` wide (gal_dark) round its open front.
@export var zr_net_gal_depth_bu: float = 1.0
@export var zr_net_gal_back: Vector2 = Vector2(0.22, 0.1)
@export var zr_net_gal_tint_k: float = 0.45
@export var zr_net_gal_floor_k: float = 0.8
@export var zr_net_gal_side_k: float = 0.35
@export var zr_net_gal_roof: Color = Color(0.07, 0.065, 0.07)
@export var zr_net_gal_frame_bu: float = 0.12
## Pass 4 (the plate's shopfronts: a bright interior behind glass in a dark frame): the window zr_room_in_base lerped
## `sb_in_white` from the shop colour at its foot, `sb_in_top` of that at its top; dark mullions `sb_mullion_bu` wide at its
## ends and under the fascia, a dark counter `sb_counter_k` of its height, a glass sheen stripe `sb_sheen_w_k` of the
## window wide lerped `sb_sheen_k` toward white.
@export var zr_sb_in_white: float = 0.8
@export var zr_sb_in_top: float = 0.55
@export var zr_sb_mullion_bu: float = 0.14
@export var zr_sb_counter_k: float = 0.26
@export var zr_sb_sheen_w_k: float = 0.12
@export var zr_sb_sheen_k: float = 0.35
## Pass 4: the rooms' glass sheen: a diagonal stripe `sheen_w_k` of the opening wide on the open front, additive at `sheen_gain`.
@export var zr_room_sheen_w_k: float = 0.14
@export var zr_room_sheen_gain: float = 0.18
## Pass 4, a park on the frontage (CityNetrunPlate.park_inputs, CityStreetRooms.show_park; no shop pavilions on park lots): a
## hedge `park_hedge_h_bu` tall and `park_hedge_d_bu` deep `park_hedge_in_bu` inside the lot's street edge (`park_hedge`), a
## dark railing `park_rail_bu` high in front of it with posts every `park_post_bu`; a lit path `park_path_w_bu` wide and
## `park_path_bu` long into every `park_path_every`-th lot (a gap in the hedge, `park_path` at `park_path_gain`); a path lamp
## per lot (`park_lamp_h_bu` tall, its head `park_lamp`, a pool `park_pool_bu` across at `park_pool_gain`); a kiosk on every
## `park_kiosk_every`-th lot (the shop band's kiosk); over an underground plaza / subway room, an entrance at the street edge
## (`park_ent_w_bu` wide, `park_ent_d_bu` deep, `park_ent_h_bu` tall, a lit sign `park_ent_sign` and a lit stairwell).
@export var zr_net_park_on: bool = true
## Pass 5 (the park street, seed 5 C2, read half black: light the park itself, keep it a park): the park lots up to
## `park_depth_lots` deep behind the frontage are dressed too (the deeper ones without hedge, rail, kiosk or entrance); every
## park lot gets path lamps at `park_in_lamps` (x along, y into the lot, shares of a lot) with their pools, a lit cross path
## along the lot `park_cross_at` of a lot in (0 = none); every `park_pav_every`-th lot (by key; 0 = none) a pavilion at the
## lot's middle (`park_pav` x wide, y deep, z tall): dark posts and roof, a lit fascia round the roof in `park_pav_col` and a
## pool `park_pav_pool_k` of the lot under it.
@export var zr_net_park_depth_lots: int = 2
## Pass 5: a park lamp's head `park_head_bu` across (a small warm light, not a sign-sized panel); a park entrance at least
## `park_ent_gap_bu` along the curb from the last one kept (plaza / subway rows under a park put one over each room).
@export var zr_net_park_head_bu: float = 0.25
@export var zr_net_park_ent_gap_bu: float = 30.0
@export var zr_net_park_in_lamps: PackedVector2Array = PackedVector2Array([Vector2(0.75, 0.6)])
@export var zr_net_park_cross_at: float = 0.6
@export var zr_net_park_pav_every: int = 4
@export var zr_net_park_pav: Vector3 = Vector3(2.6, 2.0, 2.0)
@export var zr_net_park_pav_col: Color = Color(1.0, 0.8, 0.55)
@export var zr_net_park_pav_pool_k: float = 0.9
## Pass 4, a sloped street (the street's own road rising off the plate's flat section cut the frame as diagonal slabs): when the
## ground the section spans rises more than `slope_cut_bu` over the cut's usual top, the cut also takes the run's own street
## (from the curb to `slope_street_k` of a lot toward the frontage) and a flat deck `slope_deck` stands at the curb grade there.
@export var zr_net_slope_cut_bu: float = 1.0
@export var zr_net_slope_street_k: float = 0.92
@export var zr_net_slope_deck: Color = Color(0.035, 0.032, 0.04)
@export var zr_net_park_hedge: Color = Color(0.025, 0.05, 0.03)
@export var zr_net_park_hedge_h_bu: float = 0.8
@export var zr_net_park_hedge_d_bu: float = 0.6
@export var zr_net_park_hedge_in_bu: float = 0.7
@export var zr_net_park_rail_bu: float = 1.0
@export var zr_net_park_post_bu: float = 1.6
@export var zr_net_park_path_w_bu: float = 1.8
@export var zr_net_park_path_bu: float = 7.0
@export var zr_net_park_path_every: int = 2
@export var zr_net_park_path: Color = Color(0.55, 0.48, 0.36)
@export var zr_net_park_path_gain: float = 0.9
@export var zr_net_park_lamp_h_bu: float = 3.0
@export var zr_net_park_lamp: Color = Color(1.0, 0.86, 0.62)
@export var zr_net_park_pool_bu: float = 5.0
@export var zr_net_park_pool_gain: float = 0.6
@export var zr_net_park_kiosk_every: int = 3
@export var zr_net_park_ent_w_bu: float = 2.6
@export var zr_net_park_ent_d_bu: float = 1.6
@export var zr_net_park_ent_h_bu: float = 2.4
@export var zr_net_park_ent_sign: Color = Color(0.25, 0.7, 1.0)
## Pass 3, the underground slots dressed by build's under_kind (CityStreetRooms.show_section): a lintel `under_lintel_bu` tall
## over the slot's opening in the kind's trim colour (`under_trim`, times `under_trim_k`): subway tiled jambs `under_jamb_bu`
## wide either side; utility the lintel in hazard stripes `under_stripe_bu` long; basement a bulb `under_bulb_bu` across over the
## middle; plaza a lit canopy `under_canopy_bu` out toward the camera. A kind not listed: no surround.
@export var zr_net_under_trim: Dictionary = {"subway": Color(0.82, 0.8, 0.7), "utility": Color(1.0, 0.68, 0.12),
	"basement": Color(0.5, 0.3, 0.2), "plaza": Color(0.5, 0.82, 1.0)}
@export var zr_net_under_trim_k: float = 0.55
@export var zr_net_under_lintel_bu: float = 0.45
@export var zr_net_under_jamb_bu: float = 0.3
@export var zr_net_under_stripe_bu: float = 0.5
@export var zr_net_under_bulb_bu: float = 0.35
@export var zr_net_under_canopy_bu: float = 1.4
@export var zr_net_section_stair_at: float = 0.4
@export var zr_net_section_stair_w_bu: float = 2.4
@export var zr_net_section_stair_rise_bu: float = 0.6
@export var zr_net_section_stair_run_k: float = 0.9
@export var zr_net_section_stair_col: Color = Color(0.2, 0.17, 0.21)
@export var zr_net_section_stair_riser_k: float = 0.45
@export var zr_net_section_stair_rail: Color = Color(1.0, 0.72, 0.4)
## The road's lamp posts along the near curb (CityStreetRooms.show_section): every `pitch` BU, `in` BU onto the road from the curb,
## `h` BU tall, `w` BU thick, an arm `arm` BU out over the road, a lit head `head` BU long, a pool `pool` BU across on the road
## (`pool_k` of the lamp colour).
@export var zr_net_post_pitch_bu: float = 9.0
@export var zr_net_post_in_bu: float = 0.4
@export var zr_net_post_h_bu: float = 5.0
@export var zr_net_post_w_bu: float = 0.18
@export var zr_net_post_arm_bu: float = 1.8
@export var zr_net_post_head_bu: float = 0.8
@export var zr_net_post_pool_bu: float = 7.0
@export var zr_net_post_pool_k: float = 1.0
@export var zr_net_post_col: Color = Color(0.05, 0.045, 0.06)
@export var zr_net_post_lamp: Color = Color(1.0, 0.86, 0.62)
## The wet road's reflections of the shop band (CityStreetRooms.show_shops): broken streaks `refl` BU out from the wall starting
## `refl_from` BU out, in `refl_segs` pieces each `refl_fill` filled, `refl_w_k` of the shop's face wide, street_glow `refl_gain`.
@export var zr_sb_refl_bu: float = 9.0
@export var zr_sb_refl_from_bu: float = 2.0
@export var zr_sb_refl_segs: int = 6
@export var zr_sb_refl_fill: float = 0.7
@export var zr_sb_refl_w_k: float = 0.22
@export var zr_sb_refl_gain: float = 0.5
## The post's wet reflection (city_post aaa_wr_march / aaa_wr_shape) held in the netrun plate view (0 = the look's own).
@export var zr_net_wr_march: Vector4 = Vector4(0.004, 1.12, 0.85, 1.0)
@export var zr_net_wr_shape: Vector4 = Vector4(0.03, 0.3, 1.2, 0.6)
## The street rooms furnished at frame size (CityStreetRooms._room_glows): a screen `screen_w` x `screen_h` BU, `screen_y` over
## the floor, `screen_at` of the half width off centre on the back wall, lit `screen_gain` with a halo; a desk lamp's spot `desk_r`
## BU on the floor; halos and spot street_glow `glow_gain`.
@export var zr_room_screen: Color = Color(0.35, 0.85, 1.0)
@export var zr_room_screen_w_bu: float = 1.3
@export var zr_room_screen_h_bu: float = 0.8
@export var zr_room_screen_y_bu: float = 1.0
@export var zr_room_screen_at: float = 0.35
@export var zr_room_screen_gain: float = 1.6
@export var zr_room_desk_lamp: Color = Color(1.0, 0.72, 0.4)
@export var zr_room_desk_r_bu: float = 1.4
@export var zr_room_glow_gain: float = 1.0
## The frontage band read (the plate's roofs mid-frame, the skyline dark behind): building facades within `band_fade_depth` BU
## behind the frontage line fade toward `band_fade_keep` from `band_fade_floors` floors over the street's grade over
## `band_fade_len` floors (city_building band_fade; 0 depth = off). Off since pass 2 (designer: tall buildings run off the
## top of the frame, no cut and no fade).
@export var zr_net_band_fade_floors: float = 8.0
@export var zr_net_band_fade_len: float = 4.0
@export var zr_net_band_fade_keep: float = 0.08
@export var zr_net_band_fade_depth_bu: float = 0.0
## Roof props on the lower frontage buildings (CityStreetRooms.show_roofs): on buildings at most `roof_max_floors` tall, a water
## tank (`tank_r` radius, `tank_h` tall on `tank_leg` legs) and a rooftop room (`hut` w, d, h BU) with a lit window and a lamp pool.
@export var zr_net_roof_max_floors: float = 12.0
@export var zr_net_tank_r_bu: float = 0.7
@export var zr_net_tank_h_bu: float = 1.3
@export var zr_net_tank_leg_bu: float = 0.7
@export var zr_net_tank_col: Color = Color(0.13, 0.085, 0.06)
@export var zr_net_tank_rim: Color = Color(0.9, 0.55, 0.3)
@export var zr_net_hut: Vector3 = Vector3(2.0, 1.8, 1.6)
@export var zr_net_hut_col: Color = Color(0.05, 0.045, 0.06)
@export var zr_net_hut_win: Color = Color(1.0, 0.75, 0.45)
@export var zr_net_hut_gain: float = 1.4
## The game's netrun screen draws the plate view on build's straight street run (RC3 gs.street_run(): BStreetView with
## CityNetrunPlate); false = the frontage_pose path on the street polyline.
@export var zr_net_plate_on: bool = true
## Art owns the build's under_kind -> room kit kind mapping (RC3 street_run underground rooms; StreetRoomKit kinds).
@export var zr_net_under_kits: Dictionary = {"basement": "terminal", "subway": "server_rack", "utility": "router", "plaza": "mainframe"}
## Art (the integrated netrun street, B-106 / B-107; BStreetRooms, CityStreetRooms): each room is our 3D room kit in its own drawn
## building, cut away as seen from the street camera. A street room is a box on its building's ground-floor storefront (the wall
## facing the room's street lot): `zr_room_floors` floors of zr_floor_bu tall, standing `zr_room_sill_bu` over the building's
## base, at most `zr_room_w_bu` wide (the face less `zr_room_side_bu` a side), `zr_room_depth_bu` deep (at most
## `zr_room_depth_share` of the building's depth), its open front `zr_room_inset_bu` inside the wall. An underground room
## (RC2) is the box from its depth_bu below grade up to `zr_room_grade_bu` under grade over its cell (less zr_room_side_bu a
## side); its kit takes the bottom zr_room_floors floors, the shaft above is the section.
@export var zr_room_floors: float = 3.0
@export var zr_room_sill_bu: float = 0.12
@export var zr_room_w_bu: float = 7.0
@export var zr_room_side_bu: float = 0.3
@export var zr_room_depth_bu: float = 3.6
@export var zr_room_depth_share: float = 0.7
@export var zr_room_inset_bu: float = 0.06
@export var zr_room_grade_bu: float = 0.04
## The cut (shaders/city/street_room_cut.gdshaderinc): a city pixel whose view ray goes on into an open room's box is cut when it
## stands at most `zr_room_reach_bu` in front of the box (a street room: its own front wall only), `zr_room_ug_reach_bu` for an
## underground room (the whole foreground over it goes transparent); a ring `zr_room_rim_bu` wide round the box glows in the
## room's ring colour at `zr_room_rim_gain`; `zr_room_dither_px` is the cell of the opening / closing wall's dither.
@export var zr_room_reach_bu: float = 0.9
@export var zr_room_ug_reach_bu: float = 60.0
@export var zr_room_rim_bu: float = 0.1
@export var zr_room_rim_gain: float = 1.5
@export var zr_room_dither_px: float = 3.0
## A street room seen past another building (the in-street camera looks down the street): a pixel on a view ray into the open
## room between `zr_room_xray_bu.x` and `.y` BU in front of it is cut too (the occluder opens on the room; the room's own wall
## keeps the exact face cut). Vector2.ZERO: off (shipped off: tried at (1.5, 80), the boxes read as floating blocks carved into
## the towers in front, not as rooms; the pose's facing rule, zr_to_net_face_min, does the job instead).
@export var zr_room_xray_bu: Vector2 = Vector2.ZERO
## The room kit's light by ring state (StreetRoomKit energy): the current room and the options, the walked rooms (visited dim),
## the hovered option (pick B), and how far a walked room's colour turns to ours (B-107: the room turns our colour once won).
@export var zr_room_energy_lit: float = 0.9
@export var zr_room_energy_walked: float = 0.45
@export var zr_room_energy_hover: float = 1.25
@export var zr_room_ours_k: float = 0.65
## An underground room's shaft walls (the section above its kit, up to grade): the kit colour times this.
@export var zr_room_shaft_k: float = 0.35
## The links (CityStreetRooms): 3D lines on the road along the netrun street from room to room, `zr_link_w_bu` wide
## (`zr_link_w_hi_bu` for the walked path and the hovered link), `zr_link_lift_bu` over the ground, siblings `zr_link_lane_bu`
## apart across the road, ahead links dashed `zr_link_dash_bu` (on / off), `zr_link_gain` emission.
@export var zr_link_w_bu: float = 0.22
@export var zr_link_w_hi_bu: float = 0.36
@export var zr_link_lift_bu: float = 0.06
@export var zr_link_lane_bu: float = 0.42
@export var zr_link_dash_bu: float = 0.7
@export var zr_link_gain: float = 1.6
## The MAINFRAME sign (B-107: the real MAINFRAME shop, only inside Rebel Cell territory): letters `zr_mf_letter_bu` tall on a board
## `zr_mf_pad_bu` round them, `zr_mf_gap_bu` over the room's opening, `zr_mf_off_bu` off the wall.
@export var zr_mf_letter_bu: float = 0.55
@export var zr_mf_pad_bu: float = 0.18
@export var zr_mf_gap_bu: float = 0.2
@export var zr_mf_off_bu: float = 0.08
## The street signage words (CityStreetPlan.fascia_text; B-107: the generic words "should never pass a critical eye"): a curated,
## Solace-district pool set in content/config/city_config.tres; `zr_sign_small` the small shop boards (OPEN, MENU ...).
@export var zr_sign_words: PackedStringArray = PackedStringArray()
@export var zr_sign_small: PackedStringArray = PackedStringArray()
## The Campaign B street's light (CityZoomToRun.dress -> CityZoomStreet.light, the post look only): zr_* key -> value used instead of the shared one, so the final street on a real lot reads
## (designer 2026-11-16: "final street view will adjust the lighting to be pleasing"). The netrun (A) street keeps the shared values. Tuned so the lit shop row reads warm against a cool
## blue-violet sky: a lower black point (no crushed murk), a cool fog that layers the far towers, a cooler sky ramp; zr_stage_rows 0: no widened road (the camera stands in the real street).
@export var zr_b_street_light: Dictionary = {"zr_fog_max": 0.45, "zr_fog_d_bu": 180.0, "zr_far_dim": 0.2, "zr_stage_rows": 0, "zr_black": Vector2(0.05, 0.45), "zr_fog_color": Color(0.16, 0.13, 0.3), "zr_sky_zenith": Color(0.06, 0.07, 0.2), "zr_sky_mid": Color(0.13, 0.12, 0.3), "zr_sky_horizon": Color(0.3, 0.22, 0.42)}
## Round 7 motion pass: neon sign flicker (CityZoomFlicker; shaders/lib/zr_flicker.gdshaderinc). Street set: `share` of the neon signs flicker; per sign per `slot_s` seconds one event at most: a dip with
## probability `p_dip` (to 1 - `depth`, `dip_s` long) or, rarely (`p_dead`), one letter in `dead_frac` drops to 1 - `dead_depth`. The City band uses the slower `zr_flick_city_*` set (no dead letters).
## At most one event per slot and the slot is never under 0.5 s: no strobe (photosensitivity). `zr_flick_on` false, or reduce motion with `zr_flick_reduce_off`, or a frozen capture: no flicker at all.
@export var zr_flick_on: bool = true
@export var zr_flick_reduce_off: bool = true
@export var zr_flick_share: float = 0.3
@export var zr_flick_p_dip: float = 0.3
@export var zr_flick_p_dead: float = 0.1
@export var zr_flick_depth: float = 0.45
@export var zr_flick_dead_depth: float = 0.85
@export var zr_flick_dead_frac: float = 0.3
@export var zr_flick_dip_s: float = 0.14
@export var zr_flick_slot_s: float = 1.0
@export var zr_flick_city_share: float = 0.2
@export var zr_flick_city_slot_s: float = 2.5
@export var zr_flick_city_dip_s: float = 0.4
@export var zr_flick_city_depth: float = 0.3
## Deterministic capture (`CityView3D.zr_freeze`): the motion clock, rain, traffic and the post time stand still so two renders of one pose are bit-identical.
@export var zr_freeze: bool = false

## The quality tier for a Settings.city_quality value (-1 = default).
func tier_for(city_quality: int) -> int:
	if city_quality < 0:
		return quality_default
	return clampi(city_quality, 0, quality_render_scale.size() - 1)


# ---------------------------------------------------------------- art lane B: the netrun street's motion (zr_mo_*)

## Art lane B (transitions v6, B-107; CityZoomMotion / BStreetMotion): the netrun street camera's moves on the real netrun screen,
## view only. Node zoom (the street wide <-> a close framing of the current node, and back): the frame `zr_mo_node_zoom` x narrower
## on the node's room, tilted `zr_mo_node_tilt_deg` further down, over `zr_mo_node_s` seconds with `zr_mo_node_trans` / `_ease`.
@export var zr_mo_node_zoom: float = 2.4
@export var zr_mo_node_tilt_deg: float = 6.0
@export var zr_mo_node_s: float = 0.5
@export var zr_mo_node_trans: Tween.TransitionType = Tween.TRANS_CUBIC
@export var zr_mo_node_ease: Tween.EaseType = Tween.EASE_IN_OUT
## T2 (street to room, v6: 1.2 s, the camera alone moves into the combat pose; the room stays as it is): the move takes
## `zr_mo_t2_cam_from_s`..`zr_mo_t2_s` with `zr_mo_cam_trans` / `_ease` (ease-in-out cubic) to the combat pose: the frame
## `zr_mo_combat_zoom` x narrower on the room (v6: about 4.2x), tilted `zr_mo_combat_tilt_deg` further down and rolled
## `zr_mo_combat_roll_deg` (v6: about -2.5 deg; a roll of the picture, scaled to keep the frame covered). The street chrome (top
## bar, tags, legend) goes from `zr_mo_chrome_out_from_s` over `zr_mo_chrome_s` (v6: 0.15-0.35 s).
@export var zr_mo_t2_s: float = 1.2
@export var zr_mo_t2_cam_from_s: float = 0.15
@export var zr_mo_combat_zoom: float = 4.2
@export var zr_mo_combat_tilt_deg: float = 14.0
@export var zr_mo_combat_roll_deg: float = -2.5
@export var zr_mo_cam_trans: Tween.TransitionType = Tween.TRANS_CUBIC
@export var zr_mo_cam_ease: Tween.EaseType = Tween.EASE_IN_OUT
@export var zr_mo_chrome_out_from_s: float = 0.15
@export var zr_mo_chrome_s: float = 0.2
@export var zr_mo_chrome_trans: Tween.TransitionType = Tween.TRANS_CUBIC
@export var zr_mo_chrome_ease: Tween.EaseType = Tween.EASE_OUT
## T2: every other open room's front wall comes back down (top first) inside `zr_mo_t2_walls_from_s`..`zr_mo_t2_walls_to_s`
## (v6: ease-in 0.30-0.90 s, 60 ms stagger outward from ours): each wall `zr_mo_wall_s` long, starting `zr_mo_wall_stagger_s`
## later per rank outward (world distance from our room, ties by id), the last ones squeezed so every wall is shut by the end.
@export var zr_mo_t2_walls_from_s: float = 0.3
@export var zr_mo_t2_walls_to_s: float = 0.9
@export var zr_mo_wall_s: float = 0.3
@export var zr_mo_wall_stagger_s: float = 0.06
@export var zr_mo_wall_trans: Tween.TransitionType = Tween.TRANS_QUAD
@export var zr_mo_wall_ease: Tween.EaseType = Tween.EASE_IN
## T4 (fight end back to the street, v6: 0.8 s): the T2 move reversed over `zr_mo_t4_s` (zr_mo_cam_trans / _ease) to the street
## wide pose while the other rooms' walls redissolve (`zr_mo_redissolve_trans` / `_ease`: ease-out); the street chrome comes back
## over the last `zr_mo_chrome_in_s` (panel_in's 0.22 s).
@export var zr_mo_t4_s: float = 0.8
@export var zr_mo_redissolve_trans: Tween.TransitionType = Tween.TRANS_QUAD
@export var zr_mo_redissolve_ease: Tween.EaseType = Tween.EASE_OUT
@export var zr_mo_chrome_in_s: float = 0.22
## T4 lost (designer ruling 2026-11-16: a lost room is not redissolved; its open wall closes, going up, just before the zoom out of
## the street): after the move back the lost room's wall rises from the bottom over `zr_mo_lost_wall_s` (`zr_mo_lost_trans` /
## `_ease`), its ring in the loss colour, then a `zr_mo_lost_hold_s` beat before the street is left.
@export var zr_mo_lost_wall_s: float = 0.45
@export var zr_mo_lost_trans: Tween.TransitionType = Tween.TRANS_CUBIC
@export var zr_mo_lost_ease: Tween.EaseType = Tween.EASE_IN_OUT
@export var zr_mo_lost_hold_s: float = 0.3
## Lane B batch 2. The jack-out's zoom-out and dive back (v6 T5: ease-in cubic; the beats are ui_motion's entry_* times).
@export var zr_mo_exit_trans: Tween.TransitionType = Tween.TRANS_CUBIC
@export var zr_mo_exit_ease: Tween.EaseType = Tween.EASE_IN
## The chosen room's look (review fix c: the combat pose's room in lane A's warm recessed slot look, zr_net_section_slot_warm): its
## light at `zr_mo_room_energy_k` of the street's in the combat pose; won (v6 T4 W3) it turns our colour (`zr_mo_won_tint_k` of
## the way to it) from `zr_mo_recolour_from_s` over `zr_mo_recolour_s`; lost (L2-L3) it flickers our colour from
## `zr_mo_flicker_from_s` over `zr_mo_flicker_s` in `zr_mo_flicker_beats` beats (v6 asks 10; 6 keeps it at 3 Hz, the
## project's flash cap) and ends in its own look.
@export var zr_mo_room_energy_k: float = 0.4
@export var zr_mo_won_tint_k: float = 0.75
@export var zr_mo_recolour_from_s: float = 0.2
@export var zr_mo_recolour_s: float = 0.25
@export var zr_mo_recolour_trans: Tween.TransitionType = Tween.TRANS_CUBIC
@export var zr_mo_recolour_ease: Tween.EaseType = Tween.EASE_IN_OUT
@export var zr_mo_flicker_from_s: float = 0.15
@export var zr_mo_flicker_s: float = 1.0
@export var zr_mo_flicker_beats: int = 6
## The lost wall (review fix a): its ring in the loss colour `zr_mo_lost_ring_gain` x bright; a shutter in the loss colour at
## `zr_mo_lost_shutter_alpha` rises over the room's front with the wall, its top edge a `zr_mo_lost_edge_bu` band
## `zr_mo_lost_edge_gain` x bright.
@export var zr_mo_lost_ring_gain: float = 2.5
@export var zr_mo_lost_shutter_alpha: float = 0.6
@export var zr_mo_lost_edge_bu: float = 0.35
@export var zr_mo_lost_edge_gain: float = 2.5
## T3 (room to fight, v6: 1.2 s): bits stream out of the room `zr_mo_t3_bits_from_s`..`zr_mo_t3_bits_to_s` and draw the ring
## clockwise from 12 as they land (each bit `zr_mo_bit_flight_s` in the air); the board comes up from `zr_mo_t3_board_from_s`
## over `zr_mo_t3_board_s`; `zr_mo_bits_n` bits of `zr_mo_bit_px` px.
@export var zr_mo_t3_s: float = 1.2
@export var zr_mo_t3_bits_from_s: float = 0.1
@export var zr_mo_t3_bits_to_s: float = 0.75
@export var zr_mo_t3_board_from_s: float = 0.45
@export var zr_mo_t3_board_s: float = 0.55
@export var zr_mo_bit_flight_s: float = 0.3
@export var zr_mo_bits_n: int = 72
@export var zr_mo_bit_px: int = 15
## T4's pages (v6): the wheel breaks to bits into the room over `zr_mo_wheel_bits_s` (ease-in); the reward page blooms from the
## room from `zr_mo_bloom_from_s` over `zr_mo_bloom_s` (ease-out); on close it goes back over `zr_mo_close_s` (ease-in) while each
## reward flies as bits to where it lands over `zr_mo_reward_bits_s`; the loss page rises from the bottom over `zr_mo_loss_rise_s`
## and types on over `zr_mo_loss_type_s`.
@export var zr_mo_wheel_bits_s: float = 0.35
@export var zr_mo_bloom_from_s: float = 0.35
@export var zr_mo_bloom_s: float = 0.25
@export var zr_mo_close_s: float = 0.25
@export var zr_mo_reward_bits_s: float = 0.35
@export var zr_mo_loss_rise_s: float = 0.4
@export var zr_mo_loss_type_s: float = 0.6
@export var zr_mo_page_trans: Tween.TransitionType = Tween.TRANS_CUBIC
## Reduce motion (v6: "0.25 s cross-fade everywhere"): a street move becomes a cross-fade of `zr_mo_fade_s`.
@export var zr_mo_fade_s: float = 0.25
## T4 lost: the loss page starts rising `zr_mo_loss_from_s` after the wheel breaks (v6 L4: 0.20 s after the flicker ends).
@export var zr_mo_loss_from_s: float = 1.35
## Lane B batch 3. The chosen room's warmth in the combat pose: `zr_mo_room_warm_k` of the way from white to lane A's
## zr_net_section_slot_warm (their own zr_net_section_slot_warm_k read pale cream at the combat pose's closer light).
@export var zr_mo_room_warm_k: float = 0.9
## The jack's dive (T1) in the street's night grade: true lays the street look (the plate dress and the rooms, walls shut) from
## the dive's start instead of at its landing (the city's own look read as flat lavender at the dive's heights).
@export var zr_mo_dive_street_look: bool = true
## The jack's REVEAL (v6 T1 K9: "room walls break to bits") and its reverse (T5 K3: "rooms back to bits, right to left"): as a
## room's wall passes half way, its front breaks to (or gathers from) `zr_mo_front_bits_n` bits spread `zr_mo_front_spread_px`
## px around it over `zr_mo_front_s`.
@export var zr_mo_front_s: float = 0.5
@export var zr_mo_front_bits_n: int = 24
@export var zr_mo_front_spread_px: float = 70.0
## Lane B, B-106 (the integrated city map, CityMapMarks): the map's marks as 3D light instead of RC1b's 2D overlays (`zr_mm_on`).
## Stations: the footprint outlined `zr_mm_foot_w_px` wide at `zr_mm_foot_alpha`, `zr_mm_lift_bu` over the ground (the route and
## the stop rings `zr_mm_over_lift_bu` higher), drawn with the street's link line at `zr_mm_gain`. Links: ribbons `zr_mm_link_w_px` wide at `zr_mm_link_alpha`
## (others dashed `zr_mm_dash_px` / `zr_mm_gap_px`). A called raid's route: dots `zr_mm_dot_px` every `zr_mm_route_step_px`;
## the stop rings at `zr_mm_ring_r_k` of the cell's half diagonal, `zr_mm_ring_w_px` wide, `zr_mm_ring_n` segments; the
## TARGET's crosshair hairs from `zr_mm_hair_in_k` to `zr_mm_hair_out_k` of the ring. Widths and spacings are screen px at the map's framing (_px).
@export var zr_mm_on: bool = true
@export var zr_mm_lift_bu: float = 0.3
@export var zr_mm_foot_w_px: float = 7.0
@export var zr_mm_foot_alpha: float = 0.9
@export var zr_mm_link_w_px: float = 7.0
@export var zr_mm_link_alpha: float = 0.85
@export var zr_mm_dash_px: float = 14.0
@export var zr_mm_gap_px: float = 10.0
@export var zr_mm_route_step_px: float = 40.0
@export var zr_mm_dot_px: float = 6.0
@export var zr_mm_ring_r_k: float = 1.15
@export var zr_mm_ring_w_px: float = 9.0
@export var zr_mm_ring_n: int = 48
@export var zr_mm_hair_in_k: float = 0.7
@export var zr_mm_hair_out_k: float = 1.35
## Lane B batch 3. The jack's rooms (v6 T1 K9 "room walls break to bits", T5 K3 "rooms back to bits"): a room with its wall
## shut in the jack is lit at `zr_mo_jack_dark_k` of its own light, so the REVEAL and its reverse read as rooms lighting and
## unlighting in order. The jack-out's dive back frees the city's LOD band (`zr_mo_dive_band_free`) so the overview reads as the
## city (not the netrun band's see-through outlines at that height).
@export var zr_mo_jack_dark_k: float = 0.15
@export var zr_mo_dive_band_free: bool = true
## PZ1 (designer playtest 2026-11-28: "a continuous zoom from city wide to the city street ... on the actual buildings"): the
## jack-in's dive starts from the map's own live camera (CityZoomTo.start_pose) and the jack-out's dive back lands on it, so
## no cut. The map camera is orthographic; the dive's first pose is the same frame in a perspective lens of `zr_pz_fov0_deg`
## (horizontal), narrow enough that the parallax at the switch stays a pixel or two. The map's own picture lies over the
## street's while the dive's share is under `zr_pz_in_fade` (x: it starts to dissolve, y: gone; jack-in) or comes back over
## the dive back's last stretch (`zr_pz_out_fade`, the same shares of the path), its camera following the dive's, and
## dissolves between the two looks (the same model on the same camera: no building moves). Over the dive only the map's
## picture shows (its chrome comes back with the jack-out's slap). From the map the dive (and the dive back) runs
## `zr_pz_dive_k` times entry_dive: the zoom covers the whole city to one street. The dive holds on its first pose until the
## street's city has built its chunks, at most `zr_pz_hold_frames` frames. Off: the PCN1 city pose and fade.
@export var zr_pz_on: bool = true
@export var zr_pz_fov0_deg: float = 1.0
@export var zr_pz_in_fade: Vector2 = Vector2(0.08, 0.22)
@export var zr_pz_out_fade: Vector2 = Vector2(0.08, 0.22)
@export var zr_pz_dive_k: float = 2.2
@export var zr_pz_hold_frames: int = 20
## PZ1: the buildings between the dive's eye and the street (PCN1's corridor hide) melt in over `zr_pz_melt_share` of the
## dive after the map's picture has gone (and out again before it comes back on the jack-out), not at once.
@export var zr_pz_melt_share: float = 0.12
## PZ1: the dive's landing: over the path's shares `zr_pz_land` (x: starts, y: done) the buildings the dive hides (PCN1's
## corridor) hand over to the ones the landed street hides (the staged run's set), each melting in or out, so no building
## pops when the dive lands (the jack-out's dive back plays it in reverse). x >= y: the switch at landing (PCN1).
@export var zr_pz_land: Vector2 = Vector2(0.8, 0.97)
## PZ1: the dive draws the city on the free band (as the map) and the street on the netrun band (its LOD cap and grade):
## at each switch (the landing, the dive back's start) the last picture dissolves into the new over this share of
## pcn1_land_hold. 0: the switch at once.
@export var zr_pz_look_fade_k: float = 0.5
## PZ1c (perf): while the dive plays, the occluder classes are recomputed when the eye moves by this share of its distance (or
## the distance changes by it, or the heading by a degree), not every half BU: the far-back eye's frames reuse one set, the
## hidden set (and the chunk rebuilds and road it drives) changes in steps. 0: every half BU (PCN1).
@export var zr_pz_key_k: float = 0.05
## PZ1c (perf): while the dive plays, the occluder classes read only the prisms near the eye and within this many lots of the
## street (the corridor hide covers the rest of the line of sight; a whole-strip read from the map's far-back eye took 0.4-0.65 s).
## 0: the whole strip.
@export var zr_pz_classify_lots: float = 8.0
## PZ1c (perf): the dive draws the city's buildings at the landed street's LOD level throughout (no LOD swap of every chunk
## mid-dive, which stalled 0.5-0.8 s per swap, and the street's detail is there before it lands).
@export var zr_pz_lod_lock: bool = true
## PZ2A (designer 2026-11-28: the netrun IS the real 3D city street at netrun polish; option c, the diorama built on the run's
## real lot): `zr_pz2_on` builds the netrun lot (CityNetrunLot: NetrunLotSlice of the run's real frontage prisms and rooms,
## the NetrunModuleKit content under NetrunLotFrame) into the street's own city. On since PZ2ON (designer 2026-11-29).
@export var zr_pz2_on: bool = true
## The kit's buildings stop at this many storeys (the city's prism carries a taller tower on above the lot's cap height).
@export var zr_pz2_storeys: int = 12
## A frontage prism's front edge counts when its outward normal faces the street by at least this cosine.
@export var zr_pz2_face_min: float = 0.7
## Building spans narrower than this (m) are dropped (the bridge's infill closes the gap).
@export var zr_pz2_min_span_m: float = 2.0
## An underground room's roof stays at least this far (m) under grade (its lot's ground can lie over the run's curb grade).
@export var zr_pz2_grade_eps_m: float = 0.25
## The section under the street reaches this far (m) under the deepest room, at least `zr_pz2_under_min_m`.
@export var zr_pz2_under_pad_m: float = 24.0
@export var zr_pz2_under_min_m: float = 14.0
## The lot's frame reaches this many lots past each end of the run (the city seats rooms by the run's ends).
@export var zr_pz2_pad_lots: int = 4
## The kit's room (m: width, height) on each real room's centre and floor (the city's room box is a whole lot wide).
@export var zr_pz2_room_m: Vector2 = Vector2(11.0, 5.4)
## The lot built in the world: the run's first `zr_pz2_lots` lots (NetrunLotFrame.lots_x), where the netrun starts.
@export var zr_pz2_lots: int = 3
## The polish LOD layer (designer: "one more layer of the procedural LOD, shown only past a zoom level"): the kit fades in as
## the camera's eye distance to the lot falls from `zr_pz2_band_bu.x` to `.y` BU (weight 0 -> 1), the replaced prisms out.
@export var zr_pz2_band_bu: Vector2 = Vector2(900.0, 500.0)
## The parked camera (the diorama's framing: its near-elevation tilt): pitch (deg), horizontal lens (deg, a long lens so
## the dive can end on it without a projection change), the frame's width as a share of the rooms' extent, the aim (m) out
## from the facade (the aim's height: the rooms' middle).
@export var zr_pz2_pitch_deg: float = 9.0
@export var zr_pz2_fov_deg: float = 18.0
@export var zr_pz2_frame_k: float = 1.04
@export var zr_pz2_aim_m: float = 4.0
## PZ2B (designer 2026-11-28: an overview of the whole netrun on arrival, then a closer framing on the current and the next
## column, moving along as the player advances): the focus framing holds this many columns, its frame width this share of
## their rooms' extent (the overview keeps zr_pz2_frame_k).
@export var zr_pz2_focus_cols: int = 2
## PZ2L2 (the rooms lead: a step across a cross street keeps the rooms near the plate's size): 1.08, was 1.3 (PZ2E).
@export var zr_pz2_focus_k: float = 1.08
## PZ2E (designer 2026-11-28: "the room size seems fine"; the stretch is shorter, several layers share a lot): the focus
## frame is at least this wide (m; parked_cam's min_w_m) and the kit's focus window as wide, so the focus framing keeps the
## PZ2D room size (a 9 m room ~188 px at 1080p) now that two layers can stand 15 m apart.
@export var zr_pz2_focus_min_m: float = 92.0
## Focus frame's least width (m) with the left anchor (zr_pz2_focus_left). Designer 2026-11-29 ("Keep today's size", twice): equal
## to zr_pz2_focus_min_m, so rooms stay the approved size; do not lower it to fill empty space.
@export var zr_pz2_focus_fit_min_m: float = 92.0
## PZ2L (art-pass look match against today's plate: "rooms lead", a band of street under them and a sliver of tower / sky
## over them): the share of the frame's height over the top room in the overview (.x) and the focus framing (.y), the
## HUD's strip included; the frame's foot stays at least zr_pz2_floor_pad_m under the deepest room (the frame widens when
## the rooms band needs it). Negative: the PZ2C stack (the frame stands on the deepest room, the towers over it).
## PZ2L2 (PZ2E's shorter stretch): the street's whole rows band places the frame (it holds still along the steps), the
## frame's foot never past the section's; the overview's band mid-frame over the street (0.4), the focus band lower (0.26).
@export var zr_pz2_top_share: Vector2 = Vector2(0.4, 0.26)
## PZ2L (the plate's facades: sparse, calm lit windows, so the rooms lead): the lot's facades light this share of the kit's
## lit windows (.x, times the kit's lit_share) at this share of its window emission (.y). (1, 1): the kit's own.
@export var zr_pz2_facade_lit: Vector2 = Vector2(0.5, 0.75)
## PZ2L (the plate's rooms: dim, warm, the props lit by their practicals): the lot's room lights at this share of the kit's
## (room_light_k), and every rooms-layer light's colour this share of the way to `zr_pz2_room_warm_col` (the warm spill).
@export var zr_pz2_room_light_k: float = 0.6
@export var zr_pz2_room_warm: float = 0.3
@export var zr_pz2_room_warm_col: Color = Color(1.0, 0.72, 0.45)
## PZ2B (STANDING_RULES: hide every obstacle between camera and subject): a prism whose centre stands more than this far (m)
## in front of the run's facade, within the lot's window grown by `zr_pz2_fg_pad_m` along the street, is flattened.
@export var zr_pz2_fg_m: float = 6.0
@export var zr_pz2_fg_pad_m: float = 60.0
## PZ2B: the least gap (m) between two rooms stacked in one column (NetrunLotSlice.stack_columns).
@export var zr_pz2_room_gap_m: float = 0.8
## PZ2C (STANDING_RULES: hide every obstacle between camera and subject; the plate's cut): the lot's cameras put their near
## plane this far (m) out from the facade at the aim's height, past the kit's cut face (dims.cut_z): the near-side towers,
## the elevated roads, the hills and the ground in front of the section are cut away, the section's face shows.
@export var zr_pz2_near_m: float = 12.0
## PZ2C (perf): the kit's buildings are cut to the built window grown by this much (m) each side (a real building can run
## several lots past the columns; the replaced prisms within half a lot of the window are covered).
@export var zr_pz2_clip_pad_m: float = 60.0
## PZ2C: the kit's street and the section under it run this far (m) past the built window each side (the lot cameras' near
## plane opens the city's ground in front: the section's face fills the frame's foot, no void beside it).
@export var zr_pz2_section_pad_m: float = 200.0
## PZ2C: the lot cameras keep the deepest room's floor this far (m) over the frame's foot (the section's strata under it).
@export var zr_pz2_floor_pad_m: float = 4.0
## PZ2C (perf): the kit is built in full only over the focus window (zr_pz2_focus_cols columns); the overview's version over
## every column drops these slice keys (dressing, signs, vehicles, turmoil, rain) and the under layer.
@export var zr_pz2_over_drop: PackedStringArray = PackedStringArray(["shops", "blades", "vehicles", "drones", "steam", "turmoil",
	"neon_spill", "under_dress", "sewer", "sewers", "gallery", "galleries"])
## PZ2D (designer 2026-11-28, 3A "but not too much": the rooms lead, the city still reads as the city): under the lot the
## city's buildings over the kit's cap are darkened by `.x` and desaturated by `.y` (shares, at the full band weight), eased
## in over `zr_pz2_dim_ramp_m` (m) under the cap. Zero: off.
@export var zr_pz2_dim: Vector2 = Vector2(0.58, 0.45)
@export var zr_pz2_dim_ramp_m: float = 6.0
## PZ2L (brief PZ2L.2 / .4: the towers recede, never black): with the dim, the towers take this share (.a) of a depth haze
## of this colour (the plate's night violet; a little of it glows).
@export var zr_pz2_haze: Color = Color(0.09, 0.06, 0.17, 0.4)
## PZ2L3 (seed 7 overview: a gap between the towers showed the background colour, which the street's tone mapper takes to a black
## block): under the lot the background colour eases to this night air (rgb; alpha 0: off), as the towers recede into the haze.
@export var zr_pz2_air: Color = Color(0.26, 0.2, 0.34, 1.0)
## PZ2D (designer 2026-11-28, 2A: "small rooms are fine as long as each room has a marker that stays readable"): in the lot's
## overview each room's rect (the pen box and the sticker it carries) is at least this size (px at the 1920 reference),
## centred on the room: the markers are sized for the overview, not scaled with the room.
@export var zr_pz2_marker_px: Vector2 = Vector2(64.0, 44.0)
## PZ2D (perf, jack-in to settled within +10 %): the lot merges its facades' static parts into one mesh per material (walls,
## bands, sills, piers ...) and every window pane into one mesh (n3d_window_merged: the panes' instance uniforms ride per
## vertex, so they no longer fill the shader instance buffer). false = one node per part (PZ2C).
@export var zr_pz2_merge: bool = true
## PZ2F (PZ2 plan S6; designer 2026-11-28 item 1: on park "the individual room walls between the camera and the interior of the
## netrun room nodes dissolve away"): each room's wall plug (n3d_wall_plug) dissolves in bit cells `zr_pz2_wall_cell_m` (m)
## wide with a burning edge `zr_pz2_wall_edge` (share); the rooms start one after another from the street's start to its
## boss, each over `zr_pz2_wall_stagger` of the dissolve (1: all at once). The plug stands `zr_pz2_wall_lift_m` (m) in front
## of the opening's face (no depth fight with the wall around it).
@export var zr_pz2_wall_cell_m: float = 0.6
@export var zr_pz2_wall_edge: float = 0.08
@export var zr_pz2_wall_stagger: float = 0.45
@export var zr_pz2_wall_lift_m: float = 0.03
## PZ2L4 (designer 2026-11-29, notes 1-8; a look switch each, the flag-off game is unchanged):
## 1. "orange boxes with numbers ... never part of the design": the next rooms' number tags and the edge pointers' number boxes
##    (NetrunB4Marks) on the real-street lot show only with this on (off).
@export var zr_pz2_num_tags_on: bool = false
## 2. Focus framing: the current layer's column stands at the frame's left (its left edge this share of the frame's width in
##    from the left edge), the next rooms fill the rest. Negative: the centred PZ2L framing.
@export var zr_pz2_focus_left: float = 0.08
## 3. "break the zoom out rule for LOD for full netrun looks": the overview keeps the close view's detail (every slice key,
##    the lit window colours); off: the PZ2C cheap overview (zr_pz2_over_drop).
@export var zr_pz2_over_close: bool = true
## 4. On the reveal everything that is not a room node dims: the kit's surfaces in front of the facade plane (and the section's
##    face) take zr_pz2_dim; a room's interior (behind the plane by more than this, m) keeps its light.
@export var zr_pz2_face_eps_m: float = 0.05
## 6. "the hover car or no car": slice keys dropped from every build of the lot (the box car is gone, no car is shown).
@export var zr_pz2_drop: PackedStringArray = PackedStringArray(["vehicles"])
## 8. The section under the street opens only near underground rooms: the under layer spans the underground rooms grown by
##    this many metres each side (none when the window holds none); elsewhere the street stays closed.
@export var zr_pz2_under_near_m: float = 14.0
## 5. "Signs are tiny, few lamp posts": the lot's blade signs are this many times bigger (height and width, the kit's blade_sign),
##    and a street lamp (the kit's lamp) stands every `zr_pz2_lamp_every_m` metres along the window (not across a stair shaft).
@export var zr_pz2_sign_k: float = 1.7
@export var zr_pz2_lamp_every_m: float = 18.0
## PZ2L5 (designer 2026-11-29 "1A"): holograms along the netrun street = the kit's FarHolo billboard (netrun_diorama) at street
##   level: one every `zr_pz2_holo_every_m` m over the window (seeded jitter, colours from the kit's sign colours), width
##   in `zr_pz2_holo_w_m` (x..y), its foot `zr_pz2_holo_y_m` (x..y) m over grade and `zr_pz2_holo_z_m` m out from the facade; never
##   in front of an above-grade room.
@export var zr_pz2_holo_every_m: float = 26.0
@export var zr_pz2_holo_w_m: Vector2 = Vector2(4.0, 7.0)
@export var zr_pz2_holo_y_m: Vector2 = Vector2(5.0, 11.0)
@export var zr_pz2_holo_z_m: float = 2.2
## PZ2L5 ("3A"): the old flying car (assets/city/vehicles/flying_car.glb) hovers over the street: up to `zr_pz2_car_max` in the
##   window, `zr_pz2_car_len_m` long, its centre `zr_pz2_car_y_m` over grade and `zr_pz2_car_z_m` out from the facade, in the
##   gaps between above-grade rooms (never in front of one). 0: none.
@export var zr_pz2_car_max: int = 2
@export var zr_pz2_car_len_m: float = 5.5
@export var zr_pz2_car_y_m: float = 7.0
@export var zr_pz2_car_z_m: float = 6.5
## PZ2L5 ("2A"): the ground alternates along the street: every `zr_pz2_ground_seg_m` m each stratum takes (seeded by its
##   segment) one of these existing strata materials (the kit's stratum_*), or keeps its own (a third of the segments). 0: off.
@export var zr_pz2_ground_seg_m: float = 22.0
@export var zr_pz2_ground_pool: PackedStringArray = PackedStringArray(["stratum_fill", "stratum_clay", "stratum_shale", "stratum_rock"])
@export var zr_mm_over_lift_bu: float = 1.0
@export var zr_mm_gain: float = 2.4
## B-106 pass 2: the marks float `zr_mm_float_bu` over the ground (over the roofs, as the advance plate's lime grid), so the
## buildings no longer hide them at the map's framing.
@export var zr_mm_float_bu: float = 45.0
## Lane B batch 3b. The jack-out's mark back keeps `zr_mo_exit_mark_k` of the entry's MARK and hold (0.9 s); the rest goes to
## the walls closing, so the street side reads as moving all through (v6 T5's total unchanged). While the jack's walls move,
## each room's lamp and the section's slot glow take the room's jack light (zr_mo_jack_dark_k).
@export var zr_mo_exit_mark_k: float = 0.3
## The jack-out's dive back rises `zr_mo_exit_rise_k` of the way to the city pose before the CRT opens over it (v6 T5 K6): the
## top of the path, under the street's lights-out look, reads as broken outlines; the district height reads as the city.
## PCN1 NR14 (designer 2026-11-24: "zoom-out = zoom-in reversed"): 1, the whole path back up to the city camera (the map follows).
@export var zr_mo_exit_rise_k: float = 1.0
## PTC1 NR9: the mouse wheel's zoom out to the city (and back) takes the jack-out's zoom-out and dive back over `zr_mo_city_speed_k`
## times faster (designer 2026-11-24: 2-3x).
@export var zr_mo_city_speed_k: float = 2.5
## B-106: a called raid's route also draws as a corp-red line `zr_mm_route_w_px` wide under its dots (the review must read the
## route first, as the 2D line did).
@export var zr_mm_route_w_px: float = 12.0
## B-106 pass 3: the route is drawn at `zr_mm_route_gain` (the marks' `zr_mm_gain` burns the red line and the dots white
## under the post); its dots are small white nodes on the red line, as the 2D route's diamonds.
@export var zr_mm_route_gain: float = 1.0
## B-106 pass 4: the raid route is drawn in screen space (BMapView's red line, projected from the route at the stops'
## height) instead of as 3D dots (`zr_mm_route_screen`); the stop rings and the route float `zr_mm_stop_float_bu` over
## the ground (lower than the stations' `zr_mm_float_bu`) so the TARGET ring sits clear of the map's GO sticker.
@export var zr_mm_route_screen: bool = true
@export var zr_mm_stop_float_bu: float = 12.0
## B-106 pass 5: a stop ring is never smaller than `zr_mm_ring_min_px` screen px in radius at the map's framing (a one-lot
## site's TARGET ring read as a dot under the route's red line).
@export var zr_mm_ring_min_px: float = 22.0
## B-106 pass 5: the stop rings are drawn in screen space too (`zr_mm_stops_screen`): the link line's opaque rings at the
## stops' float sat under the downtown roofs (the TARGET ring of a one-lot site was hidden). Each ring part is a line
## `zr_mm_stop_line_px` wide over a halo `zr_mm_stop_halo_px` wide at `zr_mm_stop_halo_alpha`, as the route's line.
@export var zr_mm_stops_screen: bool = true
@export var zr_mm_stop_line_px: float = 4.0
@export var zr_mm_stop_halo_px: float = 9.0
@export var zr_mm_stop_halo_alpha: float = 0.35


# ---------------------------------------------------------------- art lane A: netrun street B4 (zr_b4_*)

## Art lane A (designer pick A-169, netrun street B4 "Down the wet street", D:/rc_tmp/critic/alts/netrun_street/ALTS.md): the
## netrun street camera as a slight high angle down the street (BStreetStage.b4_cam): the 30 mm lens (`fov_h_deg` horizontal on a
## 36 mm sensor), `pitch_deg` down and turned `yaw_deg` from square-on toward the layers ahead, so L1 is near and the target
## recedes. The angle is fixed (the overlay projection stays stable); the aim tracks the current layer: the street point of the
## current room (before the first step, the first option) `lead_lots` lots further along, `aim_bu` over the ground, `frame_w_bu`
## across at the aim. The fit (BStreetStage.fit_cam) keeps the rooms from `keep_back` layers behind the current one onward in
## frame. Off (`on` false): the square-on plate camera.
@export var zr_b4_on: bool = true
@export var zr_b4_pitch_deg: float = 15.0
@export var zr_b4_yaw_deg: float = 42.0
@export var zr_b4_fov_h_deg: float = 61.93
@export var zr_b4_frame_w_bu: float = 485.0
@export var zr_b4_aim_bu: float = 36.0
@export var zr_b4_lead_lots: float = 3.0
@export var zr_b4_keep_back: int = 1
## B4 atmosphere (CityNetrunPlate's held post, on top of zr_net_post): the rain sheets (`aaa_rain0b..2b`, their x the alpha) and
## the depth haze (`zr_fog`: x distance BU, y exponent, z clamp, w the height it turns to sky; `zr_fog_col`). Scalable for low-end
## machines: the rain alphas times `rain_k`, the haze clamp times `haze_k` (0 = none of either).
@export var zr_b4_rain_k: float = 1.0
@export var zr_b4_haze_k: float = 1.0
@export var zr_b4_post: Dictionary = {"aaa_rain0b": Vector3(0.06, 1.0, 0.6), "aaa_rain1b": Vector3(0.12, 1.0, 1.0),
	"aaa_rain2b": Vector3(0.22, 3.0, 1.6), "zr_fog": Vector4(220.0, 1.3, 0.38, 18.0), "zr_fog_col": Vector3(0.2, 0.11, 0.3),
	# PTB1 NR15: the street camera's rain reads as rain, short near-vertical streaks (the plate's 60..95 px sheet at slant 0.2 read as
	# long diagonal strokes over the signs): shorter drops in the two big layers, fall (px/s) as the plate, slant 0.03
	"aaa_rain1": Vector3(1800.0, 8.0, 14.0), "aaa_rain2": Vector3(60.0, 22.0, 36.0), "aaa_rain_fall": Vector2(1400.0, 0.03)}
## B4 room state light (BStreetView._sync_rooms3d): the next rooms back-lit (`next_k` x the lit energy), the hovered `hover_k`;
## the rooms ahead half-lit (`ahead_open` of the wall cut, `ahead_k` x the energy); the cut-off rooms shown closed and dark
## (`cut_k` x the energy, the hatch over them in the marks); B4's ground-row clip fix: a section-slot room's back emission x
## `slot_emit_k`, interior light x `slot_light_k`, spill x `slot_spill_k`.
@export var zr_b4_next_k: float = 1.35
@export var zr_b4_hover_k: float = 1.7
@export var zr_b4_ahead_open: float = 1.0
@export var zr_b4_ahead_k: float = 0.45
@export var zr_b4_cut_k: float = 0.3
@export var zr_b4_slot_emit_k: float = 0.45
@export var zr_b4_slot_light_k: float = 0.4
@export var zr_b4_slot_spill_k: float = 0.5
## B4 overlay marks (NetrunB4Marks): stroke widths px (walked, next, hovered onward, ahead), the under-shadow's extra width, the
## ahead dash and gap px, the link curve's sag (share of its length, upward), the sticker's size px clamped to [min, max] by the
## room's projected size (`sticker_k` of its height; the far layers keep `sticker_min_px`), the sticker's lift px over the lintel,
## the L1..Ln tick height px and label px, the pencil labels' px, the vault ring's margin px.
@export var zr_b4_stroke_px: Vector4 = Vector4(6.0, 5.0, 5.0, 2.5)
@export var zr_b4_shadow_px: float = 3.0
@export var zr_b4_dash_px: Vector2 = Vector2(10.0, 8.0)
@export var zr_b4_curve_k: float = 0.12
@export var zr_b4_sticker_k: float = 0.9
@export var zr_b4_sticker_min_px: float = 34.0
@export var zr_b4_sticker_max_px: float = 64.0
@export var zr_b4_sticker_lift_px: float = 4.0
@export var zr_b4_tick_px: Vector2 = Vector2(16.0, 20.0)
@export var zr_b4_label_px: float = 30.0
@export var zr_b4_vault_ring_px: float = 6.0
## The vault's searchlight (B4 + golden plate street_overview, NetrunB4Marks): a screen-space beam from the vault's sticker
## up into the sky, `beam_tilt_deg` off vertical, `beam_len_px` long, `beam_w_px`.x wide at its foot to .y at its end, colour
## index `beam_col` of zr_beam_colors, alpha `beam_alpha` (additive, under the marks).
## Designer 2026-11-29 ("C": remove the big blue beam): off; the vault keeps its ring and label.
@export var zr_b4_vault_beam_on: bool = false
@export var zr_b4_beam_tilt_deg: float = 12.0
@export var zr_b4_beam_len_px: float = 1100.0
@export var zr_b4_beam_w_px: Vector2 = Vector2(22.0, 180.0)
@export var zr_b4_beam_col: int = 1
@export var zr_b4_beam_alpha: float = 1.0
## B4: the plate's lit walkways between rooms (BStreetView._walks3d); off, the route is the overlay's marks alone.
@export var zr_b4_walkways: bool = false
## B4: the near band flattened between the eye and the frontage reaches this many lots either side along the street (the
## view looks down the street, not square on: BStreetStage.foreground_keys).
@export var zr_b4_flat_reach_lots: float = 60.0
## B4 round 2 (critic netrun_ig1: keep the before shot's lit skyline; golden plate street_overview): the post exposure under
## B4 (0 = zr_net_exposure), the upper window rows' kept share (building win_top_keep; zr_net_win_top_keep under the plate),
## the deep towers' window dim (building deep_dim; zr_net_deep_dim under the plate) and the neon categories dropped from the
## flattened street (CityZoomStreet.filter_neon; zr_net_neon_drop under the plate): the screens and holograms stay as signage.
@export var zr_b4_exposure: float = 1.55
@export var zr_b4_win_top_keep: float = 0.65
@export var zr_b4_deep_dim: Vector4 = Vector4(242.0, 364.0, 0.85, 1.0)
@export var zr_b4_neon_drop: PackedStringArray = PackedStringArray(["avenue_strip", "avenue_traffic"])
## B4 round 2/3 marks: a sticker whose footprint (sticker, rings and shadow: NetrunB4Marks.footprint) comes within
## `sticker_gap_px` of one already placed is nudged (NetrunB4Marks.place_stickers) in steps of `sticker_step_k` x its size, at
## most `sticker_tries` rings out, then straight up or down the facade at most `sticker_climb` steps, with a leader line back to
## the room; the cut-off rooms' grey sticker's alpha.
@export var zr_b4_sticker_step_k: float = 0.7
@export var zr_b4_sticker_tries: int = 4
@export var zr_b4_cut_sticker_a: float = 0.4
## B4 round 3 (critic netrun_ig2: the far end piles up): the ahead and cut-off stickers' share of the full size (walked, next and
## hovered keep it), the clear gap px between sticker footprints, the vertical steps when no ring fits.
@export var zr_b4_small_k: float = 0.6
@export var zr_b4_sticker_gap_px: float = 4.0
@export var zr_b4_sticker_climb: int = 8
## B4 round 3: the state rings' widths px (x: walked / next / hovered, y: ahead, z: cut off) and the vault ring's width px (its
## margin outside the vault sticker's footprint is zr_b4_vault_ring_px).
@export var zr_b4_ring_w_px: Vector3 = Vector3(4.0, 2.0, 1.5)
@export var zr_b4_vault_ring_w_px: float = 3.5
## B4 round 3: a road tick's L label over a sticker or the vault label steps down the road zr_b4_tick_px.y at a time, at most
## `tick_clear_tries` times.
@export var zr_b4_tick_clear_tries: int = 6
## B4 round 4 (critic netrun_ig3): the room-type tag under a next or hovered sticker (x: font px, y: gap px under the
## footprint), the cut-off sticker's grease-pencil X stroke px, and the dark under-stroke px of THE VAULT label (it may lie
## over dashed links).
@export var zr_b4_tag_px: Vector2 = Vector2(15.0, 2.0)
@export var zr_b4_cut_x_px: float = 3.0
@export var zr_b4_vault_label_stroke_px: float = 10.0

# ---------------------------------------------------------------- art lane A: netrun E on the real street (A-184, alt_E3)

## Netrun E (A-184: E's cutaway street adapted onto the real game street; look targets alts/netrun_E/alt_E3_overview and
## alt_E3_close). On (with build's straight street run): the side-on overview camera (BStreetStage.e_cam: zr_e_yaw_deg off
## square-on toward the run's heading, zr_e_pitch_deg down, zr_e_fov_h_deg, every room fitted inside the safe rect at
## zr_e_fill_k of its width, the frontage foot zr_e_base_y_k down the view: E4 below); the close camera ([Z], the "dollhouse")
## the same rule at zr_e_close_* centred on the current room with its options in frame; the rooms lit by state
## (NetrunELight); the stickers pinned in the rooms (NetrunB4Marks pins). Off: the B4 camera and marks.
@export var zr_e_on: bool = true
@export var zr_e_yaw_deg: float = 10.0
@export var zr_e_pitch_deg: float = 8.0
## CY9: degrees added to the parked netrun camera's pitch (CityNetrunLot.parked_cam, overview and focus): the camera looks down more so the ZoomRoad plane is seen from above (asphalt, lane marks, sheen) and the strata cut face shrinks. 0 = CY8's pose.
@export var zr_cy9_tilt_deg: float = 12.0
## CY10: the road strip over the front of the section at the jack-in street (the street reads as a road from above). false = the CY9 section.
@export var zr_cy10_road_show: bool = true
## CY10: the strip's depth out from the cut face (m; short, so the under rooms stay in view), its drop under the strata's top (m) and its asphalt (unshaded: luma 25-35).
@export var zr_cy10_road_m: float = 40.0
@export var zr_cy10_road_drop_m: float = 0.05
## CY10: the near plane (m out from the facade) while the road shows (zr_pz2_near_m otherwise), the margin (m) the road leaves round an under room, the sheen's share.
@export var zr_cy10_near_m: float = 40.0
@export var zr_cy10_hole_m: float = 1.0
@export var zr_cy10_sheen_k: float = 0.1
@export var zr_cy10_asphalt: Color = Color(0.03, 0.03, 0.042)
## CY11 (designer: "too cartoony ... dirty it up, add puddles, reflect light"): the road is lit wet asphalt (shaders/city/city_cy10_road.gdshader):
## grime / cracks / gutter strengths, the paint's opacity and how much of it is worn away, the puddle level (higher = fewer), the puddles'
## mirror strength and the damp asphalt's blurred reflection, the dry roughness, an emission floor (share of the asphalt), the edge
## line's distance from the cut face (m), the sky the mirror shows where the march finds nothing, and the reflection march's steps,
## first step (m) and growth. The section cut is in screen space (the road removed between the screen x of each hole's edges).
@export var zr_cy11_grime_k: float = 1.0
@export var zr_cy11_crack_k: float = 0.8
@export var zr_cy11_gutter_k: float = 1.0
@export var zr_cy11_paint_k: float = 0.7
@export var zr_cy11_wear_k: float = 0.55
@export var zr_cy11_puddle_thr: float = 0.595
@export var zr_cy11_refl_k: float = 1.4
@export var zr_cy11_wet_refl_k: float = 0.04
@export var zr_cy11_rough_dry: float = 0.5
@export var zr_cy11_lift_k: float = 1.0
@export var zr_cy11_edge_m: float = 3.2
@export var zr_cy11_sky: Color = Color(0.02, 0.02, 0.05)
@export var zr_cy11_ssr_steps: int = 40
@export var zr_cy11_ssr_step_m: float = 0.5
@export var zr_cy11_ssr_grow: float = 1.09
## CY12 (designer: dry asphalt, scattered reflecting puddles): the road is dry and rough; only inside the puddles (zr_cy11_puddle_thr = their level, higher = fewer) do the neon and windows reflect. 1 = debug view of the puddle mask (red = puddle, green = damp rim), for measuring the coverage.
@export var zr_cy12_debug: int = 0
## CY11 map: the link lines (CityMapMarks) burned white (gain 2.4 and a white core): a lower gain, a thinner ribbon and a smaller white core.
@export var zr_cy11_link_gain: float = 0.7
@export var zr_cy11_link_w_px: float = 4.5
@export var zr_cy11_link_core: float = 0.05
## About 65 mm (36 mm film back): a long lens keeps the section rooms and the frontage rooms near one scale.
@export var zr_e_fov_h_deg: float = 20.0
@export var zr_e_fill_k: float = 0.94
## The close camera: yaw, pitch, the lens (E5: 40 mm, 48.46 deg across a 36 mm frame), the share of the safe width the
## current room and its options fill. E5: yawed only 10 deg so the frontage row stands face-on.
@export var zr_e_close_yaw_deg: float = 10.0
@export var zr_e_close_pitch_deg: float = 8.0
@export var zr_e_close_fov_h_deg: float = 20.0
@export var zr_e_close_fill_k: float = 0.7
## The camera fit: rounds of fitting the frame width and the slide, and the first frame width (BU) at the aim.
@export var zr_e_fit_iters: int = 10
@export var zr_e_frame_w_bu: float = 727.0
## Room light by state (NetrunELight.room_light; alts/netrun_E ALTS.md "States"): the lamp, energy and spill scale of the
## current / next room, the hovered, the walked (and its desaturation), the rooms ahead within zr_e_ahead_steps steps and
## beyond; a cut-off room is unlit and shuttered.
@export var zr_e_light_cur_k: float = 0.7
@export var zr_e_light_next_k: float = 1.0
@export var zr_e_light_hover_k: float = 1.12
@export var zr_e_light_walked_k: float = 0.2
@export var zr_e_walked_desat: float = 0.5
@export var zr_e_light_ahead_near_k: float = 0.64
@export var zr_e_light_ahead_far_k: float = 0.46
@export var zr_e_ahead_steps: int = 2
## The state frame (the cut ring round the opening): its strength per state (the ring colour scale: walked, ahead, cut off).
@export var zr_e_ring_walked_k: float = 1.0
@export var zr_e_ring_ahead_k: float = 0.55
@export var zr_e_ring_cut_k: float = 0.35
## The room's lamp in the kit's own colour (the room reads by kind, the frame by state): the share of the kit colour in the
## lamp's colour (0 = the warm zr_room_spill_col).
@export var zr_e_lamp_kind_k: float = 0.65
## The cut-off shutter (CityStreetRooms.shutter_mesh): a roll shutter over the opening, zr_e_shutter_off_bu toward the street,
## its slats zr_e_shutter_slat_bu tall in two cold shades, crossed by a diagonal hatch (stripes zr_e_shutter_hatch_bu apart,
## zr_e_shutter_hatch_w_bu wide), all unlit at zr_e_shutter_gain.
@export var zr_e_shutter_off_bu: float = 0.08
@export var zr_e_shutter_slat_bu: float = 0.32
@export var zr_e_shutter_col: Color = Color(0.105, 0.115, 0.14)
@export var zr_e_shutter_col2: Color = Color(0.075, 0.082, 0.1)
@export var zr_e_shutter_hatch_col: Color = Color(0.36, 0.4, 0.46)
@export var zr_e_shutter_hatch_bu: float = 1.1
@export var zr_e_shutter_hatch_w_bu: float = 0.12
@export var zr_e_shutter_gain: float = 0.45
## The links: the 3D walkways along the frontage (BStreetRooms.walk_path) in the state colours; the rooms ahead within
## zr_e_ahead_steps lit at zr_e_link_ahead_k.x, beyond at .y, cut off unlit. A link with no walkway (between plate levels) is a
## thin 2D cable in its state colour at zr_e_cable_a (the dashed air curves are gone).
@export var zr_e_walkways: bool = false
@export var zr_e_link_ahead_k: Vector2 = Vector2(0.55, 0.26)
@export var zr_e_cable_a: float = 0.55
@export var zr_e_cable_w_px: float = 2.0
## The pins (stickers in the rooms): size = the room opening's height x zr_e_pin_k, clamped to [zr_e_pin_px.x, .y] on the
## overview (.z on the close view); ahead x zr_e_pin_ahead_k; the centre zr_e_pin_inset_k x its size in from the opening's
## top-left corner. A pin that would overlap one placed before shrinks by zr_e_pin_shrink_k steps down to the minimum, then
## (ahead only) hides. The number tag (keys 1, 2 ...) of a next room: zr_e_num_px.x square, its digit zr_e_num_px.y px, in
## its opening's top-right corner zr_e_num_inset_px in. The type tags: on the close view only (zr_e_tags_close_only).
@export var zr_e_pin_k: float = 0.3
@export var zr_e_pin_px: Vector3 = Vector3(18.0, 29.0, 39.0)
@export var zr_e_pin_ahead_k: float = 0.8
@export var zr_e_pin_inset_k: float = 0.95  # R2c: the whole pin inside its room
@export var zr_e_pin_shrink_k: float = 0.85
@export var zr_e_num_px: Vector2 = Vector2(30.0, 22.0)
@export var zr_e_num_inset_px: float = 4.0
@export var zr_e_tags_close_only: bool = true
## Netrun E4 (room scale and framing): the building row is the subject. The fit fills the width with the frontage rooms
## (zr_e_fill_k / zr_e_close_fill_k) and puts the frontage's foot (the frontage line at grade) zr_e_base_y_k (close:
## zr_e_close_base_y_k) down the view, so the road is a strip at the bottom; the other fitted rooms (a section room among
## the options) are then kept in frame by sliding up, else by widening zr_e_fit_grow_k a round, at most zr_e_fit_grow_max
## rounds.
@export var zr_e_base_y_k: float = 0.8
@export var zr_e_close_base_y_k: float = 0.82
@export var zr_e_fit_grow_k: float = 1.15
@export var zr_e_fit_grow_max: int = 8
## The section in front of the frontage: drawn only while a live (not cut-off) section room is shown
## (zr_e_section_live_only); its rails and the gallery rail along it off unless zr_e_section_rails.
@export var zr_e_section_live_only: bool = false
@export var zr_e_section_rails: bool = false
## The pins sit on the opening's lower front edge (zr_e_pin_inset_k in from its bottom-left corner) and never outgrow it:
## at most zr_e_pin_open_k of its height and width, at least zr_e_pin_floor_px. The number tags sit at its bottom-right.
@export var zr_e_pin_open_k: float = 0.9
@export var zr_e_pin_floor_px: float = 10.0
## The vault (alt_E3): a cyan ring round its pin, a cyan chip beside it (THE VAULT in the mono face at zr_e_vault_chip_px.y,
## padded zr_e_vault_chip_px.x, a zr_e_vault_chip_px.z px edge) and the beam in zr_beam_colors[zr_e_beam_col] (cyan).
@export var zr_e_vault_chip_px: Vector3 = Vector3(6.0, 18.0, 2.0)
@export var zr_e_beam_col: int = 0
## Netrun E4: each frontage route room is a full storefront: its lot's whole street face less zr_e_room_side_bu a side
## (BStreetRooms.storefront_box; the building's own face may be narrower: the kit's walls close it), at its storey, as tall
## as before (zr_room_floors x zr_floor_bu). The close view widens at most zr_e_close_grow_max rounds to keep a section option
## in frame (the frontage row stays the subject; past that the option is left to the overview and the street map).
@export var zr_e_storefront: bool = true
## Netrun E7 (cutaway rooms face the camera): a frontage room's storefront opens on its lot's run-street face (the face
## toward the street camera, -look), never a corner lot's cross-street face (which the camera sees edge-on: a blank side wall).
@export var zr_e_face_run: bool = true
## Netrun E8 (blind judge on ig5m; E3_close): the route rooms' interiors glow in their kind's colour. Their kit colour is
## mixed zr_e_in_white_k toward the white (E only: zr_room_white_k for the other views), the lit interior's base turned
## zr_e_in_tint_k toward the kind colour, its back wall's light scaled zr_e_in_back_k, the furniture the kind colour times
## zr_e_in_prop_k (readable racks and desks, not near-black blocks), the kit's energy scaled zr_e_in_gain_k (no wash-out).
@export var zr_e_in_white_k: float = 0.0
@export var zr_e_in_tint_k: float = 0.95
@export var zr_e_in_back_k: float = 1.5
@export var zr_e_in_prop_k: float = 0.14
@export var zr_e_in_gain_k: float = 0.55
## Netrun E9 (judge on ig6: blown-out slabs; E3_close: dark walls, bright accents): the E interior's exposure is set here,
## not scaled from the plate's: the kit's energy is zr_e_in_energy times the state light (no net gain, no sheen, no screen
## or lamp glows), the back wall [foot, top] zr_e_in_back, the floor [window, back] zr_e_in_floor, the side walls
## [window, back] zr_e_in_side and the ceiling zr_e_in_ceil of the kind-tinted light (dark: about 20-30 % luminance). The
## furniture is the kind colour times zr_e_in_prop_k (mid-dark solids); each tall prop carries LED rows (every
## zr_e_in_led_step of its height, the kind colour times zr_e_in_led_k) and the room one ceiling light strip (the lit
## base times zr_e_in_strip_k).
@export var zr_e_in_energy: float = 1.25
@export var zr_e_in_back: Vector2 = Vector2(0.42, 0.24)
@export var zr_e_in_floor: Vector2 = Vector2(0.34, 0.2)
@export var zr_e_in_side: Vector2 = Vector2(0.14, 0.24)
@export var zr_e_in_ceil: float = 0.06
@export var zr_e_in_led_k: float = 1.6
@export var zr_e_in_led_step: float = 0.14
@export var zr_e_in_strip_k: float = 2.4
## Netrun E10 (user direction, refs/netrun_section: section cuts; E11: at the near kerb, the ground cut too): one section
## plane on the camera side, parallel to the run street, zr_e_cut_kerb_bu in front of the frontmost face of the reachable
## rooms (BStreetStage.e_cut_plane). Across their span (zr_e_cut_side_bu beyond them each side, up to zr_e_cut_head_bu over
## the highest top) everything of the city between the plane and the camera goes (the near side, the near half of the
## street, the ground), and what the cut lays open of a building reads as poche: a dark fill (Palette.NIGHT_STREET) with a
## thin bright edge (Palette.TEXT_MID times zr_e_cut_edge_gain) zr_e_cut_edge_bu wide along the plane. The ground block
## under grade (CityStreetRooms earth: dark strata zr_e_cut_strata_bu thick, a bright lip at grade and along the cut) runs
## back zr_e_cut_earth_back_bu past the deepest room under grade and down zr_e_cut_earth_foot_bu under it (at least
## zr_e_cut_earth_min_bu each way). Off = the E9 per-room face cuts alone.
@export var zr_e_cut_on: bool = true
@export var zr_e_cut_kerb_bu: float = 0.4
@export var zr_e_cut_side_bu: float = 40.0
@export var zr_e_cut_head_bu: float = 1.8
@export var zr_e_cut_edge_bu: float = 0.16
@export var zr_e_cut_edge_gain: float = 1.6
@export var zr_e_cut_earth_on: bool = true
@export var zr_e_cut_earth_back_bu: float = 1.5
@export var zr_e_cut_earth_foot_bu: float = 8.0
@export var zr_e_cut_earth_min_bu: float = 36.0
@export var zr_e_cut_strata_bu: float = 1.4
## E11: the ground block's poche and the strata contrast (each second band zr_e_cut_strata_k brighter).
@export var zr_e_cut_poche_col: Color = Color(0.11, 0.105, 0.16)
@export var zr_e_cut_strata_k: float = 0.12
## E11 (alt_E5): the strata tones by depth under grade: paving, fill (from zr_e_cut_strata_depth.x), clay (.y), rock (.z).
@export var zr_e_cut_strata_tones: bool = true
@export var zr_e_cut_strata_cols: PackedColorArray = PackedColorArray([Color(0.16, 0.17, 0.2), Color(0.32, 0.25, 0.14),
	Color(0.23, 0.17, 0.13), Color(0.17, 0.18, 0.22)])
@export var zr_e_cut_strata_depth: Vector3 = Vector3(0.6, 4.0, 8.0)
## A-192 (1, the user): a cut-off room is drawn as if it were no node: the ordinary facade (no cut, shutter, outline or tag);
## only reachable rooms are cut open.
@export var zr_e_cut_off_plain: bool = true
## E9: the close view's room is at most zr_e_close_room_h_max of the view height (the frame pulled back until it is).
@export var zr_e_close_room_h_max: float = 0.3
## E9: the route links run along the ground under the rooms: down zr_e_link_drop_px from the lower pin, across, up.
@export var zr_e_link_ground: bool = true
@export var zr_e_link_drop_px: float = 28.0
## E9: a line from the hover card to its room (zr_e_leader_px wide, in the hovered ink).
@export var zr_e_leader: bool = false  # R2c: no leader (a dashed line read as a route)
@export var zr_e_leader_px: float = 2.0
## E11d: the leader runs across under the card, then down onto the room's top (alt_E7's docked card), not diagonally.
@export var zr_e_leader_docked: bool = true
## E12 round 5: on the section stage the leader is a thin dashed line (px: width, dash) in the card's ink, up from the room
## a short elbow (px) and across to the card.
@export var zr_e_stage_leader_px: Vector2 = Vector2(1.25, 5.0)
@export var zr_e_stage_leader_elbow_px: float = 14.0
## E8: the route links stay out of the foreground: a link with an end off the frame (or under a HUD panel: the street map)
## is cut to a stub zr_e_link_stub_px long from its end in frame (0: not drawn; the edge pointer says where the room is);
## with no end in frame it is not drawn. The HUD panels are kept clear by zr_e_keep_out_pad_px.
@export var zr_e_link_stub_px: float = 0.0
@export var zr_e_keep_out_pad_px: float = 12.0
## E8: after the room fit, the group (the current room and its forks) is brought in full into the frame clear of the
## street map (BStreetStage.e_group_fit): centred across by a level slide, its middle zr_e_group_y_k down the free frame
## (close: zr_e_close_group_y_k) by a tilt about the eye, the frame widened zr_e_fit_grow_k a round (at most zr_e_group_iters
## rounds) until it fits.
@export var zr_e_fit_group: bool = true
@export var zr_e_group_y_k: float = 0.55
@export var zr_e_close_group_y_k: float = 0.5
@export var zr_e_group_iters: int = 8
## E8: the group fit never widens the frame past zr_e_group_max_k (close: zr_e_close_group_max_k) times the room fit's (a fork still out keeps its edge
## pointer) and tilts within zr_e_group_pitch_clamp (deg, down positive) to centre the group, the eye kept.
@export var zr_e_group_max_k: float = 1.5
@export var zr_e_close_group_max_k: float = 1.5
@export var zr_e_group_pitch_clamp: Vector2 = Vector2(-3.0, 4.0)
## E8: the close view tilts at most zr_e_close_group_tilt deg from its room fit to centre the group.
@export var zr_e_close_group_tilt: float = 3.0
## E8: the close view's room-name tag stands above each fork room's opening (not over its pin).
@export var zr_e_tag_above: bool = true
@export var zr_e_room_side_bu: float = 0.15
@export var zr_e_close_grow_max: int = 3
## Netrun E4: the close view keeps a section option in frame (true) or frames the frontage row alone (false: the coordinator's
## "the building row is the subject"; a section option then reads on the overview and the street map).
@export var zr_e_close_keep_section: bool = false

# ---------------------------------------------------------------- art lane A: netrun E, user rulings A-186

## A-186 (3): walked rooms stay open with their lights off (zr_e_light_walked_k the kit's own glow only, no lamp, spill or
## pool); the crew's pen line shows the path; zr_e_walked_x: a pen X over each walked room. The current room: a pen circle
## (radii zr_e_cur_ring_k x its pin) and a downward pen arrow zr_e_cur_arrow_px long (head .y) above its opening. No words
## for position (no YOU / JACK IN) and (5) no L1..Ln labels.
@export var zr_e_walked_x: bool = false
## A-210 (no hand-holding): both 0, so the current room carries no ring or arrow; YOU is its plate (zr_e_kit_c_plates).
@export var zr_e_cur_ring_k: float = 0.0
@export var zr_e_cur_arrow_px: Vector2 = Vector2.ZERO
## A-186 (4): the links are the wax pen (PencilSet) between the pins, in the state inks; ahead dashed (the what-if).
@export var zr_e_pen_links: bool = true
## A-186 (1): the section is the cut you peer into, at grade: no stairs down to the lower tier (zr_e_section_stairs).
@export var zr_e_section_stairs: bool = false
## A-186 (2): where the section holds no room, a rule fill (NetrunUnderFill): per lot-long cell and tier a kind drawn from the
## tier's weights (zr_e_fill_w_t0 under the road, zr_e_fill_w_t1 the lower tier: corridor, pipes, cables, tunnel, strata),
## a neighbour's kind weighted up by zr_e_fill_run_k (runs carry on), from the run's own stream (RngStreams.make_stream).
## Its colours and sizes: zr_e_fill_* below.
@export var zr_e_fill_on: bool = true
@export var zr_e_fill_w_t0: Dictionary = {"cables": 2.0, "corridor": 3.0, "pipes": 3.0, "strata": 1.0, "tunnel": 1.0}
@export var zr_e_fill_w_t1: Dictionary = {"cables": 1.0, "corridor": 1.0, "pipes": 3.0, "strata": 3.0, "tunnel": 3.0}
@export var zr_e_fill_run_k: float = 2.5
@export var zr_e_fill_proud_bu: float = 0.04
@export var zr_e_fill_pipe: Color = Color(0.2, 0.22, 0.26)
@export var zr_e_fill_pipe_hi: Color = Color(0.36, 0.4, 0.46)
@export var zr_e_fill_cable_cols: Array[Color] = [Color(0.85, 0.32, 0.18), Color(0.2, 0.6, 0.85), Color(0.75, 0.7, 0.2),
	Color(0.3, 0.3, 0.34)]
@export var zr_e_fill_corridor: Color = Color(0.13, 0.14, 0.17)
@export var zr_e_fill_corridor_lamp: Color = Color(0.95, 0.78, 0.5)
@export var zr_e_fill_tunnel: Color = Color(0.03, 0.03, 0.045)
@export var zr_e_fill_tunnel_lamp: Color = Color(0.55, 0.85, 0.95)
@export var zr_e_fill_strata: Array[Color] = [Color(0.16, 0.12, 0.1), Color(0.21, 0.16, 0.12), Color(0.12, 0.11, 0.11)]
## The close view frames the frontage row of the layers zr_e_close_layers.x .. .y round the current one (the subject: their
## frontage rooms).
@export var zr_e_close_layers: Vector2i = Vector2i(-1, 1)
## A-186 (7, the part in this slice): softer lights: the rooms' spill and glow pools scaled by zr_e_spill_k.
@export var zr_e_spill_k: float = 0.6
## The fill cells' shapes (CityStreetRooms._fill_cell), as shares of the cell (u across, f up): strata in zr_e_fill_strata_n
## bands; pipes at zr_e_fill_pipe_at, each zr_e_fill_pipe_h.x tall with a .y highlight on top; zr_e_fill_cable_n cables from
## zr_e_fill_cable_at.x up by .y, each .z tall; the corridor's lamp strip zr_e_fill_corridor_lamp_y and its door
## zr_e_fill_door (u0, u1, top); the tunnel's bore zr_e_fill_tunnel_bore (u0, u1, top) and lamps at zr_e_fill_tunnel_lamp_at,
## zr_e_fill_tunnel_lamp_box (half width, f0, f1).
@export var zr_e_fill_strata_n: int = 3
@export var zr_e_fill_pipe_at: PackedFloat32Array = PackedFloat32Array([0.28, 0.58])
@export var zr_e_fill_pipe_h: Vector2 = Vector2(0.16, 0.03)
@export var zr_e_fill_cable_n: int = 4
@export var zr_e_fill_cable_at: Vector3 = Vector3(0.62, 0.06, 0.025)
@export var zr_e_fill_corridor_lamp_y: Vector2 = Vector2(0.88, 0.93)
@export var zr_e_fill_door: Vector3 = Vector3(0.4, 0.6, 0.7)
@export var zr_e_fill_tunnel_bore: Vector3 = Vector3(0.08, 0.92, 0.82)
@export var zr_e_fill_tunnel_lamp_at: PackedFloat32Array = PackedFloat32Array([0.25, 0.75])
@export var zr_e_fill_tunnel_lamp_box: Vector3 = Vector3(0.03, 0.7, 0.76)
## E5: the overview frames the frontage row of the layers zr_e_over_layers.x .. .y round the current one (so a room reads at
## about 120-200 px), the camera panning along the run as the cell walks; the street map shows the rest.
@export var zr_e_over_layers: Vector2i = Vector2i(-2, 2)
## E11 (A-191, coordinator: the street side-on, near level; never tilt down to reach the deep rooms): zr_e_over_whole on, the
## overview frames every room of the run (BStreetStage.e_level_fit: the pitch kept, the frame slid level and up or down and
## widened zr_e_fit_grow_k a round, at most zr_e_over_max_k times the room fit's width); the section below grade is shown by
## the ground cut, not by the camera.
@export var zr_e_over_whole: bool = true
@export var zr_e_over_max_k: float = 8.0
## A-192 (3, the user: a slight oblique, long lens, close a zoom of the overview): zr_e_one_angle on, both views keep the
## e_cam angle (zr_e_yaw_deg / zr_e_pitch_deg; no pitch from an eye height, no tilt) and both fit by e_level_fit (close: the
## current room's level group, at most zr_e_close_group_max_k wide).
@export var zr_e_one_angle: bool = true
## E11b section framing (coordinator): a room stands at least zr_e_over_room_h_min (overview) / zr_e_close_room_h_min
## (close) of the view height (the frame never pulls back further; a room still out keeps its edge pointer, and an overview
## that cannot hold the whole run frames the current room and its forks: it scrolls with the run), and the grade sits
## zr_e_grade_y_k down the view (the section the lower part, the frontage above).
@export var zr_e_over_room_h_min: float = 0.14
@export var zr_e_close_room_h_min: float = 0.26
@export var zr_e_grade_y_k: float = 0.42
## A-195 (1, the user): no room labels (name tags, the vault's label) on the E street; the hover card and the street map
## carry the names. The 1 / 2 badges and YOU stay.
@export var zr_e_room_tags: bool = false
## E11b (A-195 (2)): the underground section on a slots_along-style plan (NetrunUnderStub until build's PG8a Underground
## lands): zr_e_ug_on lays every reachable section room into the plan's host volumes in node-id order (BStreetStage.
## e_layout_under: tier 0 into basements / service corridors, tier 1 into the metro / station / tunnel band, each nearest its
## own place along the street, never two in one stretch), all on one plane behind the cut, and draws the strata.
## The bands' bottoms (m under grade): paving, utilities, basements, sewer, the deep band; the utility band's runs (m),
## a stand-in lot (m) when the edge has none, the footing wall (m), the metro's share of the edge, the station (m), the
## rock drawn under the deep band (m); the gap between two rooms in one volume (BU) and a room's inset under a volume's top.
@export var zr_e_ug_on: bool = true
## E11c (coordinator on alt_E7): the run as one even grid on the cut (BStreetStage.e_layout_grid): a column per run level
## zr_e_grid_col_bu wide, the storey rows above grade zr_e_grid_row_bu apart from zr_e_grid_ground_bu over it (at most
## zr_e_grid_up_rows), the band rows under grade from the plan's basement and deep bands.
@export var zr_e_grid_on: bool = true
@export var zr_e_grid_col_bu: float = 8.0
@export var zr_e_grid_row_bu: float = 6.2
@export var zr_e_grid_ground_bu: float = 0.3
@export var zr_e_grid_up_rows: int = 2
## E11e (PG0 safe): the cells sized by the rooms: a column zr_e_grid_col_k times the widest room, a row zr_e_grid_row_k times
## the tallest (zr_e_grid_col_bu / _row_bu only with no room box).
@export var zr_e_grid_col_k: float = 1.45
@export var zr_e_grid_row_k: float = 1.15
## E11e: the section draws build's PG8a Underground (BCityMap.underground_for(run).to_dict(), stretched along the grid) when
## there is one; the stub (NetrunUnderStub) is the fallback (golden mode, the planner off).
@export var zr_e_ug_real: bool = true
## E11d (coordinator): the current room's forks sit at most zr_e_grid_fork_rows rows from its row in their columns (a view
## rule: a frontage fork stays above grade, a section fork under it).
@export var zr_e_grid_fork_rows: int = 1
## E11d: a fork whose row by the current room is taken (two forks in one column) takes the row on the current room's other
## side, across grade if need be (a view rule: the grid cell, not the room's place, decides its row).
@export var zr_e_grid_fork_cross: bool = true
## E11d: the section's infrastructure kit (CityStreetRooms.under_kit): on, the sizes (x: a pipe, y: the bay / rib pitch,
## z: a column, w: an inset; BU), the lit colour of strips and windows and the train's light (half light, alt_E7).
@export var zr_e_ug_kit_on: bool = true
@export var zr_e_ug_kit: Vector4 = Vector4(0.35, 2.4, 0.3, 0.3)
@export var zr_e_ug_kit_lit: Color = Color(0.85, 0.8, 0.6)
@export var zr_e_ug_train_k: float = 0.5
@export var zr_e_ug_bands_m: PackedFloat32Array = PackedFloat32Array([0.6, 2.4, 12.9, 15.9, 26.5])
@export var zr_e_ug_run_m: Vector2 = Vector2(12.0, 30.0)
@export var zr_e_ug_lot_m: float = 20.0
@export var zr_e_ug_footing_m: float = 0.8
@export var zr_e_ug_metro_share: float = 0.55
@export var zr_e_ug_station_m: float = 34.0
@export var zr_e_ug_rock_m: float = 40.0
@export var zr_e_ug_gap_bu: float = 0.6
@export var zr_e_ug_inset_bu: float = 0.25
## The stub's strata half width across the street (m; PG8a's y0 / y1).
@export var zr_e_ug_half_w_m: float = 15.0
## The strata colours by kind (unlit, the section's poche) and their outline (a thin bright edge round every volume and room
## void, Palette.TEXT_MID times zr_e_cut_edge_gain), the outline zr_e_ug_edge_bu wide.
@export var zr_e_ug_cols: Dictionary = {"fill": Color(0.46, 0.36, 0.22), "utility": Color(0.26, 0.28, 0.33),
	"duct_bank": Color(0.31, 0.31, 0.35), "basement": Color(0.21, 0.21, 0.25), "footing": Color(0.38, 0.38, 0.42),
	"service_corridor": Color(0.23, 0.24, 0.3), "sewer": Color(0.34, 0.24, 0.19), "metro": Color(0.19, 0.2, 0.26),
	"station": Color(0.25, 0.26, 0.32), "tunnel": Color(0.22, 0.21, 0.24), "rock": Color(0.27, 0.28, 0.34),
	"storm": Color(0.16, 0.2, 0.22), "water_table": Color(0.12, 0.2, 0.26), "data_vault": Color(0.1, 0.12, 0.18),
	"clay": Color(0.16, 0.18, 0.23)}
@export var zr_e_ug_edge_bu: float = 0.05
## E11d: the section face stands at the cut (zr_e_ug_face_bu behind the plane), the reachable rooms' voids holes in it;
## off: on the ground block's back (the street behind the cut lids it from an eye over grade).
@export var zr_e_ug_at_cut: bool = true
@export var zr_e_ug_face_bu: float = 0.08
## E5: the current and walked rooms' kit colour mixed only zr_e_ours_k toward the Cell's lime (the pen circle and arrow say
## which room is ours, so the room keeps its own light and reads as a lit interior, not a pale block).
@export var zr_e_ours_k: float = 0.0
## E6 (fit by room size, not by the option set): the cameras size the frame from the anchor room (the current one): its front
## face spans zr_e_close_room_frac (close) / zr_e_over_room_frac (overview) of the view width. Off-frame options get an edge
## pointer instead of growing the frame. zr_e_room_fit false: the E4 option-set fit (e_fit).
@export var zr_e_room_fit: bool = true
@export var zr_e_close_room_frac: float = 0.28
@export var zr_e_over_room_frac: float = 0.126
## E6 close: the eye zr_e_close_eye_storeys storeys above the anchor room's grade, looking at the room's mid-height (the pitch
## follows from the eye distance, held within zr_e_close_pitch_clamp degrees); no slide up.
@export var zr_e_close_eye_storeys: float = 1.5
@export var zr_e_close_pitch_clamp: Vector2 = Vector2(-3.0, 4.0)
## E6 overview: the anchor's frontage foot at zr_e_base_y_k down the view, the span's frontage rooms centred across.
@export var zr_e_over_fit_iters: int = 3
## E6 edge pointers: an off-frame next room's pen arrow at the frame edge (inset zr_e_edge_inset_px), length and head (px).
@export var zr_e_edge_inset_px: float = 46.0
## E13 k5: a next room with this share of its rect on screen shows its own number tag and takes no edge pointer.
@export var zr_e_edge_seen_k: float = 0.5
@export var zr_e_edge_arrow_px: Vector2 = Vector2(38.0, 12.0)
## E6 room outlines (A-186 7): every room's projected opening in its state colour: line width (px), the ahead rooms' alpha,
## the cut-off rooms' X alpha.
@export var zr_e_frame_w_px: float = 1.5
@export var zr_e_frame_ahead_a: float = 0.45
@export var zr_e_frame_cut_a: float = 0.6
## E6: the hover card's room picture as a duotone in the room's kind colour: the tint's gain and the share of the still's own
## colour kept.
@export var zr_e_pic_tint_gain: float = 1.35
@export var zr_e_pic_tint_keep: float = 0.15

## Netrun E12 (section stage, coordinator 2026-11-18): the street view drawn on a purpose-built stage (NetrunSectionStage, its
## own SubViewport and world) instead of the live city cut into a section; the live city stays as it is for every other
## view. Off: the E11 path on the live city. Sizes in stage metres (m).
@export var zr_e_stage_on: bool = false
## Netrun E13 (user ruling, option A: the 2D E7 kit; KIT_SPEC.md): the netrun street drawn by NetrunKitStage from the pure
## placements of NetrunKitCompose (the kit: content/netrun_kit/netrun_kit.tres). Wins over zr_e_stage_on.
@export var zr_e_kit_on: bool = true
## N3D spike 3 (art/netrun-3d-spike): the kit stage swapped for the layered 3D diorama (NetrunN3dStage) on the same composer
## and the same HUD; needs zr_e_kit_on. Off: the 2D kit stage as R2c. Ships ON (designer A-222.1, 2026-11-20, "switch on 3D");
## off (a tool or a config copy), the view builds the 2D kit stage (test_netrun_n3d_flag).
@export var zr_n3d_on: bool = true
## The kit camera: the overview a storey zr_e_kit_over_room_k of the frame's height (alt_E7 at st14's scale: 5-6 columns),
## centred on the current room and its forks, the grade zr_e_kit_grade_y_k down the frame; the close view a storey
## zr_e_kit_close_room_k of it, the current room and its forks within 1 / zr_e_kit_close_pad.
@export var zr_e_kit_over_room_k: float = 0.13
@export var zr_e_kit_grade_y_k: float = 0.4
@export var zr_e_kit_close_room_k: float = 0.17
@export var zr_e_kit_close_pad: float = 1.3
## The kit frontage: a building's storeys drawn (min, max; its real storeys clamped; the far city band stands on the low
## roofs, so the sky shows over them), the share of fill pockets left plain ground, the share of the metro's car slots
## with a car and of a station's figure slots with a figure, the rain layer's opacity.
@export var zr_e_kit_storeys: Vector2i = Vector2i(2, 3)
## The storeys over grade the far city band stands on (it shows over the low roofs and in open lots).
@export var zr_e_kit_sky_base_storeys: float = 0.0
## k6: lit window rows per storey (the kit proof's two), the share of rooms that take a host-matching kit room kind with no
## node type of its own (look only), and whether the view logs the plan's lookups that found no piece.
@export var zr_e_kit_win_rows: int = 2
@export var zr_e_kit_room_flavour_k: float = 0.0
@export var zr_e_kit_log_misses: bool = true
## k7: the infrastructure roles (tags.role) seated in the room rows' free cells with the cross sections, of the run's PG8a
## kinds only (KIT_SPEC rule 5).
@export var zr_e_kit_fill_roles: Array[String] = ["cable_vault", "risers", "pump_room", "sump", "valve_chamber"]
## k8: the share of fill pockets with a second row over them; the PG8a kinds whose runs are dressed (props by role: a pipe
## at zr_e_kit_course_crown_k of its height, a lamp string under it, floor props of zr_e_kit_floor_props on
## zr_e_kit_prop_share of the slots, on a floor zr_e_kit_course_floor_k up, a water line zr_e_kit_water_px high in sewers
## and drains); the node types whose rooms have someone in them (a figure prop; no figure at an empty post); the rooms
## ahead's brightness; the scenery's desaturation and brightness (the lit route drawn plain over it); the close view's
## grade at least zr_e_kit_close_band_k down the frame (a thin street band over rooms under grade).
@export var zr_e_kit_fill_row2_k: float = 0.8
@export var zr_e_kit_dress_kinds: Array[String] = ["service_corridor", "sewer", "storm", "tunnel", "utility"]
@export var zr_e_kit_course_crown_k: float = 0.12
@export var zr_e_kit_course_floor_k: float = 0.1
@export var zr_e_kit_floor_props: Array[String] = ["puddle", "crate", "drum", "lamp"]
@export var zr_e_kit_prop_share: float = 0.6
@export var zr_e_kit_water_px: float = 22.0
@export var zr_e_kit_crew_types: Array[String] = ["fight", "elite", "boss", "event", "shop"]
@export var zr_e_kit_side_k: float = 0.7
@export var zr_e_kit_scene_desat: float = 0.4
@export var zr_e_kit_scene_dim: float = 0.92
@export var zr_e_kit_close_band_k: float = 0.18
## R2b: the close frame's top at most this share of the frame over the highest of its rooms and the grade (no empty sky).
@export var zr_e_kit_close_top_k: float = 0.12
## The glow of a PG8a run's own light pool (scenery; the kit proof draws it off).
@export var zr_e_kit_run_glow_k: float = 0.15
## A PG8a run with less than this share of its length clear of the rooms takes its own course under the room rows.
@export var zr_e_kit_run_seen_k: float = 0.5
@export var zr_e_kit_ground_share: float = 0.0
@export var zr_e_kit_car_share: float = 0.7
@export var zr_e_kit_figure_share: float = 0.5
@export var zr_e_kit_rain_k: float = 0.5
## The kit's glow layers (kit pass 1: sprite + 1.0 x glow is E7's next / current room, + 0.5 the ahead look): the gain of a
## room's or stair's glow by its light state, a lit window's or ground floor's, any other glowing piece's; a walked or
## cut-off room's brightness; the route colours a white glow (tags.glow_tint route_state: stairs, doors) is tinted by.
@export var zr_e_kit_glow_k: Dictionary = {"lead": 1.0, "you": 1.0, "side": 0.5, "off": 0.0}
@export var zr_e_kit_glow_win_k: float = 0.8
@export var zr_e_kit_glow_piece_k: float = 0.8
@export var zr_e_kit_off_k: float = 0.55
@export var zr_e_kit_route_cols: Dictionary = {"lead": Color(1.0, 0.62, 0.2), "you": Color(0.45, 0.9, 1.0),
	"side": Color(0.55, 0.62, 0.8), "off": Color(0.2, 0.2, 0.25)}
## The kit elements no kit field tells apart, as family stems (a family that begins with one is that element; every
## other piece is picked by its fields): the facade wall, pier, floor slab and coping; the metro station's platform,
## columns and sign.
@export var zr_e_kit_elements: Dictionary = {"wall": "facade_wall", "pier": "facade_pier", "slab": "facade_slab",
	"coping": "facade_coping", "platform": "feature_metro_platform", "column": "feature_metro_column",
	"metro_sign": "feature_metro_sign"}
## The kit's facade details (pass 2): the seat of each tags.detail (fascia over the ground floor, blade at a side from
## the first floor, high on the top storey) and each seat's share of buildings; the most roof clutter pieces a roof takes.
@export var zr_e_kit_detail_seats: Dictionary = {"fascia_sign": "fascia", "blade_sign": "blade", "billboard_wall": "high"}
@export var zr_e_kit_detail_share: Dictionary = {"fascia": 0.55, "blade": 0.35, "high": 0.25}
@export var zr_e_kit_clutter_max: int = 3
## NetrunKitBuildings (the one adapter to S5's building fields; slice-1 stopgap until S5 merges): the corp tower's
## least storeys (in a corp precinct), the industrial class's most storeys and its share, the office class's least
## storeys, the storeys per step up a class's types.
@export var zr_e_kit_corp_min_floors: int = 10
@export var zr_e_kit_ind_max_floors: int = 3
@export var zr_e_kit_ind_share: float = 0.2
@export var zr_e_kit_office_min_floors: int = 6
@export var zr_e_kit_floors_per_type: float = 4.0
## Netrun FASTPATH rev 2 (R1): the kit proof's composition rules (kit_proof.py build()) as NetrunKitCompose's numbers, kit
## px in the composer's frame (x from the street's left edge, y down, grade at 0). grid: column 0's room x, the stair gap
## between columns, the street's right margin past the last column, the frontage base over grade, band row 0's top under
## grade, a band room's floor and a band feature's floor in its row, an above-grade room's lift off the frontage base;
## the far city band's and the haze's bottoms (off the frontage base), the frame's top over grade (the rain's top), the
## section's depth under grade, the utility pipes' bottom and the grade line's, the picture's ground colour.
@export var zr_e_kit_c_grid: Dictionary = {"col_x0": 150.0, "gap": 120.0, "margin_r": 90.0, "frontage_y": -96.0,
	"band0_y": 90.0, "room_floor": 250.0, "feature_floor": 255.0, "up_lift": 10.0, "sky_band_dy": 10.0, "haze_dy": -60.0,
	"frame_top": -920.0, "depth": 1375.0, "pipes_y": 160.0, "grade_dy": 12.0, "bg": Color(0.0549, 0.0392, 0.0941)}
## facade: the window rows a storey (their bottoms over the storey's base), the bays' first inset, last margin and pitch,
## the clearance under the roof, the lit share and the lit glow (base + span in steps), the clearance round an
## above-grade room, the parapet's drop under the roof; the signs (one per sign_pitch px of frontage, their bottoms
## between sign_y over the frontage base, the kinds' weights, the tries to find a free spot, the margin); the roof
## clutter (one per clutter_pitch px, standing clutter_dy into the roof).
@export var zr_e_kit_c_facade: Dictionary = {"win_rows": [150.0, 30.0], "win_x0": 30.0, "win_x_end": 60.0, "win_pitch": 90.0,
	"win_top": 20.0, "lit_share": 0.34, "lit_glow": 0.5, "lit_glow_span": 0.5, "lit_glow_steps": 50, "room_pad": 30.0,
	"parapet_dy": 16.0, "sign_pitch": 300.0, "sign_y": [250.0, 720.0], "sign_kinds": {"fascia_sign": 0.45,
	"blade_sign": 0.3, "billboard_wall": 0.25}, "sign_tries": 32, "sign_margin": 20.0, "clutter_pitch": 250.0,
	"clutter_dy": 2.0}
## R2c: the frontage by building type (typed): the kit's ground floor for the type (retail, lobby, roller door) along
## storey 0 (clear of rooms; its glow ground_glow, seeded down to half), ribbon windows on an office type's upper storeys, a clerestory under each storey of an
## industrial type, punched windows otherwise; off, the proof's punched windows everywhere (the E7 moment). The street's
## life (street_life): people on the pavement every figure_pitch, kerb clutter (props of prop_roles) every prop_pitch,
## puddles on the road every puddle_pitch (puddle_dy over grade), each with seeded jitter (px).
@export var zr_e_kit_c_frontage: Dictionary = {"typed": false, "ground_glow": 0.3, "clerestory_dy": 40.0, "street_life": false,
	"figure_pitch": 230.0, "prop_pitch": 330.0, "prop_roles": ["crate", "drum"], "puddle_pitch": 520.0, "puddle_dy": 8.0,
	"jit": 70.0}
## The metro: a station's platform floor over the line's floor, its columns' first inset and pitch, a bench every other
## bay bench_dx in, a platform figure every figure_pitch px (seeded jitter within figure_jit), the figures' drop into the
## platform, the first car past the platform, the car pitch, the cars' and the sign's lift.
@export var zr_e_kit_c_metro: Dictionary = {"platform_dy": 22.0, "column_x0": 120.0, "column_pitch": 320.0, "bench_dx": 140.0,
	"figure_pitch": 210.0, "figure_jit": 60.0, "figure_dy": 3.0, "car_lead": 60.0, "car_pitch": 640.0, "car_dy": 52.0,
	"sign_x": 420.0, "sign_dy": 208.0}
## The links: a lift's and its cab's inset in the gap, a same-row passage's floor drop and height; the light by link
## state (route colour 0..255 and glow) and a room's glow by its state.
## R2 (NetrunKitInput, the real run's adapter; coordinator ruling (b): the utility rooms are below-grade DRESSING): a
## building's storeys (clamped, less a seeded share of a storey off the roof in roof_step steps), the storeys over an
## above-grade room's row a building keeps; the under-grade rows (their count); the volumes' bottoms in a band row (off
## its feature floor: a tall gallery, the two gallery tiers, the two duct tiers, a cross section) and their heights; a
## cross section's inset in its cell and the run beside it (from run_dx to the next column); the left margin's risers;
## the metro band's top and floor under grade (a street without a metro: its PG8a deep level there, deep_dy over the
## floor, deep_h tall); a basement two rows deep from this PG8a depth (m); the PG8a kinds a row-2
## cell shows as a cross section (the kit has a section piece for); the share of free
## gaps with a valve chamber; the dressing table (role -> weight) when the street's PG8a names no infrastructure role.
@export var zr_e_kit_c_under: Dictionary = {"storeys": [2.0, 6.0], "roof_step": 0.25, "roof_cut": 0.5, "up_room_storeys": 1.5,
	"rows": 3, "gallery_tall_dy": 10.0, "gallery_tall_h": 240.0, "tier_dy": [130.0, 5.0], "tier_h": 120.0, "duct_dy": [140.0, 60.0],
	"duct_h": 60.0, "section_dy": 20.0, "section_dx": 40.0, "section_w": 200.0, "run_dx": 250.0, "risers_w": 150.0,
	"risers_top_dy": 10.0, "metro_top": 900.0, "metro_floor": 1200.0, "basement_deep_m": 10.0, "deep_kinds": ["service_corridor/deep", "tunnel/undercity"], "deep_dy": 40.0, "deep_h": 220.0, "section_kinds": ["sewer", "metro"], "valve_share": 0.5,
	"valve_w": 130.0, "valve_floor": 400.0, "valve_dx": -5.0,
	"dressing": {"cable_vault": 1.0, "pump_room": 1.0, "sump": 1.0}, "open_lot_max": 760.0, "fill_drop": 0.5}
## R2b: the deep level's dressing (a street without a metro: its PG8a deep run in the metro band), at the metro band's
## density: the run's floor and ceiling insets in its piece (px), hanging lamps (the kit's lamps of light lamp_light) every
## lamp_pitch, floor props of prop_roles every prop_pitch, non-metro figures every figure_pitch (the metro's), jitter (px).
@export var zr_e_kit_c_deep: Dictionary = {"floor_inset": 18.0, "ceil_inset": 52.0, "figure_dy": 3.0, "lamp_light": "warm",
	"lamp_pitch": 360.0, "prop_roles": ["crate", "drum", "puddle"], "prop_pitch": 260.0, "figure_pitch": 210.0, "jit": 60.0}
## R2b / A-210: the in-world name plates and captions (plain signage, no frames or rings): plate text by the room's host
## place (its piece's e7_place), else its kit kind; the vault's own name; YOU on the current room; above-grade office
## plates by storey (floors). Captions name the strata (by material) and the PG8a volumes (by kind; runs at least
## volume_min_w px). Text sizes, insets and the dim strength (px, 0..1); YOU, the next rooms and the vault are full;
## screen_px: a plate's least size on screen (captions 0.8 of it).
## depth_steps: the strata's value (colour multiplier) top down, the last for the deep rock and anything under it.
@export var zr_e_kit_c_plates: Dictionary = {"screen_px": 12.0, "plate_px": 26.0, "plate_dx": 8.0, "plate_dy": 8.0, "caption_px": 20.0,
	"caption_x": 14.0, "caption_pad": 6.0, "volume_min_w": 200.0, "dim": 0.45, "you": "YOU", "vault": "HQ DATA VAULT",
	"floors": ["GROUND FLOOR", "2ND FLOOR", "3RD FLOOR"],
	"places": {"office": "GROUND FLOOR", "basement": "BASEMENT", "service": "SERVICE CORRIDOR", "utilities": "UTILITIES",
		"sewer": "SEWER", "undercity": "UNDERCITY TUNNEL", "metro": "METRO BOX"},
	"kinds": {"router": "ROUTER", "terminal": "TERMINAL", "mainframe": "MAINFRAME", "server_rack": "SERVER RACK",
		"cache": "CACHE"},
	"strata": {"paving": "PAVING", "fill": "FILL", "clay": "CLAY", "water": "WATER TABLE", "rock": "ROCK"},
	"volumes": {"utility": "PIPE GALLERY", "sewer": "SEWER MAIN", "service_corridor": "SERVICE CORRIDOR",
		"tunnel": "UNDERCITY TUNNEL", "metro": "METRO LINE", "basement": "BASEMENT"},
	"depth_steps": [1.0, 0.94, 0.86, 0.8, 0.72, 0.62]}
## R2b: the hover card's dock: kept pad px clear of the composed rooms and pins, tried every step px down each edge.
## key_w: the weight of the current, next and hovered rooms against any other room when no spot is free.
@export var zr_e_kit_c_dock: Dictionary = {"pad": 12.0, "step": 24.0, "key_w": 50.0, "near_cover": 0.1}
## R2b: every node type's kit room kinds (its own first; the next, seeded, when a neighbour already shows that kind; the
## boss the vault), and the kit's host variants (tags.e7_place) a room may take by its zone and band row when a neighbour
## already shows its plain room.
@export var zr_e_kit_c_rooms: Dictionary = {"kinds": {"fight": ["router", "courier_hall", "workshop", "tunnel_room"],
	"elite": ["router", "lab"], "event": ["terminal", "office", "basement_room"], "shop": ["mainframe"],
	"rack": ["server_rack"], "boss": ["vault"]}, "places": {"up": ["office"], "row0": ["basement", "utilities"],
	"row1": ["service", "utilities"], "row2": ["sewer", "undercity", "service"]}}
## up_shaft (R2c): a link from a room over grade rides its gap's shaft from that room's floor (routes cross grade only
## inside a shaft); off, the shaft starts at grade (the proof's E7 moment).
@export var zr_e_kit_c_links: Dictionary = {"up_shaft": true, "lift_dx": 10.0, "cab_dx": 25.0, "tunnel_dy": 5.0, "tunnel_h": 190.0,
	"cols": {"walked": [212, 255, 0], "next": [255, 150, 40], "ahead": [246, 246, 250]},
	"glow": {"walked": 1.0, "next": 1.0, "ahead": 0.5}, "room_glow": {"walked": 0.0, "current": 1.0, "next": 1.0, "ahead": 0.5}}
## The grid: a column per run level zr_e_stage_col_m apart; a room zr_e_stage_room_m (w, h, d); storey rows above grade from
## zr_e_stage_ground_m over grade zr_e_stage_up_pitch_m apart (zr_e_grid_up_rows of them); band rows under grade with their
## tops zr_e_stage_under_tops_m under grade; zr_e_stage_side_m of frontage and section past the first and last column.
@export var zr_e_stage_col_m: float = 5.6
@export var zr_e_stage_room_m: Vector3 = Vector3(4.4, 3.7, 3.2)
@export var zr_e_stage_ground_m: float = 0.35
## The rooms above grade are zr_e_stage_up_room_h_m tall (alt_E7: the storeys over the street smaller than the section's
## rooms, so the frontage and the skyline band fit above grade).
@export var zr_e_stage_up_room_h_m: float = 3.0
@export var zr_e_stage_up_pitch_m: float = 3.5
@export var zr_e_stage_under_tops_m: PackedFloat32Array = PackedFloat32Array([1.8, 6.9])
@export var zr_e_stage_side_m: float = 1.2
## E12 round 7 (coordinator ruling, alt_E7): which side of grade a room is drawn on, by its kind (view only; the rules'
## rooms and route are untouched): its kit kind's zone ("up" in a building, "under" below grade), else its place's, else
## its record's. Ties in a full zone go by node id (NetrunSectionLayout.lay).
@export var zr_e_stage_zone_on: bool = true
@export var zr_e_stage_zone_kinds: Dictionary = {"router": "under", "terminal": "under", "server_rack": "up", "mainframe": "up",
	"bio_lab": "up"}
@export var zr_e_stage_zone_places: Dictionary = {"parking deck": "under", "loading dock": "under", "maintenance shaft": "under",
	"sublevel archive": "under", "lobby": "up", "3rd floor offices": "up", "atrium": "up", "skybridge": "up", "server floor": "up",
	"courier hall": "up", "cafeteria": "up", "security desk": "up", "street level": "up", "roof relay": "up"}
## E12 round 5 (alt_E7's hand-placed rooms, NetrunSectionLayout.shape): a room's width zr_e_stage_room_w_k (min, max) of
## zr_e_stage_room_m.x (within its column, zr_e_stage_room_gap_m short of the column line; against a stair shaft at the
## column's room width), its height by kind (share of its row), the share of rooms that take the free row over theirs and the
## free cell beside theirs (a double-width hall).
@export var zr_e_stage_room_w_k: Vector2 = Vector2(0.8, 1.3)
@export var zr_e_stage_room_gap_m: float = 0.3
@export var zr_e_stage_room_h_kinds: Dictionary = {"terminal": 0.76, "router": 0.88, "server_rack": 0.94, "mainframe": 1.0,
	"bio_lab": 1.0}
@export var zr_e_stage_tall_share: float = 0.3
@export var zr_e_stage_hall_share: float = 0.35
## The street between the frontage (z 0) and the section face at the kerb (z = zr_e_stage_street_m), the sidewalk's share of
## it, and how deep the section runs under grade (its strata stretched to it; the frame's bottom).
@export var zr_e_stage_street_m: float = 3.6
@export var zr_e_stage_walk_k: float = 0.3
@export var zr_e_stage_depth_m: float = 19.0
## The camera (alt_E7, A-192): a long lens (vertical fov, degrees), its yaw and pitch (degrees); the overview fits the grid's
## width with the grade zr_e_stage_grade_y_k down the frame; the close view is the same camera on the current column and its
## forks, zr_e_stage_close_cols columns across, their middle zr_e_stage_close_y_k down the frame.
@export var zr_e_stage_fov: float = 20.0
@export var zr_e_stage_yaw: float = 10.0
@export var zr_e_stage_pitch: float = -8.0
@export var zr_e_stage_grade_y_k: float = 0.48
## E12 round 5: the overview pulled back this much past the grid's width (alt_E7: the street's skyline band in frame).
@export var zr_e_stage_over_pull: float = 1.0
## E12 round 6: the overview fits the whole run (L1 .. Ln) into the frame less this share on the right (the docked card).
@export var zr_e_stage_over_reserve_k: float = 0.22
## E12 round 7: the overview frames this many columns (in the frame less the reserve), centred on the current room and its
## forks (0: the whole run).
@export var zr_e_stage_over_cols: float = 4.8
## E12 round 6, the illustrated finish (NetrunSectionStage's ink pass): on / off; the ink (x px wide, y / z the value-step
## edge's low / high, w its alpha), its colour, the depth step (relative) that inks; grime (x amount, y grain, z scale px).
@export var zr_e_stage_ink_on: bool = true
@export var zr_e_stage_ink: Vector4 = Vector4(1.6, 0.035, 0.11, 1.0)
@export var zr_e_stage_ink_col: Color = Color(0.04, 0.03, 0.07)
@export var zr_e_stage_ink_depth: float = 0.012
@export var zr_e_stage_grime: Vector3 = Vector3(0.1, 0.035, 60.0)
@export var zr_e_stage_close_cols: float = 6.0
@export var zr_e_stage_close_y_k: float = 0.56
## The close view: a room zr_e_stage_close_room_k of the frame height (alt_E7: 25-30 %), pulled back so the current room
## and its forks span at most 1 / zr_e_stage_close_pad of it. The section lines on the stage: their width (m) and the edge
## gain (Palette.TEXT_MID times it).
@export var zr_e_stage_close_room_k: float = 0.19
@export var zr_e_stage_close_pad: float = 1.35
@export var zr_e_stage_line_m: float = 0.035
@export var zr_e_stage_line_gain: float = 0.7
## The frontage: each column's building zr_e_stage_bld_h_m tall (min, max; seeded per column), its facade tone one of
## zr_e_stage_facade_cols, graded zr_e_stage_front_grade (x brightness, y saturation; alt_E7: ~35 % darker, ~40 % less
## saturated than E6); windows (x w, y h, z bay, w storey; m), the lit share, their lit and dark tones.
@export var zr_e_stage_bld_h_m: Vector2 = Vector2(7.6, 9.8)
@export var zr_e_stage_facade_cols: PackedColorArray = PackedColorArray([Color(0.3, 0.2, 0.34), Color(0.22, 0.2, 0.3),
	Color(0.36, 0.24, 0.36), Color(0.2, 0.18, 0.26), Color(0.28, 0.23, 0.3)])
@export var zr_e_stage_front_grade: Vector2 = Vector2(0.74, 0.85)
@export var zr_e_stage_win_m: Vector4 = Vector4(0.75, 0.95, 1.4, 3.5)
@export var zr_e_stage_win_lit: float = 0.24
@export var zr_e_stage_win_lit_col: Color = Color(0.95, 0.68, 0.4)
@export var zr_e_stage_win_dark_col: Color = Color(0.07, 0.07, 0.11)
## The skyline band behind the frontage: zr_e_stage_sky_back_m behind it, heights (min, max), graded zr_e_stage_sky_grade;
## the sky's colour.
@export var zr_e_stage_sky_back_m: float = 34.0
@export var zr_e_stage_sky_h_m: Vector2 = Vector2(8.0, 21.0)
@export var zr_e_stage_sky_grade: Vector2 = Vector2(0.42, 0.5)
@export var zr_e_stage_sky_col: Color = Color(0.05, 0.045, 0.08)
## E12 round 5: the sky's glow over the skyline (its colour, gain, height m) and the rain in front of the frontage (streaks,
## their length m (min, max), colour and gain).
@export var zr_e_stage_sky_glow_col: Color = Color(0.42, 0.16, 0.5)
@export var zr_e_stage_sky_glow_gain: float = 0.32
@export var zr_e_stage_sky_glow_h_m: float = 30.0
## E12 round 7: the skyline's lit window share (its own, not the frontage's).
@export var zr_e_stage_sky_win_lit: float = 0.42
@export var zr_e_stage_rain_n: int = 420
@export var zr_e_stage_rain_len_m: Vector2 = Vector2(0.5, 1.4)
@export var zr_e_stage_rain_col: Color = Color(0.45, 0.6, 0.85)
@export var zr_e_stage_rain_gain: float = 0.22
## The wet street and the sidewalk, the kerb's lit line.
@export var zr_e_stage_road_col: Color = Color(0.13, 0.13, 0.18)
@export var zr_e_stage_walk_col: Color = Color(0.2, 0.2, 0.25)
## The poché edge width round every open room above grade (m; the section's ground behind every stratum is zr_e_ug_cols
## "clay", its edges zr_e_ug_edge_bu).
@export var zr_e_stage_edge_m: float = 0.07
## Netrun E12: the section painter's colours (NetrunSectionPaint; alt_E5-E7 e5/e6/e7_scene.py, sRGB): the ground bands, the
## three materials (brick, concrete, steel), the cavities, the infrastructure dressing, METRO LINE 2, the edges.
@export var zr_e_stage_sec_cols: Dictionary = {"paving_t": Color(0.330, 0.300, 0.400),
	"paving_b": Color(0.280, 0.250, 0.350), "fill_t": Color(0.440, 0.340, 0.260), "fill_b": Color(0.380, 0.290, 0.220),
	"clay_t": Color(0.370, 0.270, 0.220), "clay_b": Color(0.290, 0.210, 0.190), "rock_t": Color(0.270, 0.210, 0.340),
	"rock_b": Color(0.210, 0.160, 0.280), "deep_t": Color(0.190, 0.140, 0.260), "deep_b": Color(0.130, 0.100, 0.190),
	"band_clay_hi": Color(0.400, 0.300, 0.240), "band_clay_lo": Color(0.250, 0.180, 0.160),
	"band_rock_hi": Color(0.310, 0.240, 0.380), "band_rock_lo": Color(0.180, 0.130, 0.250),
	"pebble_hi": Color(0.478, 0.408, 0.337), "pebble_lo": Color(0.220, 0.180, 0.173),
	"crack_hi": Color(0.360, 0.280, 0.440), "crack_lo": Color(0.130, 0.100, 0.190),
	"strata_line": Color(0.549, 0.549, 0.627), "hatch": Color(0.588, 0.612, 0.698), "brick": Color(0.392, 0.298, 0.235),
	"brick_l": Color(0.314, 0.227, 0.188), "conc": Color(0.310, 0.270, 0.380), "conc_d": Color(0.230, 0.190, 0.300),
	"steel": Color(0.150, 0.270, 0.310), "steel_l": Color(0.240, 0.450, 0.490), "cav": Color(0.105, 0.085, 0.135),
	"pipe_a": Color(0.220, 0.500, 0.530), "pipe_b": Color(0.510, 0.424, 0.275), "pipe_c": Color(0.376, 0.392, 0.455),
	"pipe_d": Color(0.260, 0.550, 0.470), "cable_a": Color(0.314, 0.784, 0.863), "cable_b": Color(0.588, 0.510, 0.275),
	"cable_c": Color(0.431, 0.431, 0.510), "tray": Color(0.300, 0.270, 0.360), "bracket": Color(0.260, 0.220, 0.320),
	"car": Color(0.204, 0.212, 0.259), "car_top": Color(0.180, 0.188, 0.235), "wheel": Color(0.086, 0.086, 0.118),
	"crate": Color(0.251, 0.204, 0.180), "crate_l": Color(0.282, 0.227, 0.196), "drum": Color(0.227, 0.196, 0.180),
	"drum_l": Color(0.314, 0.259, 0.220), "rack": Color(0.141, 0.165, 0.220), "rack_led": Color(0.353, 0.439, 0.549),
	"water": Color(0.16, 0.40, 0.45), "water_l": Color(0.5, 0.85, 0.9), "tank_in": Color(0.102, 0.118, 0.157),
	"pump": Color(0.235, 0.376, 0.408), "pump_l": Color(0.353, 0.510, 0.533), "bore": Color(0.090, 0.080, 0.130),
	"rib": Color(0.180, 0.140, 0.230), "bolt": Color(0.471, 0.486, 0.549), "ring_in": Color(0.431, 0.447, 0.510),
	"train": Color(0.431, 0.455, 0.518), "train_win": Color(0.745, 0.722, 0.627), "track": Color(0.275, 0.282, 0.329),
	"tile": Color(0.275, 0.259, 0.251), "tile_l": Color(0.329, 0.314, 0.298), "lamp": Color(0.824, 0.784, 0.667),
	"platform": Color(0.360, 0.330, 0.400), "edge_strip": Color(0.784, 0.706, 0.353),
	"column": Color(0.330, 0.300, 0.400), "car_body": Color(0.494, 0.518, 0.580), "car_roof": Color(0.431, 0.455, 0.518),
	"car_in_t": Color(0.769, 0.745, 0.659), "car_in_b": Color(0.588, 0.565, 0.502), "seat": Color(0.314, 0.361, 0.471),
	"pole": Color(0.863, 0.863, 0.894), "door": Color(0.376, 0.392, 0.455), "figure": Color(0.784, 0.769, 0.706),
	"bench": Color(0.275, 0.251, 0.235), "line_sign": Color(0.133, 0.141, 0.188), "sign_cyan": Color(0.361, 0.882, 1.000),
	"chiller": Color(0.275, 0.306, 0.361), "chiller_fin": Color(0.180, 0.204, 0.251), "duct": Color(0.310, 0.290, 0.380),
	"duct_l": Color(0.230, 0.210, 0.300), "fanbox": Color(0.251, 0.267, 0.322), "fan": Color(0.157, 0.173, 0.220),
	"ptank": Color(0.376, 0.329, 0.251), "wall_panel": Color(0.310, 0.260, 0.360),
	"wall_line": Color(0.240, 0.200, 0.300), "door_steel": Color(0.170, 0.260, 0.300),
	"door_top": Color(0.160, 0.140, 0.220), "knob": Color(0.706, 0.706, 0.745), "junction": Color(0.353, 0.361, 0.416),
	"transformer": Color(0.251, 0.259, 0.306), "fins": Color(0.353, 0.361, 0.408), "switch": Color(0.212, 0.220, 0.267),
	"stair": Color(0.055, 0.051, 0.086), "stair_nose": Color(0.471, 0.486, 0.549), "edge_hi": Color(0.769, 0.808, 0.910)}
## The painter's depths under grade (m): the ground bands' tops (fill, clay, rock, deep; the paving above the first), the
## shallow services' band (top, bottom), METRO LINE 2's platform level (top, bottom), the walls round a band row's cells
## (above and below its rooms) and the train's light (alt_E7: half).
@export var zr_e_stage_bands_m: PackedFloat32Array = PackedFloat32Array([0.5, 2.0, 7.6, 15.4])
@export var zr_e_stage_services_m: Vector2 = Vector2(0.55, 1.45)
@export var zr_e_stage_metro2_m: Vector2 = Vector2(11.0, 15.6)
@export var zr_e_stage_cell_wall_m: float = 0.45
@export var zr_e_stage_train_k: float = 1.35
## The frontage's dress: the share of buildings with a sign (a blade or a band over the shops, in a neon of the palette,
## graded zr_e_stage_front_grade), its glow's gain; roof clutter per building (at most; boxes, tanks, an antenna).
@export var zr_e_stage_sign_share: float = 0.7
@export var zr_e_stage_sign_glow: float = 0.3
@export var zr_e_stage_roof_items: int = 3
## The stage's rooms: their light times zr_e_stage_room_gain (alt_E7's lit boxes), a soft halo in the route state's colour
## round a room on the route, zr_e_stage_halo_m wide at zr_e_stage_halo_gain.
@export var zr_e_stage_room_gain: float = 1.6
@export var zr_e_stage_halo_m: float = 0.7
@export var zr_e_stage_halo_gain: float = 0.5
## E12 hierarchy: only YOU and the forks at full light (and their halos); every other room on the stage at zr_e_stage_dim_k.
@export var zr_e_stage_dim_k: float = 0.35
## E12 round 7: the current room a step under the forks (they hold the brightest light), and the forks' warm glow (their
## colour toward zr_e_stage_side_warm).
@export var zr_e_stage_you_k: float = 0.8
@export var zr_e_stage_fork_warm_k: float = 0.3
## E12 round 5: every other cut room still a lit interior: its light at least zr_e_stage_side_floor_k of a lit room's, its
## colour zr_e_stage_side_tint_k toward warm or cool (seeded by node id).
@export var zr_e_stage_side_floor_k: float = 0.22
@export var zr_e_stage_side_tint_k: float = 0.75
@export var zr_e_stage_side_warm: Color = Color(1.0, 0.62, 0.32)
@export var zr_e_stage_side_cool: Color = Color(0.32, 0.75, 0.9)
## E12 lit dioramas: the stage rooms' interior light (StreetRoomKit interior keys over the E9 dark ones): the back wall
## (foot, top), the floor (window, back), the side walls (window, back), the ceiling, the base's tint toward the kind's
## colour; the furniture's tone (the kind colour times it: silhouettes against the light).
@export var zr_e_stage_in_back: Vector2 = Vector2(0.95, 0.5)
@export var zr_e_stage_in_floor: Vector2 = Vector2(0.8, 0.42)
@export var zr_e_stage_in_side: Vector2 = Vector2(0.32, 0.55)
@export var zr_e_stage_in_ceil: float = 0.12
@export var zr_e_stage_in_tint_k: float = 0.55
@export var zr_e_stage_in_prop_k: float = 0.08
## E12 room dress on the stage: a figure's height (share of the room), the floor light pool's and the ceiling lamp's
## glow gains.
@export var zr_e_stage_figure_k: float = 0.58
@export var zr_e_stage_pool_gain: float = 0.6
@export var zr_e_stage_cone_gain: float = 0.35
## E12: each room's light spilling onto the wall / section round it (zr_e_stage_spill_m past its opening, its gain).
@export var zr_e_stage_spill_m: float = 1.5
@export var zr_e_stage_spill_gain: float = 0.3
## E12 route on the stage: link widths px (walked, next, hovered, ahead), the walked line's light (lamp off), the floor
## line's lift over a room's floor (m).
@export var zr_e_stage_link_px: Vector4 = Vector4(2.5, 7.5, 8.0, 2.5)
## The arrowhead into a fork room (px).
@export var zr_e_stage_arrow_px: float = 17.0
@export var zr_e_stage_walked_k: float = 0.55
@export var zr_e_stage_floor_lift_m: float = 0.12
## E12 value: the section painter's colours graded (x brightness, y saturation; alt_E7 is darker and deeper than E6).
@export var zr_e_stage_sec_grade: Vector2 = Vector2(0.54, 1.3)

## A-186 facade rules (D:/rc_tmp/critic/world/FACADE_RULES.md; FacadeRules, shaders/city/facade_rules.gdshaderinc): the
## buildings' windows on a real structure (storeys, corner piers, equal bays, storefronts) and lit by occupancy units
## (flats, office zones, floors, shop units) over the time of night, never per pane. `fr_on` the master switch; per view
## (CityView3D.band_lock): the city map, the raid city and the netrun street. Off = every view as before. Designer 11-18
## (Q3): the city map keeps its lit sparkle for now and `fr_on_city_map` is the art lane's call (off: the sparkle stays).
@export var fr_on: bool = true
@export var fr_on_city_map: bool = false
@export var fr_on_raid: bool = true
@export var fr_on_street: bool = true
## Metres per BU (FACADE_RULES A0: zr_floor_bu 1.8 BU per 3.0 m storey): derived from `scale` (PG0: the one metre).
@export var fr_m_per_bu: float = 1.667
## Types (FacadeRules.TYPE_*): 0 residential, 1 office, 2 industrial, 3 corp tower. Per type (index = type), metres:
## the typical storey, the ground storey, the least crown / parapet over the top floor, the corner pier, the bay target,
## a mechanical floor every n floors (0 = none; an office seeds its own in fr_mech_office; it takes one typical storey), the window (width, height), its sill over the floor, the
## curtain wall's mullion pitch (0 = punched windows).
@export var fr_storey_m: PackedFloat32Array = PackedFloat32Array([3.0, 3.9, 4.5, 4.2])
@export var fr_ground_m: PackedFloat32Array = PackedFloat32Array([3.0, 5.0, 6.0, 9.0])
@export var fr_ground_retail_m: float = 4.5
@export var fr_crown_m: PackedFloat32Array = PackedFloat32Array([1.0, 3.0, 0.8, 6.0])
@export var fr_pier_m: PackedFloat32Array = PackedFloat32Array([0.6, 0.9, 0.6, 1.2])
@export var fr_bay_m: PackedFloat32Array = PackedFloat32Array([3.0, 7.5, 6.0, 9.0])
@export var fr_mech_every: PackedInt32Array = PackedInt32Array([20, 15, 0, 15])
@export var fr_win_m: PackedVector2Array = PackedVector2Array([Vector2(1.5, 1.6), Vector2(1.5, 2.1), Vector2(1.5, 1.4), Vector2(1.5, 3.5)])
@export var fr_sill_m: PackedFloat32Array = PackedFloat32Array([0.9, 0.8, 0.0, 0.35])
@export var fr_mullion_m: PackedFloat32Array = PackedFloat32Array([0.0, 1.5, 0.0, 1.5])
## A curtain wall's glazing stops this far (m) short of each bay's columns; its mullions are this wide (m).
@export var fr_col_m: float = 0.15
@export var fr_mullion_w_m: float = 0.06
## An office building's mechanical floor every n floors, seeded once per building in this range (FACADE_RULES A3).
@export var fr_mech_office: Vector2i = Vector2i(12, 18)
## Punched windows: one per bay at most `fr_one_win_k` of the bay wide; two (each at most `fr_two_win_k` of its half bay) on
## `fr_two_win_share` of the buildings, and only on bays of at least `fr_two_win_min_bay_m`. A residential rear face's
## windows are `fr_rear_win_k` (width, height) of the front's.
@export var fr_one_win_k: float = 0.8
@export var fr_two_win_k: float = 0.6
@export var fr_two_win_share: float = 0.5
@export var fr_two_win_min_bay_m: float = 3.3
@export var fr_rear_win_k: Vector2 = Vector2(0.8, 0.85)
## The ground storey: the shop units' posts (m) at each bay side, an office / corp lobby's glazing up to this share of
## the ground storey, a residential entrance door (width, height m), an industrial front's roller doors up to this height (m).
@export var fr_shop_post_m: float = 0.1
@export var fr_lobby_k: float = 0.85
@export var fr_door_m: Vector2 = Vector2(1.2, 2.4)
@export var fr_roller_h_m: float = 4.5
## The lit stair core: residential buildings over this many floors (and every office).
@export var fr_stair_min_floors: int = 7
## The floor line (slab edge) thickness (m) and how dark; residential walls show it only with `fr_res_slab_lines`.
@export var fr_slab_m: float = 0.3
@export var fr_slab_dark: float = 0.35
@export var fr_res_slab_lines: bool = false
## Typology (FACADE_RULES A1): a corp tower is a corp HQ / landmark prism, or a corp-territory building at least this tall
## (m); industrial is a territory in `fr_ind_terrs` at most `fr_ind_max_h_m` tall, or any building that low on a footprint of at
## least `fr_ind_min_fp_m2`; an office is at least `fr_office_min_h_m` tall and wins its seeded `fr_office_share`; the rest
## is residential. A retail ground floor on `fr_retail_share` of the residential and office buildings with a street front.
@export var fr_corp_min_h_m: float = 60.0
@export var fr_ind_terrs: PackedStringArray = PackedStringArray(["meridian"])
@export var fr_ind_max_h_m: float = 14.0
@export var fr_ind_min_fp_m2: float = 900.0
@export var fr_office_min_h_m: float = 30.0
@export var fr_office_share: float = 0.6
@export var fr_retail_share: float = 0.7
## Faces (A2): a face is a front when a street lot lies within `fr_front_max_m` of it; a party wall when another building
## stands within `fr_party_gap_m`.
@export var fr_front_max_m: float = 12.0
@export var fr_party_gap_m: float = 1.5
## Units (A5): a residential flat spans this many bays (seeded per building in the range); an office building lights per
## half floor on `fr_office_half_share` of buildings, else per floor; a shop unit spans 1..`fr_shop_bays_max` bays.
@export var fr_flat_bays: Vector2i = Vector2i(2, 4)
@export var fr_office_half_share: float = 0.5
@export var fr_shop_bays_max: int = 2
## Occupancy (A5): the share of units lit per type row (residential, office, industrial, corp, retail) at the hour bands'
## centres `fr_occ_hours` (h; after midnight counts on, 24.5 = 00:30). Linear between centres, flat outside.
@export var fr_occ_hours: PackedFloat32Array = PackedFloat32Array([20.0, 22.5, 24.5, 27.5])
@export var fr_occ: PackedFloat32Array = PackedFloat32Array([
	0.60, 0.45, 0.25, 0.08,
	0.45, 0.20, 0.10, 0.05,
	0.30, 0.30, 0.30, 0.30,
	0.55, 0.40, 0.30, 0.25,
	0.95, 0.80, 0.35, 0.15])
## The time of night (h) per view, read only through `facade_hour`: the netrun street at `fr_street_hour`, the city map
## and the raid city at `fr_map_hour`. Designer 11-18 (Q8): the game stays at night; both are fixed night hours and there
## is no cycle (facade_hour is the seam for a later clock).
@export var fr_street_hour: float = 23.0
@export var fr_map_hour: float = 23.0
## A lit unit's colour per type (residential warm, office cool white, industrial sodium, corp pale) and the retail units';
## a residential unit is a TV-blue room on `fr_tv_share`. Per unit brightness in `fr_dim_min`..1; an unlit window behind
## curtains keeps `fr_curtain_k` of a lit one's; the stair core (one bay column of residential towers and offices) at
## `fr_stair_k`.
@export var fr_unit_cols: PackedColorArray = PackedColorArray([Color(1.0, 0.68, 0.36), Color(0.82, 0.9, 1.0), Color(1.0, 0.62, 0.22), Color(0.9, 0.95, 1.0)])
@export var fr_retail_col: Color = Color(1.0, 0.85, 0.6)
@export var fr_tv_col: Color = Color(0.45, 0.6, 1.0)
@export var fr_tv_share: float = 0.12
@export var fr_dim_min: float = 0.6
@export var fr_curtain_k: float = 0.12
@export var fr_stair_k: float = 0.45
## The pier / spandrel tone against the wall (1 = the wall), and the storefront's riser, transom and fascia heights (m).
@export var fr_pier_k: float = 0.86
@export var fr_spandrel_k: float = 0.7
@export var fr_shop_m: Vector3 = Vector3(0.4, 3.2, 0.8)
## Window-to-wall ratio bands per type (residential, office, industrial max, corp curtain wall), FACADE_RULES / PROCGEN S6.
@export var fr_wwr_bands: PackedVector2Array = PackedVector2Array([Vector2(0.2, 0.35), Vector2(0.4, 0.7), Vector2(0.0, 0.1), Vector2(0.7, 0.9)])
## B4 details (procgen slice 6; DECISIONS "Facade: designer rulings 11-18"): fire escapes on 3-7 storey residential
## walk-ups, rear and side faces always and front faces too (Q5: fronts are not capped by ruling; `fr_fe_front_share` is
## the share that reads), the geometry waiting for its slice. Holograms (Q6, slice 6/9, nothing built yet): above roofs or
## projected off building sides like a cantilevered sign, not only on HQs and landmarks; `fr_holo_per_district` caps
## the towers per district until that slice sets its own rule.
@export var fr_fe_floors: Vector2i = Vector2i(3, 7)
@export var fr_fe_front_share: float = 0.5
@export var fr_holo_per_district: int = 3


## A-190 / designer 11-18 (Q8): the facade hour of a view role (&"street" the netrun street, else the city map and the
## raid city), read from config: fixed night hours, no cycle. The one seam a later clock replaces.
func facade_hour(role: StringName) -> float:
	return fr_street_hour if role == &"street" else fr_map_hour
