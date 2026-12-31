class_name HqPlatterLook
extends Resource
## The HQ integrity platter's look (designer 2026-11-17, HQ "Disk Map", concept alt_A2_int_c): every number HqPlatter
## and its shader (`shaders/b_hq/hq_platter.gdshader`) draw with. View-side only, like DefaceLook: read-only content at
## `content/config/hq_platter_look.tres`; a view never writes it. Radii and widths are shares of the platter's radius;
## angles are degrees. Colours are Palette tokens chosen in HqPlatter (red is reserved: none here).

const PATH := "res://content/config/hq_platter_look.tres"

@export_group("Size")
## The smallest side the platter asks for (px) and the most wedges it draws (a larger max is clamped).
@export var min_side: float = 240.0
@export var max_wedges: int = 64
## Where wedge 0 starts (degrees clockwise from the top); wedges then run clockwise.
@export var start_deg: float = 0.0

@export_group("Radii")
@export var r_hub: float = 0.3
@export var r_in: float = 0.34
@export var r_out: float = 0.88
@export var rim_in: float = 0.91
@export var rim_out: float = 0.98
@export var bezel: float = 1.0
@export var bezel_w: float = 0.012
@export var hub_ring_w: float = 0.016
## The gap between wedges (share of the radius) and between rim ticks (degrees).
@export var gap: float = 0.012
@export var rim_gap_deg: float = 2.2

@export_group("Intact")
@export var intact_wash: float = 0.14
@export var data_rows: float = 9.0
@export var data_cell: float = 0.035
@export var data_fill: float = 0.5
@export var data_a: float = 0.22
@export var intact_edge_a: float = 0.55
@export var edge_w: float = 0.006
## PTH1 HQ4: the code rain in the intact wedges (the shader's `rain_*`): a glyph column's arc width, the rows across the band,
## the fall speed range (rows per second), the trail (rows), glyph flips per second, the resting and the head brightness.
@export var rain_w: float = 0.03
@export var rain_rows: float = 13.0
@export var rain_speed_min: float = 1.2
@export var rain_speed_max: float = 3.4
@export var rain_trail: float = 7.0
@export var rain_flip: float = 2.0
@export var rain_base_a: float = 0.16
@export var rain_a: float = 0.95

@export_group("Damaged")
## The dark glass, the dead-sector blocks, the pink glitch flecks, the bit-rot speckle and the scan tears.
@export var dead_glass: float = 0.45
@export var block: float = 0.06
@export var block_fill: float = 0.42
@export var block_a: float = 0.55
@export var glitch_at: float = 0.9
@export var glitch_a: float = 0.85
@export var rot_cell: float = 0.012
@export var rot_fill: float = 0.82
@export var rot_a: float = 0.35
@export var tears: int = 2
@export var tear_w: float = 0.01
@export var tear_shift: float = 0.02
@export var tear_a: float = 0.8
@export var split: float = 0.012
@export var split_a: float = 0.55
## Glitch clock steps per second and the share of blocks that re-roll each step (stopped under reduce effects).
@export var glitch_rate: float = 6.0
@export var reroll: float = 0.25
## The seed every damaged wedge's marks start from (each wedge adds its own index).
@export var mark_seed: float = 7.0
## The seed step from one wedge to the next.
@export var seed_step: float = 17.31

@export_group("Rim")
@export var rim_dark_a: float = 0.35
@export var rim_glow_a: float = 0.45
@export var rim_glow_w: float = 0.02

@export_group("Next repair")
@export var next_edge_w: float = 0.012
@export var next_glow_a: float = 0.5
@export var next_glow_w: float = 0.03
@export var next_wash: float = 0.1

@export_group("Hub")
@export var hub_glass: float = 0.9
@export var bezel_a: float = 0.7
## The hub word's size (share of the platter's radius) and its outline (px).
@export var hub_font_share: float = 0.2
@export var hub_outline_px: int = 4

static var _shared: HqPlatterLook = null


## The shared look (loaded once).
static func shared() -> HqPlatterLook:
	if _shared == null:
		_shared = load(PATH) as HqPlatterLook
	return _shared


## The shader parameters this look sets (name -> value), radius-relative.
func shader_params() -> Dictionary:
	return {
		"start_deg": start_deg, "seed": mark_seed, "seed_step": seed_step,
		"r_hub": r_hub, "r_in": r_in, "r_out": r_out, "rim_in": rim_in, "rim_out": rim_out,
		"bezel": bezel, "bezel_w": bezel_w, "hub_ring_w": hub_ring_w, "gap": gap, "rim_gap_deg": rim_gap_deg,
		"intact_wash": intact_wash, "data_rows": data_rows, "data_cell": data_cell, "data_fill": data_fill,
		"data_a": data_a, "intact_edge_a": intact_edge_a, "edge_w": edge_w,
		"rain_w": rain_w, "rain_rows": rain_rows, "rain_speed_min": rain_speed_min, "rain_speed_max": rain_speed_max,
		"rain_trail": rain_trail, "rain_flip": rain_flip, "rain_base_a": rain_base_a, "rain_a": rain_a,
		"dead_glass": dead_glass, "block": block, "block_fill": block_fill, "block_a": block_a,
		"glitch_at": glitch_at, "glitch_a": glitch_a, "rot_cell": rot_cell, "rot_fill": rot_fill, "rot_a": rot_a,
		"tears": tears, "tear_w": tear_w, "tear_shift": tear_shift, "tear_a": tear_a, "split": split,
		"split_a": split_a, "glitch_rate": glitch_rate, "reroll": reroll,
		"rim_dark_a": rim_dark_a, "rim_glow_a": rim_glow_a, "rim_glow_w": rim_glow_w,
		"next_edge_w": next_edge_w, "next_glow_a": next_glow_a, "next_glow_w": next_glow_w, "next_wash": next_wash,
		"hub_glass": hub_glass, "bezel_a": bezel_a,
	}
