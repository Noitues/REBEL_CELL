class_name RaidNoirStageLook
extends Resource
## A-196 raid noir stage (integration): every number of the dedicated noir raid stage (RaidNoirStage), after the N5
## concept's port recipe (D:/rc_tmp/critic/alts/raid_noir/N5_PORT_RECIPE.md). Lengths in metres are turned into BU
## through `m_per_bu` (the city's one metre seam, CityConfig.fr_m_per_bu); lengths in lots are the city map's lots.
## Read only at runtime (art's numbers; the stage never writes it).

const PATH := "res://content/config/raid_noir_stage.tres"

@export_group("Scale")
## Metres in one BU (CityConfig.fr_m_per_bu; the recipe is in metres).
@export var m_per_bu: float = 1.667
## The city window the stage builds round the plan's focus (lots, half width).
@export var window_lots: int = 46
## The real roofs are low (a lot is 10 m): the stage stretches them by this (and lifts every roof to at least
## `min_h_m`), so the dark massing reads as the concept's towers. View only.
@export var height_k: float = 2.2
@export var min_h_m: float = 9.0
## The plan's bowl: dark towers within `bowl_near_m` of the focus stand at `bowl_k` of their height, rising to full
## height by `bowl_far_m`.
@export var bowl_k: float = 0.4
@export var bowl_near_m: float = 60.0
@export var bowl_far_m: float = 220.0
## The ray cap: towers between the camera and the legs, nodes and board cells are lowered (sampled every
## `cap_sample_m` along the legs) to `cap_margin_m` under the ray, never under `cap_floor_m`.
@export var cap_sample_m: float = 6.0
@export var cap_margin_m: float = 1.0
@export var cap_floor_m: float = 3.0
## A tower under a placement cell is a plinth this high (the cells read on open ground).
@export var cell_floor_m: float = 0.6
## Building footprints are inset from their lot by this share each side (the sidewalk gap).
@export var inset_k: float = 0.06

@export_group("Camera")
## The concept's lens (30 mm on 36 mm: about 62 degrees across), its pitch and distance (metres to the ground focus).
@export var fov_deg: float = 62.0
@export var pitch_deg: float = 39.0
@export var dist_m: float = 240.0
## The yaw when `auto_yaw` is off; on, the yaw that lays the leg into the stop fought across the frame from
## `in_from_deg` (screen angle the leg comes in from: 180 = from the left, counter-clockwise), searched in
## `yaw_step_deg` steps.
@export var yaw_deg: float = 74.0
@export var auto_yaw: bool = true
@export var in_from_deg: float = 205.0
@export var yaw_step_deg: float = 1.0
## The focus shifted off the stop fought (screen shares of the frame: + right, + up), so the incoming leg crosses
## the frame and the next stop stays in it.
@export var focus_shift: Vector2 = Vector2(0.04, 0.08)
@export var near_m: float = 4.0
@export var far_m: float = 2400.0

@export_group("Buildings")
## The window grid on the walls (metres) and the lit share on dark towers and on node buildings.
@export var win_w_m: float = 2.4
@export var win_h_m: float = 3.3
@export var lit_dark: float = 0.025
@export var lit_node: float = 0.62
@export var win_emit: float = 1.9
@export var win_emit_dark: float = 1.6
## The dark towers' slab lines (a faint lighter floor line every few floors) and their wall value.
@export var slab_every: int = 3
## The street's blue light bouncing up every wall (strength at the foot, fall-off metres) and the roofs' faint value.
@export var bounce_k: float = 0.06
@export var bounce_h_m: float = 10.0
@export var roof_k: float = 0.015
@export var slab_k: float = 0.35
## Node buildings: a podium (metres) with the tower inset to `node_tower_k`, lobby band / crown (metres) at their
## emission, corner strips at theirs.
@export var node_podium_m: float = 7.0
@export var node_tower_k: float = 0.82
@export var node_lobby_m: float = 2.4
@export var node_lobby_emit: float = 1.5
@export var node_crown_m: float = 6.0
@export var node_crown_emit: float = 2.0
## int19: the node's lobby band leans this far to its ink (0 = warm window light); its walls carry a warm wash in
## their ink (`node_wall_wash_ink` of the way from the warm window light) at `node_wall_wash`, strongest at the
## foot and falling off over `node_wall_wash_h_m`.
@export var node_lobby_ink: float = 0.85
@export var node_wall_wash: float = 0.1
@export var node_wall_wash_ink: float = 0.5
@export var node_wall_wash_h_m: float = 20.0
## The crown and strips are drawn in the node's ink saturated by this (the pastel role inks read as white otherwise).
@export var node_ink_sat: float = 2.2
@export var node_strip_emit: float = 1.2
## Node buildings are at least this many lots across (grown into their block, never onto a street) and this tall.
@export var node_min_lots: int = 2
@export var node_min_h_m: float = 48.0
## The node lights: a warm wash round the base (count, energy, range m, height m) and a cool rim from above behind.
@export var node_wash_n: int = 4
@export var node_wash_energy: float = 0.25
@export var node_wash_range_m: float = 34.0
@export var node_wash_h_m: float = 6.5
@export var node_rim_energy: float = 0.55
## int22: a soft light column over each node roof in its ink (`beam_h_m` tall, `beam_w_k` of the roof wide, at
## `beam_k`, fading up by the power `beam_fall`).
@export var beam_h_m: float = 60.0
@export var beam_w_k: float = 0.8
@export var beam_k: float = 0.24
@export var beam_fall: float = 2.2
@export var node_rim_range_m: float = 60.0

## int14: the dark towers within `lit_near_m` of the plan keep `lit_near` more warm windows (fading out from half
## that distance).
@export var lit_near: float = 0.17
@export var lit_near_m: float = 160.0
## int14: filler heights vary by +- `height_jit` (by the cell); a `spire_share` of the blocks past `bowl_near_m`
## rise `spire_k` taller.
@export var height_jit: float = 0.35
@export var spire_share: float = 0.12
@export var spire_k: float = 1.6
## int14: a `roof_unit_share` of the uncapped fillers carry a rooftop unit (`roof_unit_k` of the footprint, a
## height in `roof_unit_m`).
@export var roof_unit_share: float = 0.55
@export var roof_unit_k: float = 0.35
@export var roof_unit_m: Vector2 = Vector2(2.0, 4.5)
## int14: a `sign_share` of the fillers within `sign_near_m` of the plan carry a blade sign (`sign_out_m` out of
## the wall, `sign_thick_m` thick, a height in `sign_h_m`) in one of `sign_inks`, at `sign_emit`, banded every
## `sign_band_m`.
@export var sign_share: float = 0.6
@export var sign_near_m: float = 150.0
@export var sign_out_m: float = 2.4
@export var sign_thick_m: float = 0.5
@export var sign_h_m: Vector2 = Vector2(4.0, 9.0)
@export var sign_inks: Array[Color] = [Palette.NOIR_NODE_CYAN, Palette.NOIR_WIN_WARM_HI, Palette.NOIR_STRAND_MID]
@export var sign_emit: float = 1.3
@export var sign_band_m: float = 1.4

@export_group("Streets")
## Three soft strands per street: offsets across (metres), a sine weave (amplitude and wavelength ranges, metres),
## a width scale range; per layer the width (metres), ink and emission.
@export var strand_offsets_m: PackedFloat32Array = PackedFloat32Array([-4.2, 0.0, 4.2])
## The concept's streets are 22 m across, the city's are one 10 m lot: every across length (offsets, weave
## amplitude, widths) of the strands and legs is scaled by this.
@export var street_k: float = 0.55
@export var weave_amp_m: Vector2 = Vector2(0.8, 2.0)
@export var weave_len_m: Vector2 = Vector2(45.0, 95.0)
@export var width_k: Vector2 = Vector2(0.7, 1.4)
@export var core_w_m: float = 0.09
@export var mid_w_m: float = 1.1
@export var halo_w_m: float = 3.6
@export var core_emit: float = 0.38
@export var mid_emit: float = 0.29
@export var halo_emit: float = 0.105
## int14: the strands lean to Palette.NOIR_STRAND_FAR by this share as they fade (fully by half the fade).
@export var far_mix: float = 0.9
## int19: away from the route the strands fade further: to `route_far_floor` at `route_far_m` from the nearest leg
## (starting at 30% of it).
@export var route_far_m: float = 150.0
@export var route_far_floor: float = 0.3
## The fade from the plan's focus (metres: full inside, `fade_floor` of it past the far edge) and the dimming next to
## the route (within metres, to its share).
@export var fade_near_m: float = 60.0
@export var fade_far_m: float = 285.0
@export var fade_floor: float = 0.05
@export var route_dim_m: float = 13.0
@export var route_dim_k: float = 0.4
## A core can never be drawn thinner than this (px), so it stays a line far off.
@export var min_px: float = 1.0
## The street skeleton's staircase jogs within this many lots of a straighter line are smoothed out.
@export var simplify_lots: float = 0.9
## The street skeleton's pieces are linked through the crossings into long strokes: ends within `stroke_merge_lots`
## meet, and two pieces continue each other when their directions are at least `stroke_dot` opposite.
@export var stroke_merge_lots: float = 1.6
@export var stroke_dot: float = 0.7
## Chains shorter than this (lots) are not drawn (blob crumbs).
@export var min_chain_lots: float = 1.5
## Street strands sit this high (metres) over the asphalt, the legs a little higher.
@export var strand_lift_m: float = 0.05
@export var leg_lift_m: float = 0.12

@export_group("Legs")
## Each leg: three woven strands `leg_w_m` wide (amplitude for the TARGET leg / the others, wavelength), a whitened
## core and a halo (width range, emission), at `leg_emit`; a leg's strength by its place on the route.
@export var leg_w_m: float = 0.8
@export var leg_amp_target_m: float = 2.4
@export var leg_amp_m: float = 2.6
@export var leg_len_m: float = 30.0
@export var leg_emit: float = 1.0
@export var leg_core_w_m: float = 0.5
@export var leg_core_emit: float = 1.6
@export var leg_halo_w_m: Vector2 = Vector2(3.6, 8.0)
@export var leg_halo_emit: float = 0.3
## The braid's weave runs along the leg at this speed (metres a second; frozen under reduce effects).
@export var leg_flow_mps: float = 6.0
## How far the leg's hot core is whitened (0 = its ink; the filmic curve whitens bright light on its own).
@export var leg_core_white: float = 0.4
## The braid strands and halos are drawn in the leg's ink saturated by this (the pastel ink itself on the core).
@export var leg_sat: float = 2.2
## int22: TARGET (next) at the same strength as THEN and END; the pulse marks the active leg.
@export var leg_k: Dictionary = {"walked": 0.25, "next": 0.62, "later": 0.7, "end": 0.7}
## int14: the TARGET leg also draws through the towers (no depth test) at this share, so the gold reads behind
## the node it runs past.
@export var leg_xray_k: float = 0.4
## int14: the leg kinds drawn with chevrons along their walk (every `chev_every_m`, `chev_w_m` wide, swept back by
## `chev_slope`, at `chev_emit`) and a core `chev_core_k` brighter, so END reads apart from the blue streets.
@export var chev_kinds: PackedStringArray = PackedStringArray(["end"])
@export var chev_every_m: float = 22.0
@export var chev_w_m: float = 2.2
@export var chev_slope: float = 0.7
@export var chev_emit: float = 2.0
@export var chev_core_k: float = 1.7
## int19: the chevron legs' core is whitened only this far (saturated, not lavender).
@export var chev_core_white: float = 0.15
## int19: a pulse runs along the active leg (the one into the stop fought): every `pulse_every_m`, `pulse_len_m`
## long, at `pulse_mps`, at `pulse_emit`.
@export var pulse_every_m: float = 90.0
@export var pulse_len_m: float = 6.0
@export var pulse_mps: float = 30.0
@export var pulse_emit: float = 1.6
## Corners of a leg are rounded with this radius (metres) in `leg_corner_steps` steps.
@export var leg_corner_m: float = 9.0
@export var leg_corner_steps: int = 6
## A leg's lot walk is straightened within this many lots (its one-lot stair jogs smoothed out) before the fillets.
@export var leg_simplify_lots: float = 1.6
## Each leg kind's lane across the street (metres to the left of its walk), so legs sharing a street stay apart.
@export var leg_lane_m: Dictionary = {"target": -3.4, "then": 3.4, "end": 0.0, "walked": -3.4}
## Light pools on the wet street along the legs: one omni light every `leg_light_every_m`, at `leg_light_h_m`, its
## energy and range (metres).
@export var leg_light_every_m: float = 36.0
@export var leg_light_h_m: float = 3.0
@export var leg_light_energy: float = 1.6
@export var leg_light_range_m: float = 26.0

@export_group("Sigils")
## A ring sigil on every street junction (radius metres), brighter and in its leg's ink on the route.
@export var sigil_r_m: float = 9.0
@export var sigil_emit: float = 0.55
@export var sigil_route_emit: float = 1.2
@export var sigil_merge_lots: float = 2.5
## Rings on every junction (true) or only on the route's (the N6 intent, the coordinator's call).
@export var sigils_off_route: bool = false

@export_group("Ground")
## The wet asphalt: a noise puddle mask at `puddle_scale` per metre (share of puddles), puddle and wet roughness.
@export var puddle_scale: float = 0.022
@export var puddle_share: float = 0.62
@export var puddle_rough: float = 0.0
@export var wet_rough: float = 0.09
@export var ground_specular: float = 0.8
## The planar mirror: the world rendered again from the camera mirrored in the ground (at `mirror_scale` of the
## picture), added on the puddles at `refl_puddle` and on the wet asphalt at `refl_wet`, streaked vertically over
## `refl_streak_px` (px at 1080p, `refl_taps` taps) and wobbled by the puddle noise `refl_wobble_px`.
@export var mirror_on: bool = true
@export var mirror_scale: float = 0.5
@export var refl_puddle: float = 2.6
@export var refl_wet: float = 0.7
@export var refl_streak_px: float = 130.0
@export var refl_taps: int = 20
@export var refl_wobble_px: float = 3.0
## int19: a broad soft reflection on top of the streaks (the street glow and windows, a disk blur `refl_wide_px`
## wide in `refl_wide_taps` taps, at `refl_wide_k` of the wet / puddle strength).
@export var refl_wide_px: float = 46.0
@export var refl_wide_taps: int = 16
@export var refl_wide_k: float = 0.18
## int19: mirror puddles round the node bases (`node_puddle_m` past the footprint).
@export var node_puddle_m: float = 14.0
## int22: the ground's reflections are `quiet_k` as strong within `quiet_m` of the plan's focus (from 60% of it),
## so the plan sits on a quieter ground.
@export var quiet_k: float = 0.75
@export var quiet_m: float = 130.0
## The faked streak reflection (a vertical blur of the light above the ground, shifted down onto it, px at 1080p), with
## the low mist (below). int16: off, it lifted a gray haze over the whole frame; the long streaks come from the mirror
## smear (`refl_streak_px`) and the mist from the height fog.
@export var streak_on: bool = false
@export var streak_near_px: float = 14.0
@export var streak_far_px: float = 150.0
@export var streak_k: float = 0.9
@export var streak_taps: int = 18
## int14: only light brighter than this streaks.
@export var streak_threshold: float = 0.3

@export_group("Atmosphere")
## int14: the low mist (Palette.NOIR_MIST x `mist_k`, thinning over `mist_h_m`, from `mist_near_m` to `mist_far_m`).
@export var mist_k: float = 0.12
@export var mist_h_m: float = 14.0
@export var mist_near_m: float = 90.0
@export var mist_far_m: float = 700.0
## Distance fog (per metre, its cap), ground fog (strength, height m), glow (HDR threshold, intensity, bloom) and
## the exposure.
@export var fog_density_m: float = 0.0036
@export var fog_cap: float = 0.4
@export var height_fog_k: float = 0.2
@export var height_fog_m: float = 9.0
@export var glow_threshold: float = 0.8
@export var glow_intensity: float = 0.42
@export var glow_bloom: float = 0.05
@export var glow_levels: PackedFloat32Array = PackedFloat32Array([0.0, 1.0, 1.0, 0.8, 0.6, 0.4, 0.0])
@export var exposure: float = 1.0
## The night's fill: the ambient (the street glow's blue) and a cool moon from above behind (energy, rotation deg),
## so the dark massing still reads against the asphalt.
@export var ambient_energy: float = 0.18
@export var moon_energy: float = 0.18
@export var moon_rot_deg: Vector3 = Vector3(-38.0, 150.0, 0.0)
@export var ssr_on: bool = false
@export var ssr_steps: int = 96

@export_group("Cells")
## int14: a cell whose centre lot is not street is drawn only while a piece it takes is held (or it is hovered or
## taken), and the building under it keeps its height.
@export var cell_street_only: bool = true
## The placement cells on the stage (thin holo cells): line px and ink, alpha empty / hovered / filled (selected or
## taken), the hover lift and glow.
@export var cell_line_px: float = 2.2
@export var cell_inset_k: float = 0.8
@export var cell_ink: Color = Palette.NOIR_NODE_CYAN
@export var cell_line_alpha: float = 0.72
@export var cell_fill_alpha: float = 0.14
## int19: the cell's ground contact, a dark film under it (Palette.NOIR_SKY at this alpha).
@export var cell_contact_alpha: float = 0.6
@export var cell_hover_alpha: float = 0.3
@export var cell_hover_line_px: float = 3.2
@export var cell_hover_ink: Color = Palette.WHITE_HOT
@export var cell_taken_ink: Color = Palette.NOIR_LEG_TARGET
@export var cell_taken_alpha: float = 0.42
@export var cell_glow_px: float = 6.0
@export var cell_glow_alpha: float = 0.05
@export var cell_pip_px: float = 2.2
@export var cell_dim_alpha: float = 0.25
## A placed piece's glyph in its cell (share of the cell's half size).
@export var cell_glyph_k: float = 0.7

@export_group("Blend")
## plan_only mode: the blend between the noir planning stage and the live raid view lasts `blend_s` (eased), the
## camera moving between the two poses (the live view's orthographic pose is reached as a perspective of
## `blend_fov_min` degrees); the street ribbons, sigils and the other legs dissolve over the first `blend_street_end`
## share while the active leg stays; the noir picture fades over `blend_fade` (from, to) of the blend; the live
## city comes up from `blend_night_k` x Palette.NOIR_RIM_COOL to its full light.
@export var blend_s: float = 1.4
@export var blend_fov_min: float = 10.0
@export var blend_street_end: float = 0.5
@export var blend_fade: Vector2 = Vector2(0.3, 0.95)
@export var blend_night_k: float = 0.22

@export_group("Tactical")
## The planning view's tactical layer in the noir language: the stop's zone (the board's hull) as a soft glowing
## outline, the street strands dimmed to `zone_dim_k` inside it, the core marker, the corp's entry lanes with
## their A/B badges, the crew posts with their weapons' tethers.
@export var zone_ink: Color = Palette.NOIR_NODE_CYAN
@export var zone_line_px: float = 2.0
@export var zone_line_alpha: float = 0.35
@export var zone_glow_px: float = 10.0
@export var zone_glow_alpha: float = 0.1
@export var zone_dim_k: float = 0.45
@export var core_ink: Color = Palette.NOIR_WIN_WARM_HI
@export var core_r_k: float = 0.42
@export var core_glow_alpha: float = 0.25
@export var lane_ink: Color = Palette.NOIR_LEG_TARGET
@export var lane_px: float = 2.0
@export var lane_alpha: float = 0.6
@export var lane_glow_px: float = 7.0
@export var lane_glow_alpha: float = 0.14
@export var badge_lane_r: float = 13.0
## A-220b: our crew posts on the planning board (shield, plate, tether) are crew state: PROTECT (with the shield glyph), as
## on the feed (feed_post_ink).
@export var post_ink: Color = Palette.PROTECT
@export var post_r: float = 9.0
@export var post_label_px: int = 14
@export var tether_alpha: float = 0.55
## The camera aims `cam_node_pull` of the way from the board toward the stop fought's node, so it stays in frame; the
## HQ tower stands `hq_h_k` taller (home).
@export var cam_node_pull: float = 0.35
@export var hq_h_k: float = 1.3
## Tags are pushed up by `tag_avoid_step` px (at most `tag_avoid_tries` times) until clear of every cell.
@export var tag_avoid_step: float = 14.0
@export var tag_avoid_tries: int = 14

@export_group("Playback")
## Story round: on the stage the corp units stand on a dark backing disc (`unit_back_k` of their radius, at
## `unit_back_alpha`) in a soft glow of the leg they walk (`unit_glow_ink`, `unit_glow_k` of the radius, at
## `unit_glow_alpha`); the tick's shots are a warm core over a glow in that ink (`tracer_glow_px`, its alpha).
@export var unit_glow_ink: Color = Palette.NOIR_LEG_TARGET
@export var unit_glow_k: float = 1.45
@export var unit_glow_alpha: float = 0.16
@export var unit_back_k: float = 1.05
@export var unit_back_alpha: float = 0.75
## The noir unit marker (the baked icons do not read on the night city): a ring `unit_ring_k` of the radius,
## `unit_ring_px` wide at `unit_ring_alpha`, its health arc `unit_hp_k` wider at full ink, and the unit type's
## letter at `unit_letter_k` of the radius (px).
@export var unit_ring_k: float = 0.85
@export var unit_ring_px: float = 2.0
@export var unit_ring_alpha: float = 0.35
@export var unit_hp_k: float = 1.6
@export var unit_letter_k: float = 1.0
@export var tracer_glow_px: float = 7.0
@export var tracer_glow_alpha: float = 0.3

@export_group("Tags")
## The node tags (RaidNoirTags): type px, the chip's offset from the roof (px), padding, edge, fill alpha, leader;
## the crew badges' radius and caption px.
@export var tag_px: int = 18
@export var tag_offset: Vector2 = Vector2(34.0, -46.0)
## int22: a tag above this (px from the picture top, the stop banner band) drops below its anchor.
@export var tag_top_min_px: float = 110.0
@export var tag_pad: float = 7.0
@export var tag_edge_px: float = 1.5
@export var tag_fill_alpha: float = 0.82
@export var tag_leader_px: float = 1.5
@export var tag_leader_alpha: float = 0.9
@export var badge_r: float = 15.0
## A-203 pass 6: the radius of a stop's endpoint marker on the route (reticle / flag / heart / cross), px.
@export var marker_r: float = 13.0
## How many rings out (24 px each) a stop label searches round its marker before it is dropped.
@export var tag_rings: int = 10
## Pass 9: the longest leader from a stop's marker to its label, px.
@export var tag_max_lead_px: float = 150.0
## Pass 7: on the briefing a stop's marker snaps onto the dashed raid path when it lies within this many px of it.
@export var marker_snap_px: float = 220.0
## Pass 8: stop markers closer than this put their labels on opposite sides.
@export var marker_pair_px: float = 260.0
## Pass 8: while a piece is held, the legal cells it cannot take stay at this alpha (its own at full, ringed).
@export var tac_cell_unlit_alpha: float = 0.6
## Pass 8: the device plates on the feed ("MINE . ARMED"): small HUD glass plates at this px.
@export var device_tag_px: int = 17
## Pass 8 / A-219: our device plates and boxes ("MINE . ARMED") as neutral HUD chips, never the foe's HARM or the net's
## cyan: the edge and the type in TEXT_HI on the dark glass.
@export var device_tag_ink: Color = Palette.TEXT_HI
@export var badge_px: int = 14

@export_group("Holo city view")
## A-203 holo mode (RaidLook noir_mode "holo"): the briefing's city view frames the stop fought and its
## surroundings at `city_zoom_k` of the stage's own framing; the player pans it (mouse drag, WASD / arrows at
## `pan_key_px_s` px/s), the target kept `pan_margin_lots` inside the city's lots. The incoming raid's legs draw
## in from the corp's end at `reveal_bu_s` BU/s, one after another.
@export var city_zoom_k: float = 0.62
@export var pan_key_px_s: float = 620.0
@export var pan_margin_lots: float = 2.0
@export var pan_drag_min_px: float = 6.0
@export var reveal_bu_s: float = 140.0
@export var reveal_head_bu: float = 6.0

@export_group("A-204 live city")
## A-204 (user: "ditch the noir city. Go from color city to planning table outline and back ... a ghost city. Just
## fade to the ghost opacity instead of transparent"): with `holo_city_live` the city view (briefing, result, city
## execution) is the live color raid city, and the transition pitches its camera into the holoboard pose (the
## narrow lens `live_fov_min` standing in for the ortho pose), dims it to `holo_ghost_city_a` over `live_city_span`
## of the move, and brings the holoboard up over it over `live_board_span`: the stage's picture held at full holo,
## its dark glass luma-keyed (`holo_key_lum`, max channel) so the ghost city shows through. Off = the A-203 noir
## city view (the stage at holo 0), kept behind this switch.
@export var holo_city_live: bool = true
## A-205 (user: "Ghosting of the city only comes on the transition to the planning board. And planning board can
## just be our overhead view"): `holo_board_on` false (default) = planning, placing and the default execution view
## are the live raid view's own overhead pose; the city ghosts (to `holo_ghost_city_a`) only while the camera moves
## between the briefing's pose and it, and the noir stage keeps only the stops' positions (no meshes, no render).
## True = the A-203/A-204 holoboard over the ghost city, kept behind this switch, untuned.
@export var holo_board_on: bool = false
## Pass 11: the ghost keeps the city's lights (pixels over `holo_ghost_lum`, max channel) at `holo_ghost_light_a`
## and its diffuse base at `holo_ghost_city_a` (shaders/raid_noir/raid_ghost_city.gdshader).
@export var holo_ghost_city_a: float = 0.32
@export var holo_ghost_light_a: float = 0.62
@export var holo_ghost_lum: Vector2 = Vector2(0.45, 0.85)
## Pass 11: the ghost city's lights added over the holoboard (under the cells) at `holo_ghost_lights_k` x the board's
## share: the live city's pixels over `holo_ghost_lights_thr` (max channel), times `holo_ghost_lights_gain`.
@export var holo_ghost_lights_k: float = 0.45
@export var holo_ghost_lights_thr: float = 0.5
@export var holo_ghost_lights_gain: float = 1.6
@export var holo_key_lum: Vector2 = Vector2(0.05, 0.32)
@export var live_fov_min: float = 8.0
@export var live_city_span: Vector2 = Vector2(0.05, 0.4)
@export var live_board_span: Vector2 = Vector2(0.25, 0.85)
## Pass 11: the briefing's live city without the raid's grade under the marks (its lights read), and the zone ring
## hugging the stop's cells: the farthest cell centre plus `zone_margin_cells` cells (not the grid's diagonal).
@export var live_brief_bright: bool = true
@export var zone_margin_cells: float = 0.95
## The live city execution's framing: `exec_live_zoom` of the briefing's live framing on the zone (pulled back only
## until the core and the lanes' mouths are in frame).
@export var exec_live_zoom: float = 0.5
## The drone feed's grade on the live color city (scanlines, vignette, REC HUD, roll): off, it does not read on color.
@export var live_feed_grade: bool = false

@export_group("Holo transition")
## The city view to the holoboard (and back), `holo_s` eased: the camera pitches to `holo_pitch_deg` over the stop
## (horizontal lens `holo_fov_deg`, the zone's diameter times `holo_fit_k` across, `holo_lift_k` of the frame
## height lower), the city dissolves over `holo_city_span` of the move (towers sink to `holo_relief`, the fog lifts,
## block dissolve in `holo_dissolve_m` blocks), the holoboard comes up over `holo_board_span`, its tactical layer
## over `holo_tac_span`. raid_table T3_transition is 0.9 s, 48 to 60 degrees; A-203 asks about 1.5 s.
@export var holo_s: float = 1.5
@export var holo_pitch_deg: float = 60.0
@export var holo_fov_deg: float = 60.0
@export var holo_fit_k: float = 1.7
@export var holo_lift_k: float = 0.08
@export var holo_relief: float = 0.42
@export var holo_dissolve_m: float = 6.0
@export var holo_city_span: Vector2 = Vector2(0.15, 0.7)
@export var holo_board_span: Vector2 = Vector2(0.35, 0.9)
@export var holo_tac_span: Vector2 = Vector2(0.7, 1.0)

@export_group("Holoboard (raid_table T1 / T3)")
## A-203: raid_table T3 board (holo_params.json board / strand_on_grid / relief_falloff): the dark glass plate,
## the grid, curbs and lot wire in falloff from the zone (w = floor + (1 - floor) exp(-(d / reach)^2)), the stop
## buildings solid in their leg colors with floor lines, the street strands as three braided noir-blue strands
## per street, lit `strand_e` (off route, on route) with a `strand_route_m` falloff.
@export var holo_plate: Color = Palette.NOIR_HOLO_PLATE
@export var holo_grid_line: Color = Palette.NOIR_HOLO_GRID_LINE
@export var holo_grid_gain: float = 0.4
@export var holo_curb_line: Color = Palette.NOIR_HOLO_CURB_LINE
@export var holo_curb_gain: float = 0.55
@export var holo_bldg_line: Color = Palette.NOIR_HOLO_BLDG_LINE
@export var holo_bldg_gain: float = 0.8
@export var holo_bldg_fill: Color = Palette.NOIR_HOLO_BLDG_FILL
@export var holo_bldg_fill_alpha: float = 0.22
@export var holo_w_grid_px: float = 0.7
@export var holo_w_bldg_px: float = 1.1
@export var holo_w_node_px: float = 2.0
@export var holo_grid_m: float = 10.0
@export var holo_line_emit: float = 1.6
@export var holo_node_fill_emit: float = 1.8
@export var holo_node_floor_m: float = 3.0
@export var holo_falloff_floor: float = 0.22
@export var holo_falloff_m: float = 147.0
@export var strand_holo_ink: Color = Palette.NOIR_STRAND_HOLO_INK
@export var strand_holo_hot: Color = Palette.NOIR_STRAND_HOLO_HOT
@export var strand_e: Vector2 = Vector2(0.15, 0.75)
@export var strand_route_m: float = 70.0
@export var holo_scan_period_px: float = 3.0
@export var holo_scan_strength: float = 0.18
@export var holo_flicker_hz: float = 7.0
@export var holo_flicker_amp: float = 0.05
@export var holo_band_speed: float = 0.18
@export var holo_band_height: float = 0.06
@export var holo_band_gain: float = 0.25
## raid_table tactical colors and weights: the zone (dashed, fill 0.08), the legal cells, brightest on the board
## (fill 0.62, used 0.34, self-lit 0.42, rim 2.6 px x1.35, pips 2.8 px), the core hex, the crew tether, the plates.
@export var tac_zone: Color = Palette.NOIR_TAC_ZONE
@export var tac_zone_dash_m: Vector2 = Vector2(6.0, 2.8)
@export var tac_zone_w_m: float = 0.9
@export var tac_zone_fill: float = 0.08
## Pass 9: the legal cells in their own hue (the old view's drop-ok green, Palette.GAIN), off the cyan city.
@export var tac_cell_fill: Color = Palette.GAIN
@export var tac_cell_line: Color = Palette.NOIR_TAC_CELL_LINE
@export var tac_cell_used: Color = Palette.NOIR_TAC_CELL_USED
@export var tac_cell_fill_alpha: float = 0.62
@export var tac_cell_used_alpha: float = 0.34
@export var tac_cell_self_lit: float = 0.42
@export var tac_cell_rim_px: float = 2.6
@export var tac_cell_pip_px: float = 2.8
@export var tac_core: Color = Palette.NOIR_TAC_CORE
@export var tac_tether: Color = Palette.NOIR_TAC_TETHER
@export var tac_plate: Color = Palette.NOIR_TAC_PLATE
## The intel lanes (shaders/raid_noir/intel_lane.gdshader, raid_addons lane spec): pass 6, from a spawn origin
## `lane_out_cells` cells outside the zone circle along the real lane cells to the cell before the core, `lane_width_px` wide; the A xN badge at the spawn origin.
@export var lane_out_cells: float = 2.4
@export var lane_width_px: float = 40.0
@export var lane_badge_r_px: float = 19.0
@export var lane_badge_px: int = 24
@export var lane_badge_ink: Color = Palette.HARM
## Holo execution (T3): corp units warm-white diamonds with a dark rim, fanned out `fan_k` radii when they share a
## cell; crew tracers; device pulses as rings at `pulse_rings_m`.
@export var exec_unit: Color = Palette.NOIR_EXEC_UNIT
@export var exec_unit_px: float = 19.0
@export var exec_tracer: Color = Palette.NOIR_EXEC_TRACER
@export var exec_pulse: Color = Palette.NOIR_EXEC_PULSE
## A-219: the feed's event pops by meaning: our device firing ("MINE . BURSTS") a neutral TEXT_HI chip, our barricade
## broken ("BARRICADE . BROKEN") a loss in HARM (paired with the word).
@export var event_pop_ink: Color = Palette.TEXT_HI
@export var event_pop_loss_ink: Color = Palette.HARM
## A-220: our crew posts (the shield and its callsign plate) and the HELD verdict in PROTECT (paired with the shield glyph
## and the word HELD), not the noir stage's node cyan.
@export var feed_post_ink: Color = Palette.PROTECT
@export var verdict_held_ink: Color = Palette.PROTECT
@export var pulse_rings_m: Vector3 = Vector3(10.0, 15.0, 21.0)
@export var fan_k: float = 1.25

@export_group("Drone feed (raid_drone feed_spec)")
## A-203 execution overlay (raid_drone feed_spec.json, px at 1080p). Hostile color: `hostile_corp_color` true =
## the raiding corp's palette color (Palette.corp_color), false = `hostile_fixed`. A-204 (user: "do what fits the
## palette"): false, the foes in Palette.HARM, the hue the damage chips already use (no new red).
@export var hostile_corp_color: bool = false
@export var hostile_fixed: Color = Palette.HARM
## Pass 9: the baked unit-icon set in `hostile_fixed`'s ink (assets/raid/icons/<set>_*), for the corp card's icons.
@export var hostile_fixed_icons: StringName = &"rebel_cell"
## The capture's `--hostile=` override (-1 = the knob, 1 = the corp's color, 0 = the fixed one).
static var hostile_override: int = -1
@export var feed_tilt_deg: float = 1.2
@export var feed_scan_pitch_px: float = 3.0
@export var feed_scan_strength: float = 0.16
@export var feed_vignette: Vector3 = Vector3(0.55, 1.08, 0.58)
@export var feed_chroma_px: float = 2.0
@export var feed_desat: float = 0.12
@export var feed_tint: Color = Palette.NOIR_FEED_TINT
@export var feed_tint_k: float = 0.05
@export var feed_roll_px: float = 70.0
@export var feed_roll_gain: float = 0.035
@export var feed_grain: float = 0.022
@export var feed_hud_px: int = 17
@export var feed_key_px: int = 15
@export var feed_bracket: Vector4 = Vector4(18.0, 92.0, 1062.0, 46.0)
@export var box_unit_px: float = 40.0
@export var box_pad_px: float = 6.0
@export var box_line_px: float = 2.0
@export var box_arm_px: float = 11.0
@export var box_group_px: float = 34.0
@export var box_label_px: int = 22
@export var box_plate_h_px: float = 28.0
@export var box_hp_h_px: float = 5.0
@export var box_hp_gap_px: float = 1.5
@export var box_device_px: float = 46.0
@export var tracer_glow_w: float = 14.0
@export var tracer_mid_w: float = 6.0
@export var tracer_core_w: float = 2.5
@export var chip_px: int = 20
## A-203 pass 6: every hit shows its damage: a hit's "-n" chip and a ring on the unit hit stay `chip_hold_ticks` ticks
## after the tick it landed on (fading), so a still or a fast replay shows each unit hit; a lone unit's tracking box is
## at least `box_min_px` square and its type tag is never dropped (it searches `box_tag_rings` rings round the box).
@export var chip_hold_ticks: int = 3
@export var hit_ring_px: float = 4.0
@export var box_min_px: float = 46.0
@export var box_tag_rings: int = 4
@export var pop_tag_px: int = 13
@export var pop_text_px: int = 22
@export var pop_offset_px: Vector2 = Vector2(58.0, -64.0)
@export var pop_reticle_px: Vector2 = Vector2(26.0, 44.0)
@export var verdict_px: int = 92
@export var verdict_band_h_px: float = 112.0
@export var verdict_band_alpha: float = 0.82
@export var verdict_sub_px: int = 18
@export var verdict_feed_dim: float = 0.25
## A-203 pass 4 / 7: LOST never reads as a success color. `verdict_lost_dim` true (default) = a loss by value and
## weight: the word in heavy TEXT_HI on the opaque HUD plate with HARM rules (the damage chips' palette color, no new
## red); false = word and rules in the hostile ink. The plate sits `verdict_gap_px` above the zone's top, clear of the
## HUD's panels and the corp card.
@export var verdict_lost_dim: bool = true
@export var verdict_gap_px: float = 18.0
## A-203 pass 6: the beat's weight. The word is stamped dark on a solid slab of the verdict's hue (the hue stays the
## knob's choice); it slams in from `verdict_slam_k` scale over `verdict_slam_s` s with a `verdict_flash_a` white
## flash over the band fading in `verdict_flash_s` s; the band's rules are `verdict_rule_px` thick.
@export var verdict_slam_k: float = 1.8
@export var verdict_slam_s: float = 0.16
@export var verdict_flash_a: float = 0.55
@export var verdict_flash_s: float = 0.3
@export var verdict_rule_px: float = 6.0
@export var verdict_slab_pad_px: float = 28.0
## Foe vs friend by shape and value: corp units are filled warm-white lettered discs with a dark rim (`foe_r_px`),
## our crew cyan rounded shields; the per-type count tags at `box_tag_px`.
@export var foe_r_px: float = 13.0
@export var box_tag_px: int = 24
## The city view while executing frames `exec_city_zoom` of its briefing framing (pass 7: in close, toward the D1
## drone framing; the zone's core and the lane mouths stay in frame).
@export var exec_city_zoom: float = 0.95
## Pass 7: the corp units' discs on the city feed at this many times `foe_r_px` (D1's big stacked mass).
@export var exec_city_unit_k: float = 1.9
## Pass 9: the lanes on the city feed: a small chevron pair `lane_mark_px` long at each lane's mouth, pointing in.
@export var lane_mark_px: float = 22.0
## The holoboard's stop buildings: their columns `holo_beam_k` x beam_k; relief shading on the lot wire. Pass 7 raised
## the lit stop towers, columns, relief and falloff floor (the board read sterile).
@export var holo_beam_k: float = 4.0
@export var holo_relief_shade: float = 0.7

static var _shared: RaidNoirStageLook = null


## The shipped stage look (loaded once; read-only).
static func shared() -> RaidNoirStageLook:
	if _shared == null:
		_shared = load(PATH) as RaidNoirStageLook
		if _shared == null:
			_shared = RaidNoirStageLook.new()
	return _shared


## Metres `m` in BU.
func bu(m: float) -> float:
	return m / maxf(m_per_bu, 0.001)
