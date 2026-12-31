class_name TideLookData
extends Resource
## The look numbers of the Infected Tide raid screen (sizes, alphas, timings that are look, not rules). The shipped values live in
## `content/config/tide_look.tres`; `TideFx` reads them. Art-pass owns the values; build owns flow / layout / rules. Read-only at runtime.

## Where the shipped look lives.
const CONFIG_PATH := "res://content/config/tide_look.tres"

# ---- the map layer
## Dash lengths of a dashed beam (px).
@export var dash_on: float = 10.0
@export var dash_off: float = 7.0
## The radii of the front / TAKEN tint, an INFECTED disk and a HOME tier glyph (px).
@export var front_r: float = 30.0
@export var infect_r: float = 22.0
@export var home_glyph_r: float = 11.0
## The black under-stroke of a beam, as a share of its alpha.
@export var ink_alpha: float = 0.7
## A beam that is not the focused one keeps this share of its alpha.
@export var focus_dim: float = 0.18
## An impact on a Site: ring radius, spoke count, the swell period (s).
@export var impact_r: float = 16.0
@export var impact_spokes: int = 8
@export var impact_period: float = 0.9
## A route chip's radius (px).
@export var chip_r: float = 8.0
## The pulse's head radius (px) and the share of the drawn beam its bright tail covers.
@export var pulse_r: float = 9.0
@export var pulse_tail: float = 0.22
## The padding of a label plate (px).
@export var label_pad: float = 5.0
## The flying INFECTED card (px) and how far it arcs up on the way.
@export var flight_w: float = 20.0
@export var flight_h: float = 28.0
@export var flight_arc: float = 46.0
## The infection bloom's radius, the burst spoke count and the radius a heavy hit swells to (px).
@export var bloom_r: float = 44.0
@export var burst_spokes: int = 12
@export var slam_r: float = 72.0
## A sentry's scale on the map and the alpha of a ghosted (previewed) response.
@export var sentry_scale: float = 1.3
@export var ghost_alpha: float = 0.7

# ---- glyphs and widgets
## The shade of a sentry's disk.
@export var disk_alpha: float = 0.62
## A forecast tile's fill alpha.
@export var tile_fill_alpha: float = 0.3
## The INFECTED meter: gap between cells and the widest cell (px).
@export var meter_gap: float = 2.0
@export var meter_cell_max: float = 16.0
## The odds bar: the narrowest segment that carries a tier glyph (px).
@export var odds_glyph_min_w: float = 26.0
## The thickness of a selected card's outline (px).
@export var select_edge_w: float = 3.0

# ---- screen flashes and the art hooks
## The alpha of the full-map flash a heavy hit (slam) and a HOME hit start at.
@export var slam_flash_alpha: float = 0.16
@export var home_flash_alpha: float = 0.2
## The CITY LOST wash: how far the red is darkened and its alpha.
@export var lost_wash_darken: float = 0.82
@export var lost_wash_alpha: float = 0.93
## Camera shake on a HOME hit and on CITY LOST: strength (px of the map frame; 0 = none, the shipped look) and seconds.
@export var home_hit_shake_strength: float = 0.0
@export var home_hit_shake_secs: float = 0.25
@export var city_lost_shake_strength: float = 0.0
@export var city_lost_shake_secs: float = 0.4

# ---- P3 prototype: the daemon travel and the HOME hit (motion from P2_motion/TIMING_TABLE.md; frames at `fps`)
@export var fps: int = 30
## Reduce motion: a flash is ONE brightness step this long (frames) capped at this alpha; shake is this many px (0 = none).
@export var reduce_flash_f: int = 3
@export var reduce_fade_f: int = 6
@export var stop_block_pulse_hz: float = 1.2
@export var reduce_flash_cap_alpha: float = 0.3
@export var reduce_shake_px: float = 0.0
## Daemon: telegraph hold, coil (frames), cruise speed (BU per frame on a straight), the speed lost at a corner of `corner_ref_deg`, the cooling wake (BU),
## the coil pull-back (BU).
@export var daemon_telegraph_f: int = 30
@export var daemon_anticipate_f: int = 4
@export var daemon_cruise_bu_f: float = 3.6
@export var daemon_corner_slow: float = 0.4
@export var daemon_corner_ref_deg: float = 60.0
@export var daemon_corner_cap: float = 1.5
@export var daemon_wake_bu: float = 68.0
@export var daemon_coil_bu: float = 2.0
## The ribbon (BU): lit core and ink casing half widths, glow half width, lift above the ground, pattern period; scroll speed (BU per frame); the telegraph
## route's alpha, the ghost pass's alpha through buildings, the wake's brightness at the head and at its tail; emissive strengths; the E beam's gain.
@export var ribbon_core_bu: float = 2.2
@export var ribbon_casing_bu: float = 3.6
@export var ribbon_glow_bu: float = 9.0
@export var ribbon_lift_bu: float = 0.8
@export var ribbon_period_bu: float = 9.0
@export var ribbon_scroll_bu_f: float = 0.45
@export var ribbon_telegraph_alpha: float = 0.6
@export var ribbon_ghost_alpha: float = 0.75
@export var ribbon_wake_head: float = 1.05
@export var ribbon_wake_tail: float = 0.55
@export var ribbon_emit: float = 1.3
@export var ribbon_glow_emit: float = 0.9
@export var ribbon_e_gain: float = 0.7
## Beam type colours (G1: the plates D 4690FF / N FF40D6 / E FFEE3A; the defaults are the palette tokens' values today).
@export var type_color_d: Color = Color8(92, 225, 255)
@export var type_color_n: Color = Color8(255, 64, 214)
@export var type_color_e: Color = Color8(255, 140, 26)
## Neon look of the 3D ribbon (G1, the plates beams): the white-hot core line, the ink under-stroke width (BU), the additive halo gain and the hot line width (share of the core).
@export var ribbon_hot_core: float = 0.9
@export var ribbon_ink_under_bu: float = 0.35
@export var ribbon_halo_gain: float = 1.0
## The braided beam (G1 round 9, the plates helix): the fillet radius of every corner (BU), the strand's full width and the offset amplitude of its centre from the beam's centreline (BU), the
## twist period (BU; a bead sits at every half twist) and the bead's radius along the beam (BU).
@export var ribbon_fillet_bu: float = 10.0

# ---- round 43: the raid-mode city grade (a view-only dim of the city while a raid is forecast, revealed and played; the raid marks, the tide path and the UI stay ungraded)
## Per city class: x = brightness multiplier (1 = untouched), y = saturation multiplier. Buildings (and the road decks), the neon class (avenue strips, signs, storefront glow: dimmed and
## desaturated most), the ground (street, lawn) and the water (bay, river).
@export var raid_grade_building: Vector2 = Vector2(0.62, 0.72)
@export var raid_grade_neon: Vector2 = Vector2(0.48, 0.38)
@export var raid_grade_ground: Vector2 = Vector2(0.86, 0.88)
@export var raid_grade_water: Vector2 = Vector2(0.86, 0.92)
## The additive neon haze keeps this share of its light in raid mode (the strips it halos are dimmed).
@export var raid_grade_haze: float = 0.45
## Seconds the grade takes to blend in or out (a short blend; the motion pass tunes it).
@export var raid_grade_secs: float = 0.35
@export var ribbon_strand_bu: float = 0.84
@export var ribbon_helix_amp_bu: float = 1.0
@export var ribbon_helix_period_bu: float = 9.0
@export var ribbon_bead_bu: float = 0.9
@export var ribbon_hot_width: float = 0.45
@export var ribbon_base_lit_d: float = 0.6
@export var ribbon_base_lit: float = 0.22
@export var ribbon_link_ring: Vector3 = Vector3(0.55, 0.95, 0.3)
@export var ribbon_rung_gain: float = 0.15
## The head sprite: size (px), the E head's scale, the ink halo drawn above a flash (px), the glow alpha.
@export var head_px: float = 44.0
@export var head_e_scale: float = 0.852
@export var head_halo_px: float = 3.0
@export var head_glow_alpha: float = 0.45
## Shield flash on a stop block (frames): flash, ripple growth, the peak hold (the head stays legible above it), decay; bits and their flight; the ring radius (px).
@export var shield_flash_f: int = 2
@export var shield_ripple_f: int = 7
@export var shield_peak_hold_f: int = 8
@export var shield_decay_f: int = 12
@export var shield_bits: int = 14
@export var shield_bits_f: int = 18
@export var shield_r: float = 70.0
@export var shield_flash_alpha: float = 0.85
## HOME hit (frames): approach, flash, hit hold, ring shock, sparks, decay; the shake (px, frames); the fracture star (radius px, spokes); the ring (ticks, thrown, radius
## px, tick length px); the scorch (radius px, alpha); the world dim during the hit.
@export var home_approach_f: int = 6
@export var home_flash_f: int = 2
@export var home_hold_f: int = 8
@export var home_shock_f: int = 12
@export var home_sparks_f: int = 16
@export var home_decay_f: int = 12
@export var home_shake_px: float = 3.0
@export var home_shake_f: int = 4
@export var home_star_k: float = 1.35
@export var home_star_w: float = 0.05
@export var home_star_spokes: int = 18
## The plates burst (G1): a cream star polygon (inner / outer radius shares of the star reach), thick gold rays (width x the spoke width), thin black spokes (alpha, length x the spoke).
@export var home_star_cream_k: Vector2 = Vector2(0.32, 0.8)
@export var home_star_gold_w_k: float = 2.4
@export var home_star_gold_alpha: float = 0.6
@export var home_star_black_alpha: float = 0.9
@export var home_star_black_len_k: float = 1.25
@export var home_star_core_k: float = 0.3
@export var home_star_cream_alpha: float = 1.0
## The shock ring's alpha share (the plates burst has none), the beam head's scale at the HOME hit (small, over the flare) and the white-hot flare's glow radius (x the star reach) and alpha.
@export var home_shock_alpha: float = 1.0
@export var head_hit_scale: float = 1.0
@export var home_flare_r_k: float = 0.0
@export var home_flare_alpha: float = 0.0
## The HOME hit chip (the plates amber hex with the damage number): radius px and its offset above HOME (px).
@export var home_chip_r: float = 26.0
@export var home_chip_off: Vector2 = Vector2(0.0, -72.0)
@export var home_ring_ticks: int = 50
@export var home_ticks_thrown: int = 6
@export var home_ring_bu: float = 22.0
@export var home_ring_w: float = 0.1
@export var home_tick_r: float = 0.864
@export var home_tick_w: float = 0.045
@export var home_major_k: float = 1.3
@export var home_ring_major: int = 10
@export var home_throw_r: float = 1.25
@export var home_throw_rise: float = -26.0
@export var home_throw_fall: float = 38.0
@export var home_tick_len: float = 0.145
@export var after_hold_f: int = 30
@export var home_scorch_r: float = 24.0
@export var home_scorch_alpha: float = 0.8
@export var home_dim: float = 0.35
@export var home_dim_reduce: float = 0.18
@export var home_flash_peak: float = 0.9
## How far before HOME (BU) the head starts its approach, how far before a Site (BU) a stop block stands, the block (BU across the street, BU along it) and its bar count.
@export var home_approach_bu: float = 60.0
@export var stop_block_gap_bu: float = 14.0
@export var stop_block_w_bu: float = 18.0
@export var stop_block_h_bu: float = 13.0
@export var stop_block_bars: int = 3
## The full-frame warm wash of the HOME hit (alpha) and the ground ellipse of a world circle (sin of the camera pitch).
@export var home_wash_alpha: float = 0.3
@export var iso_squash: float = 0.643


## The shipped look (loaded once). Read-only.
static func shipped() -> TideLookData:
	if _shipped == null:
		_shipped = load(CONFIG_PATH) as TideLookData
		if _shipped == null:
			_shipped = TideLookData.new()
	return _shipped


static var _shipped: TideLookData = null


## The problems of this look: empty when valid.
func validate() -> PackedStringArray:
	var errs := PackedStringArray()
	for f in ["dash_on", "dash_off", "front_r", "infect_r", "home_glyph_r", "impact_r", "chip_r", "pulse_r", "label_pad", "flight_w",
			"flight_h", "bloom_r", "slam_r", "sentry_scale", "meter_cell_max", "select_edge_w", "impact_period"]:
		if float(get(f)) <= 0.0:
			errs.append("%s must be > 0" % f)
	for f in ["ink_alpha", "focus_dim", "pulse_tail", "ghost_alpha", "disk_alpha", "tile_fill_alpha", "slam_flash_alpha", "home_flash_alpha",
			"lost_wash_darken", "lost_wash_alpha"]:
		var v := float(get(f))
		if v < 0.0 or v > 1.0:
			errs.append("%s must be in 0..1" % f)
	for f in ["home_hit_shake_strength", "home_hit_shake_secs", "city_lost_shake_strength", "city_lost_shake_secs"]:
		if float(get(f)) < 0.0:
			errs.append("%s must be >= 0" % f)
	for f in ["fps", "daemon_telegraph_f", "daemon_anticipate_f", "shield_flash_f", "shield_ripple_f", "shield_peak_hold_f", "shield_decay_f", "shield_bits",
			"shield_bits_f", "home_flash_f", "home_hold_f", "home_shock_f", "home_sparks_f", "home_decay_f", "home_shake_f", "home_ring_ticks",
			"home_star_spokes", "reduce_flash_f"]:
		if float(get(f)) < 1.0:
			errs.append("%s must be >= 1" % f)
	for f in ["daemon_cruise_bu_f", "daemon_corner_ref_deg", "daemon_corner_cap", "ribbon_core_bu", "ribbon_casing_bu", "ribbon_period_bu", "head_px", "home_ring_bu", "shield_r",
			"home_star_k", "home_star_w", "head_e_scale", "ribbon_hot_core", "ribbon_base_lit_d", "ribbon_base_lit", "ribbon_halo_gain", "ribbon_hot_width", "ribbon_fillet_bu", "ribbon_strand_bu", "ribbon_helix_amp_bu", "ribbon_helix_period_bu", "ribbon_bead_bu", "home_star_gold_w_k", "home_star_gold_alpha", "home_star_black_alpha", "home_star_black_len_k", "home_star_core_k", "home_chip_r", "head_hit_scale"]:
		if float(get(f)) <= 0.0:
			errs.append("%s must be > 0" % f)
	for f in ["reduce_flash_cap_alpha", "ribbon_telegraph_alpha", "ribbon_ghost_alpha", "head_glow_alpha", "shield_flash_alpha", "home_dim", "home_dim_reduce",
			"home_scorch_alpha", "home_flash_peak", "daemon_corner_slow", "home_wash_alpha", "iso_squash"]:
		var v2 := float(get(f))
		if v2 < 0.0 or v2 > 1.0:
			errs.append("%s must be in 0..1" % f)
	for f in ["raid_grade_building", "raid_grade_neon", "raid_grade_ground", "raid_grade_water"]:
		var gv: Vector2 = get(f)
		if gv.x < 0.0 or gv.x > 1.0 or gv.y < 0.0 or gv.y > 1.0:
			errs.append("%s must be in 0..1 (x brightness, y saturation)" % f)
	if raid_grade_haze < 0.0 or raid_grade_haze > 1.0:
		errs.append("raid_grade_haze must be in 0..1")
	if raid_grade_secs < 0.0:
		errs.append("raid_grade_secs must be >= 0")
	if home_ticks_thrown > home_ring_ticks:
		errs.append("home_ticks_thrown must be <= home_ring_ticks")
	if impact_spokes < 1 or burst_spokes < 1:
		errs.append("spoke counts must be >= 1")
	return errs
