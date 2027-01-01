class_name CityLookConfigData
extends Resource
## PG4q (A-208, art's city look): the numbers of the per-building look fields. Today only the wealth formula and the plate-parity census
## floors (everything else of art's `RECIPE.md` section 7 joins this file in art's slices 6 and 9). Read-only at runtime; the shipped
## values live in `content/config/city/city_look.tres`.
##
## wealth = clamp(w_land * land_rank[land_use] + w_hq * (1 - clamp(d_hq / d_hq_max_m, 0, 1)) + w_age * age + w_dens * p_tower, 0, 1);
## a corp or campus building is at least `corp_floor`; an informal building is at most `informal_cap` (see `CityBuildingFields.wealth`).

const CONFIG_PATH := "res://content/config/city/city_look.tres"
## A-208: the facade material families, in the shader's order.
const FAMILIES: Array[StringName] = [&"glass", &"concrete", &"brick", &"panel", &"metal"]
## The shader holds at most this many window families.
const MAX_WIN_FAMILIES := 8

@export_group("Wealth")
@export var w_land: float = 0.55
@export var w_hq: float = 0.25
@export var w_age: float = 0.10
@export var w_dens: float = 0.10
## Distance (m) from the nearest corp HQ at which the HQ term reaches 0.
@export var d_hq_max_m: float = 1200.0
@export var corp_floor: float = 0.9
@export var informal_cap: float = 0.2
## The corp / campus flag (art RECIPE 1, PG4s): a building in a corp's territory whose nearest HQ is that corp's, within this many metres
## of it and of at least `corp_flag_min_storeys` storeys. The wealth corp floor applies through the flag.
@export var corp_flag_reach_m: float = 210.0
@export var corp_flag_min_storeys: int = 8
## The look-side land use (`CityBuildingFields.look_land_use`; PG2's `land_use` stays as it is): corp territory within this many metres
## of an HQ is `cbd`, the rest of a corp's territory is `commercial`.
@export var cbd_reach_m: float = 270.0
## Land use -> rank 0-1 (water and park share one value).
@export var land_rank: Dictionary = {
	&"cbd": 1.0, &"commercial": 0.75, &"civic": 0.6, &"mixed": 0.5, &"residential_mid": 0.4, &"transport": 0.35, &"residential_low": 0.3,
	&"port": 0.2, &"industrial": 0.15, &"informal": 0.05, &"park": 0.5, &"water": 0.5,
}

@export_group("Facade look (A-208)")
## Art (A-208 keyframe, RECIPE "A-208" sections 3-5): the facade material, grime and window look of every S5 building, drawn by
## `city_building.gdshader` from the per-prism fields (`bf_tex`). `CityLook208` is the CPU mirror of the rules; `CityLookApply` sets the
## uniforms. Off = the PG4q city as it was (base colour + the city ramp).
@export var look_on: bool = true
## Facade swatches per material family (linear albedo, under the look's night ramp), in `FAMILIES` order.
@export var glass_swatches: Array[Color] = []
@export var concrete_swatches: Array[Color] = []
@export var brick_swatches: Array[Color] = []
@export var panel_swatches: Array[Color] = []
@export var metal_swatches: Array[Color] = []
## Building type (CityBuildingsConfigData.TYPES) -> the families it picks from (one per building, by its lit_seed).
@export var family_by_type: Dictionary = {}
## Glass drops to concrete below this wealth (only the rich keep curtain walls).
@export var glass_min_wealth: float = 0.55
## Lerp of the facade toward its territory corp colour: a corp-precinct building (flag corp) and any other corp-territory building.
@export var corp_tint: float = 0.18
@export var terr_tint: float = 0.12
## Roofs: tar lerped `roof_tar_k` toward the facade; a building at or above `corp_wealth` gets the clean roof.
@export var roof_tar: Color = Color(0.17, 0.17, 0.20)
@export var roof_tar_k: float = 0.35
@export var roof_clean: Color = Color(0.40, 0.42, 0.48)
@export var corp_wealth: float = 0.8
## Facet roughness: a facade grid of `facet_cell_m`; the tone jitter lerps x (clean) -> y (grimy) with grime.
@export var facet_cell_m: float = 3.4
@export var facet_jitter: Vector2 = Vector2(0.04, 0.28)
## grime = clamp((1 - wealth) * (grime_age - age), 0, 1).
@export var grime_age: float = 1.1
## Splash band: darken `splash_dark * grime` over the bottom `splash_m`, linear.
@export var splash_m: float = 5.0
@export var splash_dark: float = 0.45
## Rain streaks: `streak_per_10m * grime` per 10 m of facade, `streak_w` of the face wide (at least `streak_min_w_m`), `streak_len` of the
## height from the top, darkening up to `streak_dark * grime`.
@export var streak_per_10m: float = 1.4
@export var streak_w: float = 0.06
@export var streak_min_w_m: float = 1.0
@export var streak_len: Vector2 = Vector2(0.3, 1.0)
@export var streak_dark: float = 0.45
## Roof-line stain: darken `crown_dark * grime` over the top `crown_share` of the height.
@export var crown_share: float = 0.12
@export var crown_dark: float = 0.18
## Patch panels: in these land uses, `patch_share * grime` of the facet cells take a panel swatch (mismatched repairs).
@export var patch_share: float = 0.14
@export var patch_land: Array[StringName] = []
## The look's night toon ramp (replaces the city's violet ramp on S5 buildings; heroes keep theirs) and each albedo's own emission.
@export var ramp_shadow: Color = Color(0.12, 0.12, 0.17)
@export var ramp_mid: Color = Color(0.29, 0.28, 0.34)
@export var ramp_lit: Color = Color(0.58, 0.55, 0.57)
@export var albedo_glow: float = 0.07

@export_group("Windows (A-208)")
## Window colour families (name -> colour) and per-type mixes at age 0 (`win_mix_old`) and age 1 (`win_mix_new`), lerped by age.
@export var win_families: Dictionary = {}
@export var win_mix_old: Dictionary = {}
@export var win_mix_new: Dictionary = {}
## Lit share: `lit_base[type] * lerp(age_k[group].x, age_k[group].y, age)`, at most `lit_max`.
@export var lit_base: Dictionary = {}
@export var win_group: Dictionary = {}
@export var age_k: Dictionary = {}
@export var lit_max: float = 0.92
## A floor keeps the building's family or re-draws from the mix with `floor_reroll`; a window re-draws with `window_reroll`.
@export var floor_reroll: float = 0.30
@export var window_reroll: float = 0.08
## The Cell crest windows' red share (A-208 deviation 1: round 36's 0.8 -> 0.2).
@export var crest_red_share: float = 0.20
## Per window: curtains multiply the emission by U(curtain_k), the lamp gain by U(win_emit).
@export var curtain_k: Vector2 = Vector2(0.55, 1.0)
@export var win_emit: Vector2 = Vector2(0.95, 1.7)

## fill2: the lattice per window group (`win_group`): Vector4(bay m, storey m, pane width m, pane height m) (A-208 section 5: res 1.4 x 1.5 m
## on a 3.3 m bay, office / corp ribbons 1.9 m tall on 8.1 / 9 m bays); groups in `win_dark_groups` draw unlit panes as `unlit_glass`.
@export var win_grid_m: Dictionary = {}
@export var win_dark_groups: Array[StringName] = []
@export var unlit_glass: Color = Color(0.07, 0.10, 0.16)
## The first window row (m above a building part's base; the ground floor behind a storefront has none).
@export var win_first_m: float = 3.2
## fill2: multiplies every stain's darkening (splash, streak, roof-line) so grime reads at the game's zooms; 1 = the keyframe's.
@export var grime_gain: float = 1.0
## fill2: landmarks (corp ids) whose night toon ramp is this look's ramp instead of LandmarkLook.ramp_night (the Cell district).
@export var landmark_ramp_corps: Array[StringName] = []

## fill3: the share of a building's own base colour (the game's per-building hue: territory and ink tints) kept under the look's swatch,
## and the factor on the look's window emission (the panel read fill2's lit panes as blown-out white).
@export var body_keep: float = 0.0
@export var win_emit_k: float = 1.0

@export_group("Plate parity")
## The census (`CityPlateCensus`): per element, the stack-on count must be at least this share of the stack-off count. Elements not
## named here use `parity_floor` (a row is the element or "pose:element"). A value below 0.9 needs a stated reason in DECISIONS (PG4q) and goes to the designer.
@export var parity_floor: float = 0.9
@export var parity_floors: Dictionary = {}


## The problems of this config (empty = valid).
func validate() -> PackedStringArray:
	var out := PackedStringArray()
	for u: StringName in CityZonesConfigData.LAND_USES:
		var r: float = float(land_rank.get(u, -1.0))
		if r < 0.0 or r > 1.0:
			out.append("City look: land_rank %s must be in 0..1." % u)
	if w_land < 0.0 or w_hq < 0.0 or w_age < 0.0 or w_dens < 0.0 or d_hq_max_m <= 0.0:
		out.append("City look: wealth weights must be >= 0 and d_hq_max_m above 0.")
	if corp_floor < 0.0 or corp_floor > 1.0 or informal_cap < 0.0 or informal_cap > 1.0:
		out.append("City look: corp_floor and informal_cap must be in 0..1.")
	if corp_flag_reach_m <= 0.0 or corp_flag_min_storeys < 1 or cbd_reach_m <= 0.0:
		out.append("City look: the corp flag and cbd reaches must be above 0.")
	if parity_floor < 0.0 or parity_floor > 1.0:
		out.append("City look: parity_floor must be in 0..1.")
	out.append_array(_validate_look())
	for k: Variant in parity_floors:
		if float(parity_floors[k]) < 0.0 or float(parity_floors[k]) > 1.0:
			out.append("City look: parity floor %s must be in 0..1." % String(k))
	return out


## The census floor of `element` at `pose`: the row "pose:element", else the row "element", else `parity_floor`.
func floor_of(element: StringName, pose: StringName = &"") -> float:
	var key := StringName("%s:%s" % [pose, element])
	if parity_floors.has(key):
		return float(parity_floors[key])
	return float(parity_floors.get(element, parity_floor))


## The swatches of material family `fam` (one of `FAMILIES`).
func swatches_of(fam: StringName) -> Array[Color]:
	match fam:
		&"glass":
			return glass_swatches
		&"concrete":
			return concrete_swatches
		&"brick":
			return brick_swatches
		&"panel":
			return panel_swatches
		&"metal":
			return metal_swatches
	return []


## A-208: the facade and window look's problems (every type picks from known families with swatches; shares in 0..1).
func _validate_look() -> PackedStringArray:
	var out := PackedStringArray()
	if not look_on:
		return out
	for fam: StringName in FAMILIES:
		if swatches_of(fam).is_empty():
			out.append("City look: family %s has no swatches." % fam)
	for t: StringName in CityBuildingsConfigData.TYPES:
		var fl: Array = family_by_type.get(t, [])
		if fl.is_empty():
			out.append("City look: type %s picks no facade family." % t)
		for f: Variant in fl:
			if not FAMILIES.has(StringName(f)):
				out.append("City look: type %s names an unknown family %s." % [t, str(f)])
		if not lit_base.has(t) or not win_group.has(t) or not age_k.has(StringName(win_group.get(t, &""))):
			out.append("City look: type %s lacks a lit share, window group or age_k row." % t)
		for mix: Dictionary in [win_mix_old, win_mix_new]:
			var row: Dictionary = mix.get(t, {})
			var sum := 0.0
			for fam: Variant in row:
				if not win_families.has(fam):
					out.append("City look: type %s mixes an unknown window family %s." % [t, str(fam)])
				sum += float(row[fam])
			if absf(sum - 1.0) > 0.01:
				out.append("City look: type %s's window mix sums to %.3f, not 1." % [t, sum])
	if win_families.size() > MAX_WIN_FAMILIES:
		out.append("City look: at most %d window families." % MAX_WIN_FAMILIES)
	for u: StringName in patch_land:
		if not CityZonesConfigData.LAND_USES.has(u):
			out.append("City look: patch_land names an unknown land use %s." % u)
	for v: float in [glass_min_wealth, corp_tint, terr_tint, roof_tar_k, corp_wealth, splash_dark, streak_dark, streak_w, crown_share,
			crown_dark, patch_share, lit_max, floor_reroll, window_reroll, crest_red_share, albedo_glow]:
		if v < 0.0 or v > 1.0:
			out.append("City look: a facade or window share is outside 0..1.")
			break
	if facet_cell_m <= 0.0 or splash_m < 0.0 or streak_per_10m < 0.0 or streak_min_w_m < 0.0 or grime_age <= 0.0:
		out.append("City look: facet cell, splash, streak and grime_age must be positive.")
	if curtain_k.x > curtain_k.y or win_emit.x > win_emit.y or streak_len.x > streak_len.y or facet_jitter.x > facet_jitter.y:
		out.append("City look: a (min, max) range is reversed.")
	for g: Variant in age_k:
		var wg: Vector4 = win_grid_m.get(g, Vector4.ZERO)
		if wg.x <= 0.0 or wg.y <= 0.0 or wg.z <= 0.0 or wg.w <= 0.0 or wg.z > wg.x or wg.w > wg.y:
			out.append("City look: window group %s needs a grid (bay, storey > 0; the pane inside them)." % str(g))
	for g: StringName in win_dark_groups:
		if not age_k.has(g):
			out.append("City look: win_dark_groups names an unknown window group %s." % g)
	if win_first_m < 0.0 or grime_gain < 0.0 or body_keep < 0.0 or body_keep > 1.0 or win_emit_k < 0.0:
		out.append("City look: win_first_m, grime_gain and win_emit_k must be >= 0 and body_keep in 0..1.")
	return out
