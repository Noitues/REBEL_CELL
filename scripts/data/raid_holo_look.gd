class_name RaidHoloLook
extends Resource
## RV5 (A-211, the user's pick of the v5 raid planning board): every number of the holo planning board on the LIVE procgen
## city, the hacked corp signal composited onto a tron-like view of the city. The v5 plates were made outside Godot
## (D:/rc_tmp/critic/alts/raid_a207, RECIPE.md v3-v5, src/raid207.json); `tools/raid/import_holo_recipe.gd` writes this
## resource from that JSON (the key map is in docs/raid_holo_look.md), `tools/raid/holo_lab.tscn` tunes it live and saves
## it, `tools/raid/holo_parity_capture.gd` checks the game against the plates. Read-only at runtime; the shipped values live
## in `content/raid/raid_holo_look.tres`.
##
## Lengths in LOTS are the city map's lots (CityConfig.lot_bu BU each). The recipe's round 36 lots map 1:1 onto them, so the
## framing and every radius read the same share of the frame as on the plates (DECISIONS RV5).

const CONFIG_PATH := "res://content/raid/raid_holo_look.tres"
## A-218: the cells are edges on the ground, never bright squares: the fill alpha stays at or under this.
const CELL_FILL_A_MAX := 0.15
## UiTheme.STEPS, named here so this content schema never compiles the UI kit (which names the Settings autoload) when
## a `-s` tool (validate_content's ContentRegistry scan) loads it; test_raid_holo_look keeps the two equal.
const TYPE_STEPS: Array[int] = [12, 15, 18, 22, 30, 44, 64]

## Off = the A-205 overhead planning, untouched.
@export var on: bool = true
## How the marks are drawn (STYLE_GUIDE 5.6 "routes and marks are grease pencil"; the user rules between the two):
## "glow" = the v5 plates' lit marks (legs, pins, lane traces, chips, post, 3D stop outlines); "pencil" = the kit's wax
## for the legs, lanes and building outlines and vinyl stickers for the pins, lane chips and the crew post
## (RaidHoloPencil). Same facts, same places; only the material changes. A-218: the user ships pencil; glow stays
## behind the switch.
@export_enum("glow", "pencil") var marks_style: String = "pencil"
## Pencil: the stickers' type step (UiTheme) and how far a building's wax outline sits out from it (px at 1080p).
@export var sticker_step: int = 18
@export var loop_grow_px: float = 7.0
## Pencil (v6gP, src/pencil207.json): the wax's width (px at 1080p; the kit's own is RcPencilLook.mark_width_1080) and the
## share of it the lanes and the building loops take. The legs and loops keep the stop colours; lanes are HARM.
@export var pencil_width_px: float = 5.0
@export var pencil_lane_k: float = 1.1
@export var pencil_loop_k: float = 0.75
## Pencil: the core as a wax hexagon over the core's base, in the core pink, at `pencil_core_k` of the width.
@export var pencil_core: Color = Color(1.0, 0.31, 0.72)
@export var pencil_core_k: float = 0.8
## A-218 (the user: the wax "a little bit brighter", so it reads on the dark holo city): every wax ink's HSV value is
## raised by `pencil_value_lift` (to at most 1), then lightened by `pencil_lighten`. The wax's colour only: no glow,
## no emission.
@export var pencil_value_lift: float = 0.12
@export var pencil_lighten: float = 0.15
## Pencil round 2 (panel clarity: the gold held cells under the gold stop loops read as one thing): the held item's legal
## cells in pencil take the Cell's acid (Palette.CELL_ACID) at the held alpha; glow keeps `cell_held`.
@export var pencil_cell_held: Color = Color(0.83, 1.0, 0.0, 0.55)


## A cell's ink (rgb; alpha = its strength): `holding` = an item is in hand, `legal` = this cell is one of its legal
## cells. Free warm white; the held item's legal cells `held_fill()`; the others warm white x `cell_other_k`.
func cell_ink(holding: bool, legal: bool) -> Color:
	if not holding:
		return Color(cell_free, 1.0)
	if legal:
		return Color(held_fill(), 1.0)
	return Color(cell_free, cell_other_k)


## Wax ink `c` brightened for the dark holo city (A-218): HSV value + `pencil_value_lift` (at most 1), then lightened by
## `pencil_lighten`; alpha kept.
func pencil_ink(c: Color) -> Color:
	var v: Color = Color.from_hsv(c.h, c.s, minf(1.0, c.v + pencil_value_lift), c.a)
	return v.lightened(pencil_lighten)


## The held item's legal-cell fill in the current marks style.
func held_fill() -> Color:
	return pencil_cell_held if pencil() else cell_held


## B5 (sweep 5, 3 of 3 STYLE judges: the resting cells read as dark near-opaque slabs; the user: "brighten a bit"): a
## cell's fill is the holo wire's own light at `cell_fill_a` x the ink's strength, not the cell's warm white. The cells sit
## on the streets, which the holo city draws near black; a warm white film there read as a grey slab over the blue plate,
## while the wire tint lifts the street toward the plate, so the cell reads as lit floor under its brighter edges.
func cell_fill(ink: Color) -> Color:
	return Color(wire, cell_fill_a * ink.a)

@export_group("Body")
## Round 2 (panel: the body read as a flat blueprint against the v6g plates' volumetric holo city): the lit-holo body.
## `body_lit` off = the round 1 body (the parity tool compares). The fill's alpha rises x (1 + `body_h_k`) at
## `body_h_ref_lots` of height and x (1 + `body_near_k`) at the stop (the value fade); window speckle on the walls
## (`win_cell_bu` cells, `win_lit` of them lit, `win_gain` in `win_col`, faded with the value); a soft bloom of the body
## only (`bloom_px` at 1080p, `bloom_k`). The cells and lanes are never bloomed (they are 2D over it).
## PG5c (the stack's bf_tex on the plate-scale grain): `win_from_city` takes the lit windows from the city's own render
## under the board (the building shader lights them per building from bf_tex lit_seed / night_k), a pixel lit as its
## scene luminance runs `win_city_lo`..`win_city_hi`, roofs at `win_roof_k`; off = the world-grid hash (`win_cell_bu`,
## `win_lit`), the round 2 body the parity tool compares.
@export var body_lit: bool = true
@export var body_h_ref_lots: float = 0.5
@export var body_h_k: float = 2.5
@export var body_near_k: float = 1.8
@export var win_cell_bu: float = 4.0
@export var win_lit: float = 0.22
## Roofs carry this share of the walls' lit share (the board looks down at 60 degrees: mostly roofs).
@export var win_roof_k: float = 0.5
@export var win_gain: float = 1.1
@export var win_col: Color = Color(0.75, 0.95, 1.0)
@export var win_from_city: bool = true
@export var win_city_lo: float = 0.12
@export var win_city_hi: float = 0.34
@export var bloom_px: float = 6.0
@export var bloom_k: float = 0.35

@export_group("Camera")
## The planning pose: pitch, yaw, orthographic, `frame_lots` across a 1920 px wide picture (round 36: ortho 188 BU / 6 BU
## a lot = 31.33 lots), centred on the active stop.
@export var pitch_deg: float = 60.0
@export var yaw_deg: float = 135.0
@export var frame_lots: float = 31.33

@export_group("Ghost city")
## The dark table plate; the 10 m street grid (`grid_lots` pitch: the recipe's 10 m = 5 BU = 0.833 round 36 lot, `grid_px` wide, `grid_gain`, falling off as
## floor + (1 - floor) exp(-(d / r)^2), r `grid_fall_lots`); every building body `fill` (alpha = its share) over the plate
## and the grid; cyan wire `wire` x `wire_gain`.
@export var plate: Color = Color(0.016, 0.040, 0.075)
@export var grid_col: Color = Color(0.11, 0.306, 0.541)
@export var grid_lots: float = 0.8333
@export var grid_px: float = 0.9
@export var grid_gain: float = 1.1
@export var grid_fall_lots: float = 9.0
@export var grid_floor: float = 0.2
@export var fill: Color = Color(0.055, 0.227, 0.40, 0.16)
@export var wire: Color = Color(0.486, 0.80, 1.0)
@export var wire_gain: float = 0.85
## The wire's edge tests (the city ink's: normal difference, depth step x ortho / 300) and its soft glow ring.
@export var normal_edge: float = 0.42
@export var depth_edge: float = 1.2
@export var glow_px: float = 3.0
@export var glow_k: float = 0.4
## Height over the stop's ground (BU) above which a pixel is a building mass (its view ray is carried to the ground).
@export var above_bu: float = 1.5

@export_group("Value fade")
## w = floor + (1 - floor) exp(-(d / r)^2) from the active stop, r `fall_lots`; silhouettes and corners x w, facade facet
## lines x `facet_k` w^`facet_pow` (they fade faster). No ring is drawn.
@export var fall_lots: float = 7.0
@export var fall_floor: float = 0.32
@export var facet_k: float = 0.8
@export var facet_pow: float = 2.0

@export_group("Stop outlines")
## Silhouette and corner edges only (normal step over `outline_normal_edge`), `outline_px` at 1080p, a soft glow
## `outline_glow_px` out at `outline_glow_k`, gain `outline_gain`, in the stop's colour.
@export var target: Color = Color(1.0, 0.82, 0.35)
@export var then: Color = Color(1.0, 0.37, 0.78)
@export var end: Color = Color(0.55, 0.36, 1.0)
@export var outline_px: float = 2.0
@export var outline_gain: float = 1.25
@export var outline_glow_px: float = 5.0
@export var outline_glow_k: float = 0.3
@export var outline_normal_edge: float = 0.9

@export_group("Keep rule")
## Every building within `keep_stop_lots` of a stop; when that is fewer than `keep_min_n` buildings or under
## `keep_min_area_lots2` of footprint, the nearest more within `keep_reach_lots`, up to `keep_max_n`; each legal cell keeps
## its one nearest building within `keep_cell_lots`.
@export var keep_stop_lots: float = 1.3
@export var keep_min_n: int = 3
@export var keep_min_area_lots2: float = 3.0
@export var keep_reach_lots: float = 3.0
@export var keep_max_n: int = 5
@export var keep_cell_lots: float = 0.9

@export_group("Sonar ping")
## Ambient "we're reading the signal": every `ping_period_s` a soft wave leaves the active stop at `ping_lots_s` lots/s,
## `ping_width_lots` wide, lighting the grid and the wire as it passes at `ping_amp` (wire x 1 + `ping_wire`), fading out by
## `ping_reach_lots`. Reduced motion: no ping (the static frame).
@export var ping_period_s: float = 6.0
@export var ping_lots_s: float = 6.0
@export var ping_width_lots: float = 2.2
@export var ping_amp: float = 0.35
@export var ping_wire: float = 0.6
@export var ping_reach_lots: float = 20.0

@export_group("Marks")
## The route legs in the stop colours along the streets (`leg_px`), stop pins `pin_px` (the game's reticle, flag, heart)
## `pin_lift_px` above the road point; no map stop tags.
@export var leg_px: float = 3.0
@export var pin_px: float = 30.0
@export var pin_lift_px: float = 20.0
## Cells: the colours. Free warm white; with an item held its legal cells `held_fill()`, the others warm white x
## `cell_other_k`; an occupied cell is not drawn. Inset to `cell_inset` of the cell (1 = neighbours share an edge).
@export var cell_free: Color = Color(1.0, 0.93, 0.80, 0.5)
@export var cell_held: Color = Color(1.0, 0.82, 0.35, 0.8)
@export var cell_other_k: float = 0.6
@export var cell_inset: float = 1.0
## A-218 cell treatment (XCOM-like: one grid on the ground, no bright squares): the fill's alpha (very faint); every
## edge drawn once, `cell_edge_px` wide at `cell_edge_a`; brighter ticks `cell_tick_k` of the edge in from each corner,
## `cell_tick_px` wide at `cell_tick_a`; a node `cell_node_px` in radius at `cell_node_a` on every corner (the
## crossings). Widths are px at 1080p and the ticks a share of the edge, so the grid holds at any lots per cell. A held
## item lifts its legal cells' edges, ticks and nodes by `cell_held_edge_k`, never the fill. Alphas are x the ink's.
## A-218b (the user: resting cells "Brighten a bit"): rest edges 0.6 at 1.8 px, ticks and nodes wider; the tick alpha
## is near 1 already, so the node drops to 0.9 to leave the held lift room (held edges 0.96 over 0.6 at rest).
## B5: the fill is the wire tint (cell_fill()) at 0.12, so the street under a cell lifts toward the plate.
@export var cell_fill_a: float = 0.12
@export var cell_edge_px: float = 1.8
@export var cell_edge_a: float = 0.6
@export var cell_tick_k: float = 0.22
@export var cell_tick_px: float = 3.0
@export var cell_tick_a: float = 0.9
@export var cell_node_px: float = 2.5
@export var cell_node_a: float = 0.9
@export var cell_held_edge_k: float = 1.6
## Lanes: one HARM trace with flow chevrons from the board edge to the target (`lane_px` wide at 1080p); the count chip at
## the lane mouth. The pointer carries a `drag_px` item chip.
@export var lane_px: float = 22.0
@export var drag_px: float = 40.0
## The chip's corner off the pointer (px at 1080p; the plate's pointer sits up-left of the chip).
@export var drag_off_px: Vector2 = Vector2(16.0, 26.0)

static var _shared: RaidHoloLook = null


## The shipped look (loaded once; read-only).
static func shared() -> RaidHoloLook:
	if _shared == null:
		_shared = load(CONFIG_PATH) as RaidHoloLook
		if _shared == null:
			_shared = RaidHoloLook.new()
	return _shared


## Drops the cached look (the lab saves, then reloads).
static func reload() -> void:
	_shared = null


## Tools only (tools/raid/holo_lab): the look the game reads is `l` (a working copy the lab's sliders edit), never the
## loaded resource itself.
static func use_for_tools(l: RaidHoloLook) -> void:
	_shared = l


## The problems with these numbers (empty = valid).
func validate() -> PackedStringArray:
	var out := PackedStringArray()
	if frame_lots <= 0.0:
		out.append("frame_lots must be > 0")
	if grid_lots <= 0.0 or fall_lots <= 0.0 or grid_fall_lots <= 0.0:
		out.append("grid_lots, fall_lots and grid_fall_lots must be > 0")
	if fall_floor < 0.0 or fall_floor > 1.0 or grid_floor < 0.0 or grid_floor > 1.0:
		out.append("fall_floor and grid_floor must be in 0..1")
	if keep_stop_lots < 0.0 or keep_reach_lots < keep_stop_lots or keep_max_n < keep_min_n or keep_cell_lots < 0.0:
		out.append("keep radii / counts out of order")
	if ping_period_s <= 0.0 or ping_lots_s <= 0.0 or ping_width_lots <= 0.0 or ping_amp < 0.0:
		out.append("ping period, speed and width must be > 0, amplitude >= 0")
	if pin_px <= 0.0 or drag_px <= 0.0 or outline_px <= 0.0:
		out.append("pin_px, drag_px and outline_px must be > 0")
	if not marks_style in ["glow", "pencil"]:
		out.append("marks_style must be glow or pencil")
	if cell_fill_a < 0.0 or cell_fill_a > CELL_FILL_A_MAX:
		out.append("cell_fill_a must be in 0..%s (the cells are edges, not bright squares)" % CELL_FILL_A_MAX)
	if cell_edge_px <= 0.0 or cell_tick_px <= 0.0 or cell_node_px < 0.0 or cell_tick_k < 0.0 or cell_tick_k > 0.5:
		out.append("cell edge / tick widths must be > 0, node >= 0, cell_tick_k in 0..0.5")
	if cell_held_edge_k < 1.0 or pencil_value_lift < 0.0 or pencil_lighten < 0.0 or pencil_lighten > 1.0:
		out.append("cell_held_edge_k >= 1 (held lifts the edges), pencil_value_lift >= 0, pencil_lighten in 0..1")
	if not TYPE_STEPS.has(sticker_step) or loop_grow_px < 0.0:
		out.append("sticker_step must be a UiTheme step, loop_grow_px >= 0")
	if win_city_lo < 0.0 or win_city_hi <= win_city_lo:
		out.append("win_city_lo >= 0 and win_city_hi > win_city_lo (the city's lit windows' luminance ramp)")
	return out


## True when the marks are grease pencil and stickers (marks_style "pencil").
func pencil() -> bool:
	return marks_style == "pencil"


## The stop colour of route role `role` (RaidStopMarks TARGET / THEN / END; anything else = the wire).
func role_color(role: String) -> Color:
	match role:
		"target":
			return target
		"then":
			return then
		"end", "hq":
			return end
	return wire


## The value fade at `d_lots` from the active stop (the recipe curve; the parity tool checks the picture against it).
func fade_at(d_lots: float) -> float:
	return fall_floor + (1.0 - fall_floor) * exp(-pow(d_lots / fall_lots, 2.0))
