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
@export var height_k: float = 3.2
@export var min_h_m: float = 9.0
## Building footprints are inset from their lot by this share each side (the sidewalk gap).
@export var inset_k: float = 0.06

@export_group("Camera")
## The concept's lens (30 mm on 36 mm: about 62 degrees across), its pitch and distance (metres to the ground focus).
@export var fov_deg: float = 62.0
@export var pitch_deg: float = 44.0
@export var dist_m: float = 300.0
## The yaw when `auto_yaw` is off; on, the yaw that lays the leg into the stop fought across the frame from
## `in_from_deg` (screen angle the leg comes in from: 180 = from the left, counter-clockwise), searched in
## `yaw_step_deg` steps.
@export var yaw_deg: float = 74.0
@export var auto_yaw: bool = true
@export var in_from_deg: float = 195.0
@export var yaw_step_deg: float = 1.0
## The focus shifted off the stop fought (screen shares of the frame: + right, + up), so the incoming leg crosses
## the frame and the next stop stays in it.
@export var focus_shift: Vector2 = Vector2(0.06, 0.02)
@export var near_m: float = 4.0
@export var far_m: float = 2400.0

@export_group("Buildings")
## The window grid on the walls (metres) and the lit share on dark towers and on node buildings.
@export var win_w_m: float = 2.4
@export var win_h_m: float = 3.3
@export var lit_dark: float = 0.025
@export var lit_node: float = 0.6
@export var win_emit: float = 3.2
@export var win_emit_dark: float = 1.6
## The dark towers' slab lines (a faint lighter floor line every few floors) and their wall value.
@export var slab_every: int = 3
@export var slab_k: float = 0.35
## Node buildings: a podium (metres) with the tower inset to `node_tower_k`, lobby band / crown (metres) at their
## emission, corner strips at theirs.
@export var node_podium_m: float = 7.0
@export var node_tower_k: float = 0.82
@export var node_lobby_m: float = 2.4
@export var node_lobby_emit: float = 3.0
@export var node_crown_m: float = 1.2
@export var node_crown_emit: float = 4.0
@export var node_strip_emit: float = 2.4
## Node buildings are at least this many lots across (grown into their block, never onto a street) and this tall.
@export var node_min_lots: int = 2
@export var node_min_h_m: float = 34.0
## The node lights: a warm wash round the base (count, energy, range m, height m) and a cool rim from above behind.
@export var node_wash_n: int = 4
@export var node_wash_energy: float = 6.0
@export var node_wash_range_m: float = 34.0
@export var node_wash_h_m: float = 6.5
@export var node_rim_energy: float = 3.0
@export var node_rim_range_m: float = 60.0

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
@export var core_w_m: float = 0.12
@export var mid_w_m: float = 1.5
@export var halo_w_m: float = 4.6
@export var core_emit: float = 1.4
@export var mid_emit: float = 0.75
@export var halo_emit: float = 0.13
## The fade from the plan's focus (metres: full inside, `fade_floor` of it past the far edge) and the dimming next to
## the route (within metres, to its share).
@export var fade_near_m: float = 80.0
@export var fade_far_m: float = 285.0
@export var fade_floor: float = 0.05
@export var route_dim_m: float = 13.0
@export var route_dim_k: float = 0.4
## A core can never be drawn thinner than this (px), so it stays a line far off.
@export var min_px: float = 1.0
## The street skeleton's staircase jogs within this many lots of a straighter line are smoothed out.
@export var simplify_lots: float = 0.9
## Chains shorter than this (lots) are not drawn (blob crumbs).
@export var min_chain_lots: float = 1.5
## Street strands sit this high (metres) over the asphalt, the legs a little higher.
@export var strand_lift_m: float = 0.05
@export var leg_lift_m: float = 0.12

@export_group("Legs")
## Each leg: three woven strands `leg_w_m` wide (amplitude for the TARGET leg / the others, wavelength), a whitened
## core and a halo (width range, emission), at `leg_emit`; a leg's strength by its place on the route.
@export var leg_w_m: float = 0.42
@export var leg_amp_target_m: float = 2.2
@export var leg_amp_m: float = 3.4
@export var leg_len_m: float = 30.0
@export var leg_emit: float = 10.0
@export var leg_core_w_m: float = 0.34
@export var leg_core_emit: float = 16.0
@export var leg_halo_w_m: Vector2 = Vector2(2.6, 5.0)
@export var leg_halo_emit: float = 0.45
## The braid's weave runs along the leg at this speed (metres a second; frozen under reduce effects).
@export var leg_flow_mps: float = 6.0
@export var leg_k: Dictionary = {"walked": 0.25, "next": 1.0, "later": 0.8, "end": 0.6}
## Corners of a leg are rounded with this radius (metres) in `leg_corner_steps` steps.
@export var leg_corner_m: float = 9.0
@export var leg_corner_steps: int = 6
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
@export var sigil_route_emit: float = 2.2
@export var sigil_merge_lots: float = 2.5

@export_group("Ground")
## The wet asphalt: a noise puddle mask at `puddle_scale` per metre (share of puddles), puddle and wet roughness.
@export var puddle_scale: float = 0.022
@export var puddle_share: float = 0.45
@export var puddle_rough: float = 0.0
@export var wet_rough: float = 0.09
@export var ground_specular: float = 0.8
## The faked streak reflection (a vertical blur of the light above the ground, shifted down onto it, px at 1080p).
@export var streak_on: bool = true
@export var streak_near_px: float = 26.0
@export var streak_far_px: float = 60.0
@export var streak_k: float = 1.3
@export var streak_taps: int = 12

@export_group("Atmosphere")
## Distance fog (per metre, its cap), ground fog (strength, height m), glow (HDR threshold, intensity, bloom) and
## the exposure.
@export var fog_density_m: float = 0.0036
@export var fog_cap: float = 0.4
@export var height_fog_k: float = 0.14
@export var height_fog_m: float = 9.0
@export var glow_threshold: float = 0.8
@export var glow_intensity: float = 0.85
@export var glow_bloom: float = 0.05
@export var glow_levels: PackedFloat32Array = PackedFloat32Array([0.0, 1.0, 1.0, 0.8, 0.6, 0.4, 0.0])
@export var exposure: float = 1.0
@export var ssr_on: bool = true
@export var ssr_steps: int = 96

@export_group("Cells")
## The placement cells on the stage (thin holo cells): line px and ink, alpha empty / hovered / filled (selected or
## taken), the hover lift and glow.
@export var cell_line_px: float = 1.6
@export var cell_inset_k: float = 0.86
@export var cell_ink: Color = Palette.NOIR_NODE_CYAN
@export var cell_line_alpha: float = 0.75
@export var cell_fill_alpha: float = 0.06
@export var cell_hover_alpha: float = 0.32
@export var cell_hover_line_px: float = 2.6
@export var cell_hover_ink: Color = Palette.WHITE_HOT
@export var cell_taken_ink: Color = Palette.NOIR_LEG_TARGET
@export var cell_taken_alpha: float = 0.42
@export var cell_glow_px: float = 6.0
@export var cell_glow_alpha: float = 0.18
@export var cell_pip_px: float = 2.2
@export var cell_dim_alpha: float = 0.25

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
