class_name CityKitConfigData
extends Resource
## Art city kit 1 (A-208 keyframe, RECIPE "A-208" sections 6, 7, 9, 10): the numbers of the city's sign / clutter / life kit
## (`CityKit208`): blade signs and wall / roof billboards, holo ads, storefronts, roof and wall clutter, the beacon recolour and the
## steam life layer. Every piece has its own switch. Lengths are metres (converted with `CityConfig.fr_m_per_bu`). Read-only at
## runtime; the shipped values live in `content/config/city/city_kit.tres`.
##
## clutter_k = clamp((clutter_wealth - wealth) / clutter_span, 0, 1) multiplies every clutter share (poor = more clutter).
## Each piece's quads carry a distance LOD (`lod_px_*`: the least screen pixels per BU at which the piece still draws, read by
## `city_neon.gdshader` on an orthographic camera) and a per-chunk cap (`cap_*` per `CityConfig.chunk_lots` square).

const CONFIG_PATH := "res://content/config/city/city_kit.tres"
## The ad layouts a billboard or holo can take: logos, type and abstract product shapes only (A-213: no figures, no faces).
const AD_LAYOUTS: Array[StringName] = [&"glyph_text", &"stripes", &"two_blocks", &"logo_ring"]

@export_group("Switches")
@export var kit_on: bool = true
@export var blades_on: bool = true
@export var billboards_on: bool = true
@export var holo_on: bool = true
@export var storefront_on: bool = true
@export var clutter_on: bool = true
## The roof string lights (part of the clutter piece, with their own switch).
@export var lights_on: bool = true
@export var beacon_on: bool = true
@export var life_on: bool = true

@export_group("Palette")
## The sign palette (RECIPE 6: pink, cyan, amber, violet, mint, cream, Halcyon); no red (A-214).
@export var palette: Array[Color] = []
## Warm / cream storefront colours, and the muted awning colours.
@export var fascia_warm: Array[Color] = []
@export var awning_cols: Array[Color] = []
## Dark backing of a sign box (emission), and the clutter body tones (top, side).
@export var backing: Color = Color(0.025, 0.025, 0.035)
@export var clutter_top: Color = Color(0.15, 0.15, 0.17)
@export var clutter_side: Color = Color(0.07, 0.07, 0.09)

@export_group("Blades")
## Street class (CityStreetsConfigData.CLASSES) -> the share of a front's blade slots that carry a blade.
@export var blade_share: Dictionary = {&"arterial": 0.60, &"collector": 0.50, &"local": 0.35, &"lane": 0.30}
@export var blade_old_k: float = 1.3
@export var blade_old_age: float = 0.5
@export var blade_every_m: float = 8.0
@export var blade_min_h_m: float = 6.0
@export var blade_w_m: float = 1.3
@export var blade_h_m: Vector2 = Vector2(5.0, 10.0)
@export var blade_z0_m: float = 3.5
## Glyph pitch (m) up the blade, and the share of glyph blocks left out (the blade reads as lettering).
@export var blade_glyph_m: float = 1.1
@export var blade_glyph_gap: float = 0.15
@export var blade_dead: float = 0.12
@export var blade_flicker: float = 0.10
@export var dead_k: float = 0.10
@export var flicker_k: float = 0.45
@export var blade_gain: float = 1.4

@export_group("Billboards")
## Look land use -> wall billboard share (`_else` for the rest).
@export var billboard_wall_share: Dictionary = {&"commercial": 0.60, &"cbd": 0.60, &"mixed": 0.60, &"_else": 0.45}
@export var billboard_min_storeys: int = 4
@export var billboard_w_m: Vector2 = Vector2(7.0, 14.0)
@export var billboard_aspect: Vector2 = Vector2(0.45, 0.7)
@export var billboard_base: Vector2 = Vector2(0.45, 0.70)
@export var billboard_gain: float = 1.25
## A tower (at least `billboard_tower_storeys`) takes a board of this share of its wall's width, at most `billboard_tower_max_m`.
@export var billboard_tower_storeys: int = 12
@export var billboard_tower_share: Vector2 = Vector2(0.35, 0.6)
@export var billboard_tower_max_m: float = 32.0
## Roof billboards on legs: buildings of at most `billboard_roof_max_storeys` on an arterial front.
@export var billboard_roof_share: float = 0.35
@export var billboard_roof_max_storeys: int = 6
@export var billboard_roof_leg_m: float = 2.5

@export_group("Holo")
## Roof holo: corp towers, and cbd office towers at the smaller share; cantilevered `holo_gap_m` over the roof.
@export var holo_corp: float = 1.0
@export var holo_cbd: float = 0.15
@export var holo_gap_m: float = 2.8
@export var holo_w_m: Vector2 = Vector2(12.0, 18.0)
@export var holo_h_m: Vector2 = Vector2(9.0, 14.0)
## Over-street holo ads near wealthy blocks: a building at or over `holo_street_min_wealth` on a front of at most `holo_street_class`
## (index into CLASSES; collector = 2) takes one at `holo_street_share`, over its street `holo_street_z_m` up.
@export var holo_street_share: float = 0.07
@export var holo_street_min_wealth: float = 0.6
@export var holo_street_class: int = 2
@export var holo_street_z_m: Vector2 = Vector2(14.0, 22.0)
@export var holo_gain: float = 1.5

@export_group("Storefront")
## Every street front of a `retail_ground` building: a lit band (`storefront_band_m`), a neon fascia strip (`storefront_fascia_m`), an
## awning outside the corp precinct; a shop bay every `storefront_bay_m`.
@export var storefront_band_m: Vector2 = Vector2(0.3, 2.4)
@export var storefront_fascia_m: Vector2 = Vector2(2.6, 3.2)
@export var storefront_bay_m: float = 6.0
@export var storefront_gain: float = 1.35
@export var storefront_warm_share: float = 0.6
@export var storefront_vacancy: float = 0.10
@export var awning_share: float = 0.45
@export var awning_depth_m: float = 1.4

@export_group("Clutter")
@export var clutter_wealth: float = 0.6
@export var clutter_span: float = 0.4
## Shares (each x clutter_k; tanks and string lights keep a floor).
@export var ac_per_bay: float = 0.10
@export var ac_bay_m: float = 3.3
## At most this many wall AC units per building.
@export var ac_max: int = 4
@export var tank_share: float = 0.40
@export var tank_floor_k: float = 0.3
@export var antenna_share: float = 0.35
@export var dish_share: float = 0.30
@export var roof_lights_share: float = 0.45
@export var roof_lights_floor_k: float = 0.35
@export var roof_light_every_m: float = 1.1
@export var roof_light_cols: Array[Color] = []
## At most this many dots per string of roof lights.
@export var roof_light_max: int = 20
@export var laundry_share: float = 0.35
@export var cloth_cols: Array[Color] = []
@export var cable_share: float = 0.25
## Only roofs at least this wide (m) each way carry roof clutter; the least building height (m) for wall AC units.
@export var roof_min_side_m: float = 5.2
@export var wall_ac_min_h_m: float = 6.0

@export_group("Corp tint")
## S9e.2 (designer 2026-11-21, "shading toward a corporation color but random still"): every building in a corporation's territory pulls its
## facade albedo (brightness kept) toward that corporation's colour by a seeded random amount in min..max (by building seed). Neutral lots: none.
## `corp_tint_solace_k` scales it in Solace territory so its accepted pale grey-green look holds. max 0 = off.
@export var corp_tint_min: float = 0.10
@export var corp_tint_max: float = 0.45
@export var corp_tint_solace_k: float = 0.5

@export_group("Beacons")
## Tall buildings (at least `beacon_min_m`) carry beacons on their roof corners; the mast tips (CityNeonKit.masts) and the A-213
## antenna's light bar take the beacon colour too. Designer A-223.5 (2026-11-20): "Keep them Red and actually make them bright
## lights": red beacons are exempt from the no-new-red rule (A-214; `validate` skips `beacon_cols`). Each light is a small hot core
## (`beacon_size_m`, `beacon_gain`) plus a flat glow sprite in the screen plane (`city_neon_haze.gdshader` mode 11: a near-white
## centre fading to red, a soft halo and a short horizontal flare; a disc and a star, never a ball on a stick, A-213), at least
## `beacon_glow_min_px` across on screen so it reads at district and map, and an optional slow blink phase-offset per building.
@export var beacon_min_m: float = 45.0
## S9e.1 (designer 2026-11-21, "too many roof red lights"): the share of beacon-eligible buildings that keep their beacon (1 = all). The tallest keep
## theirs first: rank = height + `beacon_share_jitter_m` x a hash of the building key.
@export_range(0.0, 1.0) var beacon_share: float = 0.34
@export var beacon_share_jitter_m: float = 12.0
@export var beacon_cols: Array[Color] = []
@export var beacon_size_m: float = 0.9
@export var beacon_gain: float = 2.0
## Glow sprite: half-height (m), the least half-height on screen (px), gain, the near-white core colour, the core share of the
## sprite, and the horizontal flare (sprite width over height).
@export var beacon_glow_m: float = 10.0
@export var beacon_glow_min_px: float = 8.0
@export var beacon_glow_gain: float = 1.6
@export var beacon_core_col: Color = Color(1.0, 0.86, 0.80)
@export var beacon_core_share: float = 0.26
@export var beacon_flare: float = 1.8
## A-223.6 ("Bigger and brighter"): a soft wide halo ring out to the sprite edge at this level (0 = none).
@export var beacon_halo_a: float = 0.22
## Blink: period (s; 0 = steady), the lit share of a period, and the level between flashes (1 = steady). The phase is a hash of the
## building's layout key (no RNG); under reduce effects it stays lit (rc_live = 0).
@export var beacon_blink_s: float = 2.6
@export var beacon_blink_duty: float = 0.55
@export var beacon_blink_floor: float = 0.35

@export_group("Life")
## Steam: roof vents (`vent_share` x clutter_k) and manholes (`manhole_share` of street lots) as rising additive puffs.
@export var vent_share: float = 0.30
@export var manhole_share: float = 0.06
@export var steam_col: Color = Color(0.78, 0.78, 0.88)
@export var steam_gain: float = 0.35
@export var steam_w_m: float = 4.0
@export var steam_h_m: float = 14.0

@export_group("Street light")
## Art city kit 1 (judges' gap "unlit streets and empty voids"): street-level light as additive ground shapes in the haze mesh, never
## a real light: lamp pools under `CityView3D.lamp_lots` (the post's own streetlights), storefront spill out of every retail street
## front, and wet-road reflection streaks (a lamp's or a shop bay's colour smeared toward the camera, `wet_len_k` x the light's
## height long). The piece switch and one per part.
@export var street_light_on: bool = true
@export var pools_on: bool = true
@export var spill_on: bool = true
@export var wet_on: bool = true
## Share of the lamps that get a pool (they stand ~3 BU apart; pools overlap), its radius (m), colour (linear) and gain.
@export var pool_share: float = 0.5
@export var pool_r_m: float = 7.0
@export var pool_col: Color = Color(1.0, 0.70, 0.40)
@export var pool_gain: float = 0.30
## Spill: how far out of the wall (m), its gain on the bay colour (CityKit208's storefront bay colours, the piece on or off).
@export var spill_depth_m: float = 6.0
@export var spill_gain: float = 0.30
## Wet streaks: length per m of the light's height, width (m), gain; the lamp height (m) for a lamp's streak; share of shop bays.
@export var wet_len_k: float = 1.4
@export var wet_w_m: float = 1.1
@export var wet_gain: float = 0.35
@export var wet_lamp_h_m: float = 4.5
@export var wet_bay_share: float = 0.6
## Height (BU) the ground shapes float over the terrain: over the A2 road decks (0.06) and the network decal (0.15), which hid them at
## 0.03 in the first kit1 street light captures.
@export var street_lift_bu: float = 0.25
@export var lod_px_street: float = 1.0
@export var cap_pools: int = 40
@export var cap_spill: int = 16

@export_group("Roof prop shapes")
## A-213 (2026-11-20): the exported water tank (on legs) and antenna (mid bulge, red tip) read as standing figures; with this on,
## `CityRoofProps.mesh_of` serves `CityRoofPropShapes`' tank on a solid plinth and yagi antenna with an amber light instead. Rule
## compliance, not a look piece: it is independent of `kit_on`.
@export var roof_shapes_on: bool = true
## Tank: radius, plinth height, body height, cone cap height (BU); body and plinth colours (vertex colour, the export's tank brown).
@export var tank_r: float = 0.9
@export var tank_plinth_h: float = 0.35
@export var tank_body_h: float = 1.1
@export var tank_cap_h: float = 0.3
@export var tank_col: Color = Color(0.44, 0.37, 0.31)
@export var tank_plinth_col: Color = Color(0.25, 0.22, 0.19)
## Antenna (drawn CityRoofProps.ANTENNA_DRAWN tall): mast width, base block height (BU), cross-arms (x: height share, y: length BU;
## alternate arms turn 90 degrees; none shipped: in the kit1 A-213 captures crossed arms read as a stick figure with its arms out),
## the light bar (x: length, y: height and depth, BU; flat, never a ball on a stick; its colour is beacon_cols[0]), the body colour.
@export var antenna_mast_w: float = 0.09
@export var antenna_base_h: float = 0.25
@export var antenna_arms: Array[Vector2] = []
@export var antenna_light: Vector2 = Vector2(0.45, 0.08)
@export var antenna_col: Color = Color(0.24, 0.24, 0.29)

@export_group("Park trees (A-213)")
## A-213 (2026-11-20): judges read the park and apron tree domes (CityParkKit, 1-2 BU, dark on the dark lawn) as crowds at map and
## district. With `park_canopy_on` each clump is one merged canopy instead of 3-5 separate small domes: a main dome of radius
## `park_canopy_r_bu` (BU, half-width) with `park_canopy_lobes` lobes of `park_canopy_lobe_k` x its radius, set at most
## `park_canopy_spread` x its radius from its centre (always overlapping it: one silhouette, never a lone dot), flatter
## (`park_canopy_h_k` x the radius tall), in dark teal-greens `park_canopy_cols` with an inked lower rim (`park_canopy_rim` x the
## colour). `park_canopy_min_district_px`: the least canopy width on screen at the district pose (ortho 440 at 1920 px), the
## person-scale floor the canopy test holds (test_city_park_canopy). Solace parks keep their own greens (CityConfig).
@export var park_canopy_on: bool = true
@export var park_canopy_r_bu: Vector2 = Vector2(3.4, 4.6)
@export var park_canopy_lobes: Vector2i = Vector2i(3, 5)
@export var park_canopy_lobe_k: float = 0.7
@export var park_canopy_spread: float = 0.6
@export var park_canopy_h_k: float = 0.55
@export var park_canopy_cols: Array[Color] = [Color(0.17, 0.44, 0.26), Color(0.21, 0.48, 0.28), Color(0.15, 0.40, 0.25), Color(0.23, 0.46, 0.24)]
@export var park_canopy_rim: float = 0.45
@export var park_canopy_min_district_px: float = 18.0
## DENSE4B: the apron (shore and bare-lot lawn) canopies draw this many times the park radius: the lone dark clumps on the shore read as people (A-213 panel, 3 of 9 judges).
@export var apron_canopy_k: float = 2.2
## DENSE4B: the same for the raster park lots outside the Solace parks (a lone park lot on the shore drew small clumps too).
@export var park_canopy_k: float = 1.8

@export_group("LOD and caps")
## Least screen px per BU at which a piece draws (0 = always); per-chunk caps.
@export var lod_px_blade: float = 0.9
@export var lod_px_billboard: float = 0.5
@export var lod_px_holo: float = 0.0
@export var lod_px_storefront: float = 0.9
@export var lod_px_clutter: float = 2.0
@export var lod_px_lights: float = 1.2
@export var lod_px_beacon: float = 0.0
## A-223.6: the roof-corner beacon glows draw only from this zoom (ortho is the view width: district 440 is about 4.4 px per BU at 1920 px, map 1300 about 1.5), so at
## map each tall building shows one mast light, not a clump of three.
@export var lod_px_beacon_glow_corner: float = 2.5
@export var lod_px_life: float = 1.2
@export var cap_blades: int = 10
@export var cap_billboards: int = 3
@export var cap_holo: int = 1
@export var cap_storefront: int = 16
@export var cap_clutter: int = 10
@export var cap_lights: int = 3
@export var cap_steam: int = 2


## Capture tools only (tools/city_kit/city_kit_capture.gd --ab_off): a config `shipped` serves instead of the file, so one run can
## shoot the city with a piece off and on. Never set by game code.
static var tool_override: CityKitConfigData = null


## The shipped config (a fresh default one when the file is missing; `tool_override` when a capture tool set one).
static func shipped() -> CityKitConfigData:
	if tool_override != null:
		return tool_override
	if ResourceLoader.exists(CONFIG_PATH):
		return load(CONFIG_PATH) as CityKitConfigData
	return CityKitConfigData.new()


## clutter_k of a building of `wealth` (0 at or over `clutter_wealth`).
func clutter_k(wealth: float) -> float:
	return clampf((clutter_wealth - wealth) / maxf(clutter_span, 0.001), 0.0, 1.0)


## S9e.2: the share of building seed `seed` (INSTANCE_CUSTOM.z) pulled toward its territory corporation's colour; `terr_idx` 0 (neutral) = none, 1 (Solace) scaled.
## Mirrors `city_building.gdshader` (fract(seed x 29.37 + 0.31) between min and max). Deterministic by seed.
func corp_tint_of(seed: float, terr_idx: int) -> float:
	if terr_idx <= 0 or corp_tint_max <= 0.0:
		return 0.0
	var u := fposmod(seed * 29.37 + 0.31, 1.0)
	return lerpf(corp_tint_min, corp_tint_max, u) * (corp_tint_solace_k if terr_idx == 1 else 1.0)


## The problems of this config (empty when valid): non-empty palettes, no red emitter (A-214), sane ranges, caps of at least 1.
func validate() -> Array[String]:
	var out: Array[String] = []
	for nm: String in ["palette", "fascia_warm", "awning_cols", "roof_light_cols", "cloth_cols", "beacon_cols", "park_canopy_cols"]:
		# A-223.5: the beacons are red by designer ruling (exempt from A-214); every other palette refuses red.
		var red_ok := nm == "beacon_cols"
		var cols: Array = get(nm)
		if cols.is_empty():
			out.append("%s is empty" % nm)
		for c: Color in cols:
			var hd := c.h * 360.0
			if not red_ok and c.s > 0.35 and (hd < 20.0 or hd > 345.0):
				out.append("%s holds a red colour %s (A-214)" % [nm, str(c)])
	for nm: String in ["blade_h_m", "billboard_w_m", "billboard_aspect", "billboard_base", "billboard_tower_share", "holo_w_m", "holo_h_m", "holo_street_z_m", "storefront_band_m", "storefront_fascia_m"]:
		var v: Vector2 = get(nm)
		if v.x <= 0.0 or v.y < v.x:
			out.append("%s must be 0 < x <= y" % nm)
	if clutter_span <= 0.0 or blade_every_m <= 0.0 or storefront_bay_m <= 0.0 or roof_light_every_m <= 0.0 or ac_bay_m <= 0.0:
		out.append("spans and spacings must be positive")
	if beacon_glow_m <= 0.0 or beacon_flare < 1.0 or beacon_blink_s < 0.0 or beacon_blink_duty <= 0.0 or beacon_blink_duty > 1.0 or beacon_blink_floor < 0.0 or beacon_blink_floor > 1.0 or beacon_halo_a < 0.0:
		out.append("beacon glow / blink out of range")
	if beacon_share < 0.0 or beacon_share > 1.0 or beacon_share_jitter_m < 0.0 or corp_tint_min < 0.0 or corp_tint_max < corp_tint_min or corp_tint_max > 1.0 or corp_tint_solace_k < 0.0 or corp_tint_solace_k > 1.0:
		out.append("beacon share / corp tint out of range")
	if pool_r_m <= 0.0 or spill_depth_m <= 0.0 or wet_w_m <= 0.0 or wet_len_k <= 0.0:
		out.append("street light sizes must be positive")
	if park_canopy_r_bu.x <= 0.0 or park_canopy_r_bu.y < park_canopy_r_bu.x or park_canopy_lobes.x < 0 or park_canopy_lobes.y < park_canopy_lobes.x or park_canopy_lobe_k <= 0.0 or park_canopy_spread < 0.0 or park_canopy_spread >= 1.0 or park_canopy_h_k <= 0.0 or park_canopy_rim < 0.0:
		out.append("park canopy out of range (lobes must overlap the main dome: spread under 1)")
	for c: Color in [pool_col]:
		if c.s > 0.35 and (c.h * 360.0 < 20.0 or c.h * 360.0 > 345.0):
			out.append("pool_col is red (A-214)")
	for nm: String in ["cap_blades", "cap_billboards", "cap_holo", "cap_storefront", "cap_clutter", "cap_lights", "cap_steam", "cap_pools", "cap_spill"]:
		if int(get(nm)) < 1:
			out.append("%s must be at least 1" % nm)
	return out
