class_name RaidLook
extends Resource
## The raid look (Deface v3, raid direction C, set 7: art-pass `docs/concepts/raid_v3/NOTES.md` Layers table and the
## designer rulings 2026-11-15; `low_text/LOW_TEXT.md` direction C): the colours, sizes and glyph maps the raid
## screen's look draws its seams with (WorkOrder, RaidStrip, CrewPanel, RaidBoard playback, FactsPanel). View-side
## only, like DefaceLook: read-only content at `content/config/raid_look.tres`; a view never writes it. The shared
## Deface kit (DefaceDraw stickers, PencilSet pencil, RaidVehicle v4 unit icons, RaidBeaconLayer beacons) keeps its
## own numbers.

const PATH := "res://content/config/raid_look.tres"
## The raid view's plan step id (BRaidView.STEP_PLAN), named here so this Resource never compiles the view (and the
## autoloads its tree names) in a `-s` tool run.
const STEP_PLAN := "plan"

@export_group("Type")
## Every line of text the look draws is at least `min_cap_1080` px cap height on a 1080 p screen (set 7). The game
## lays out at `layout_height` px tall, so a size `px` has a cap of px * cap share * 1080 / layout_height.
@export var min_cap_1080: float = 16.0
@export var ref_height: float = 1080.0
@export var layout_height: float = 720.0
## Cap height as a share of the font size: Anton (display) and the mono face (assumed; not measured on a render).
@export var cap_share_display: float = 0.7
@export var cap_share_mono: float = 0.66
## Anton px: live numbers (strip, roster, pills), the order's round head, the report's titles, callsigns.
@export var number_px: int = 17
@export var head_px: int = 24
@export var title_px: int = 28
@export var callsign_px: int = 20
## Mono px: the corp document's lines (work order, after-action report).
@export var doc_px: int = 17

@export_group("Glyphs")
## The raid glyph set (white on transparent, see its manifest.json) and the bible 3.5 outline (share of the box).
@export var glyph_dir: String = "res://assets/raid/glyphs/"
@export var outline_share: float = 0.075
@export var glyph_fill: Color = Palette.NO_TINT
@export var glyph_ink: Color = Palette.NO_TINT
## Glyph boxes (px): live icons (strip, pills), small printed icons (the corner), the class glyph and gear tags in CREW.
@export var glyph_px: float = 24.0
@export var glyph_small_px: float = 18.0
@export var class_glyph_px: float = 22.0
@export var gear_glyph_px: float = 22.0
## Glyph ids by meaning (file names in `glyph_dir` without .png).
@export var glyph_core: String = "raid_core"
@export var glyph_heat: String = "placeholder_burn"
@export var glyph_kills: String = "raid_kills"
@export var glyph_leak: String = "raid_leak"
@export var glyph_tab: String = "raid_tab"
@export var glyph_holds: String = "placeholder_shield"
## Weapon glyphs by weapon id; a weapon without one takes its first role's glyph, else none (the tag shows its
## abbreviation). Device glyphs by device id. Class glyphs by class id.
@export var weapon_glyphs: Dictionary = {}
@export var role_glyphs: Dictionary = {}
@export var device_glyphs: Dictionary = {}
@export var class_glyphs: Dictionary = {}

@export_group("Glass")
## Live readouts sit on glass: a dark pane with a cyan system edge (Layers: core, rows, forecast strip).
@export var glass: Color = Palette.NO_TINT
@export var glass_edge: Color = Palette.NO_TINT
@export var glass_edge_px: float = 2.0
@export var number_ink: Color = Palette.NO_TINT

@export_group("Strip")
## The core tape (heart, one cell per core point: kept / lost), the round diamonds (done / now / to come), the
## credits ring, the strip's gaps (px).
@export var heart: Color = Palette.NO_TINT
@export var core_on: Color = Palette.NO_TINT
@export var core_off: Color = Palette.NO_TINT
@export var core_cell: Vector2 = Vector2(10.0, 18.0)
@export var round_now: Color = Palette.NO_TINT
@export var round_off: Color = Palette.NO_TINT
@export var round_px: float = 9.0
@export var credit_ring: Color = Palette.NO_TINT
@export var heat_color: Color = Palette.NO_TINT
@export var leak_color: Color = Palette.NO_TINT
@export var strip_gap: float = 16.0
@export var strip_pad: float = 8.0

@export_group("Crew")
## CREW, option B (designer ruling 4): the full roster as vinyl stickers in their class colour, two per row.
@export var roster_columns: int = 2
@export var sticker_size: Vector2 = Vector2(104.0, 88.0)
@export var sticker_gap: Vector2 = Vector2(10.0, 30.0)
## Class colours and die-cut silhouettes (DefaceDraw shape ids) by class id; an unknown class takes the default.
@export var class_colors: Dictionary = {}
@export var class_shapes: Dictionary = {}
@export var class_default: Color = Palette.NO_TINT
## Level pips: one per level (on), dark on the vinyl; radius px.
@export var pip_on: Color = Palette.NO_TINT
@export var pip_px: float = 3.5
## The weapon gear tag (dark, slanted) in the sticker's top right, its stars (yellow); tag size px, star radius px.
@export var gear_tag: Color = Palette.NO_TINT
@export var gear_size: Vector2 = Vector2(52.0, 30.0)
@export var gear_star: Color = Palette.NO_TINT
@export var gear_star_px: float = 4.0
## An operative away from this raid: greyscale vinyl at this alpha.
@export var away_alpha: float = 0.55
## The resting tilt of the roster stickers (deg, alternating).
@export var sticker_tilt_deg: float = 3.0

@export_group("Order")
## INCOMING, the intercepted work order (designer ruling 3, set 7): folded to a corner at rest (seal, ROUND n · units,
## the next round's units as small printed icons), unfolded while Tab is held. Corp paper under glass.
@export var paper: Color = Palette.NO_TINT
@export var paper_shade: Color = Palette.NO_TINT
@export var paper_ink: Color = Palette.NO_TINT
@export var paper_faint: Color = Palette.NO_TINT
@export var seal: Color = Palette.NO_TINT
@export var stamp_red: Color = Palette.NO_TINT
@export var corner_size: Vector2 = Vector2(232.0, 92.0)
@export var dog_ear_px: float = 18.0
@export var seal_px: float = 20.0
@export var doc_width: float = 360.0
@export var doc_line: float = 28.0
@export var doc_pad: float = 14.0
## RV1: the unit legend under the order's rounds (RaidLegend): its text size and row height (px), and the icon's radius share of the row.
@export var legend_px: int = 17
@export var legend_line: float = 25.0
@export var legend_icon_share: float = 0.46
## RV1: a weapon's shot beam colour by weapon key (a key not listed draws the white-hot tracer). The PRISM laser is the one
## red beam (designer exception, Palette.SIGN_RED); test_rv1_raid_view pins it to the palette.
@export var beam_colors: Dictionary = {}
## RV1: the six C6 states' pips on a unit's token in the live feed (RaidFeedLayer): the pip fill by frame letter (D U L F B C; never red), the
## pip's radius as a share of the token's, and its step round the token (rad) from the top right.
@export var status_colors: Dictionary = {}
@export var status_pip_share: float = 0.55
@export var status_pip_step: float = 0.9
## The unfolded order draws this many z steps over the screen's later panels (it covers the shop while held).
@export var open_z: int = 20
## The tilt of the paper under the glass (deg).
@export var paper_tilt_deg: float = -1.2
## Critic r1 / build: the order's unit rows show every kind as its icon and xN (never a "+n" sum): a row that does not
## fit shrinks in this step down to this scale, then wraps onto more rows.
@export var order_units_scale_step: float = 0.1
@export var order_units_min_scale: float = 0.75

@export_group("Units")
## Corp units are the bible's v4 icons (designer ruling 2; RaidVehicle): the icon type by unit id, the corp whose
## icons draw (until the raid names its corp), the shape radius as a share of a cell, the frame's status letters
## to the baked ring statuses, the extra status pip (a letter with no baked ring) and its colour.
@export var unit_types: Dictionary = {}
@export var unit_corp: String = "solace"
@export var unit_r_share: float = 0.2
@export var unit_stack_share: float = 0.18
## Critic r1 (raid 1): a unit is never drawn smaller than this radius (px, the 720 p layout), however far the camera
## pulls back to frame the route (plate scale: a ~40 px token at 1080 p); units sharing a cell fan this many radii apart.
@export var unit_min_r_px: float = 13.0
@export var unit_stack_r: float = 1.25
## A shot's tracer: the ink under-stroke and the white-hot line (px).
@export var tracer_ink_px: float = 4.5
@export var tracer_px: float = 2.0
## Chain pills sharing a cell stack upward this far apart (px) instead of overlapping.
@export var pill_stack_gap: float = 4.0
@export var status_rings: Dictionary = {}
@export var pip_color: Color = Palette.NO_TINT

@export_group("Placement")
## Critic r1 (raid 1, r8_place): the planning marks at plate scale. A placed or held weapon is the crew roster's gear
## tag at `piece_tag_k` times its size (never under `piece_tag_min_h` px tall); the held one rides the cursor tilted
## `held_piece_tilt_deg` with a drop shadow. A free slot of the held piece is a lit cyan cell (fill alpha, edge px); the
## reach of a legal snap is hatched orange (fill alpha, hatch alpha, hatch step px); the slot counter chip reads n/N.
@export var piece_tag_k: float = 0.8
@export var piece_tag_min_h: float = 22.0
@export var held_piece_tilt_deg: float = -6.0
@export var held_lift: Vector2 = Vector2(18.0, -22.0)
@export var held_shadow: Vector2 = Vector2(3.0, 5.0)
@export var slot_fill_alpha: float = 0.42
@export var slot_edge_px: float = 2.5
@export var reach_fill_alpha: float = 0.22
@export var reach_hatch_alpha: float = 0.7
@export var reach_hatch_step: float = 6.0
@export var snap_ring_share: float = 0.9
@export var counter_px: int = 17
@export var counter_pad: float = 6.0
@export var held_grow: float = 1.15
## SC4c: the view's HeldSticker is the held piece's sticker; the board draws its own only when this is on.
@export var board_held_sticker: bool = false
@export var reach_ink: Color = Palette.PENCIL_PLAN_NETRUN
## Critic r3 (judge raid_ig2: "the target stop is just a red ring with no placement slots"; B5's diamonds): in planning
## every weapon's slot on the stop fought is a filled diamond (the cell's own iso diamond, grown to at least
## `target_slot_min_px` half size but never past `target_slot_grow_max` times the cell), in this ink with an ink edge;
## while a piece is held, the slots it may not take stay at `target_slot_held_alpha`. The held weapon's legal hover
## reads "REACH n" (its range) beside its hatched reach, `reach_label_gap` px past the reach's right edge.
@export var target_slot_ink: Color = Palette.GAIN
@export var target_slot_alpha: float = 0.9
@export var target_slot_held_alpha: float = 0.35
@export var target_slot_min_px: float = 6.0
@export var target_slot_grow_max: float = 1.4
## RS1b pass 7 (judge raid_ig10: "no flat saturated green squares; outlined cells with an inner glow and a ground decal"):
## the placement cells are outlined (false = the old filled diamonds): a ground decal (ink, alpha), `slot_glow_steps`
## inner outlines fading inward over `slot_glow_inset` of the cell (width px, alpha), and the outline (width px).
@export var slot_outlined: bool = true
@export var slot_decal_ink: Color = Palette.NIGHT_SKY
@export var slot_decal_alpha: float = 0.45
@export var slot_glow_steps: int = 3
@export var slot_glow_inset: float = 0.3
@export var slot_glow_px: float = 3.0
@export var slot_glow_alpha: float = 0.35
@export var slot_outline_px: float = 2.5
## RS1b pass 8 (judge raid_ig11: "outline-only cells read worse than the filled ones; a translucent fill tint plus the
## glowing outline, together"): the cell's fill in its own ink at this alpha (0 = outline only), over the ground decal,
## and the outline's glow halo (width px, alpha) drawn wider under the outline.
@export var slot_tint_alpha: float = 0.5
@export var slot_halo_px: float = 7.0
@export var slot_halo_alpha: float = 0.4
## RS1b pass 9 (judge raid_ig12: "the pale glass diamonds wash out; a stronger fill, top-face shading and three clear
## states"): the fill's top-to-bottom shade (lighten / darken share); a hovered cell's lift, fill alpha and extra rim px;
## an occupied cell's darkening and fill alpha.
@export var cell_face_shade: float = 0.28
## RS1b pass 12 (judge raid_ig15: "the target cell clearly brighter than the free cells"): 0.3 / 0.72 / 1.5 ->
## 0.45 / 0.92 / 3, and a white-hot outline over the reach hatch (cell_hover_line_px).
@export var cell_hover_lift: float = 0.45
@export var cell_hover_alpha: float = 0.92
@export var cell_hover_rim_px: float = 3.0
@export var cell_hover_line_px: float = 3.0
@export var cell_taken_dark: float = 0.5
@export var cell_taken_alpha: float = 0.6
## RS1b pass 12 (judge raid_ig15: "a placed-cell state distinct from the free cells"): an occupied cell's rim.
@export var cell_taken_rim: Color = Palette.CRT_AMBER
## RS1b pass 12 (judge raid_ig15: "a standing token, not a small white tag"): a placed piece stands this many cell
## sizes over its cell on a stand, a framed plate (its size in cells) with its glyph.
@export var token_stand_k: float = 0.32
@export var token_plate_k: Vector2 = Vector2(0.58, 0.44)
## RS1b pass 7 (raid_ig10: "a see-through silhouette that snaps to the cell; valid / invalid tint"): the hovered cell's
## tint (this ink for a legal drop, BRaidLook.BAD otherwise; alpha), and the held weapon's ghost over it at the held
## sticker's size (on, alpha, lift in cell sizes so the cell stays in view).
@export var drop_ok_ink: Color = Palette.GAIN
@export var drop_tint_alpha: float = 0.32
@export var ghost_on: bool = true
@export var ghost_alpha: float = 0.7
## The ghost drawn this many times the held sticker's size (the gear tag alone reads small on the zoomed board).
@export var ghost_scale: float = 1.8
@export var ghost_lift_k: float = 0.9
## RS1b pass 8 (judge raid_ig11: "a full-size item card on the cursor (icon, name, cost) as in B5; dim the invalid
## cells"): the ghost is an item card (on; size px; glyph scale; name and REACH line px) over the hovered cell; placing
## is free, so the card shows no price; while a piece is held every board cell it may not take is darkened by
## `held_dim_alpha`.
@export var ghost_card_on: bool = true
@export var ghost_card_size: Vector2 = Vector2(188.0, 74.0)
@export var ghost_card_glyph_k: float = 1.3
@export var ghost_card_name_px: int = 20
@export var ghost_card_line_px: int = 16
## A weapon with no REACH line (range 0): the card's height is this share of ghost_card_size.y, the name centred.
@export var ghost_card_one_line_k: float = 0.7
## RS1b pass 9 (judge raid_ig12): the drag card rides the pointer this many px over it; the n/N counter sits on the
## hovered cell, this many cell sizes below its centre.
@export var ghost_card_cursor_gap: float = 18.0
## RS1b pass 10 (judge raid_ig13): the card's see-through silhouette on the hovered cell (fill alpha; its edge and glyph
## a little stronger).
@export var ghost_silhouette_alpha: float = 0.2
@export var counter_cell_drop: float = 0.95
@export var held_dim_alpha: float = 0.32
## RS1b pass 9 (judge raid_ig12): a placed device's token is this share of its cell across.
@export var device_token_k: float = 0.78
## RS1b pass 11: a device on a post's cell is drawn this many cell sizes toward the cell's front (clear of the beacon).
@export var device_on_post_drop: float = 0.42
## RS1b pass 11 (judge raid_ig14): placement cells as raised lit tiles: inset from their neighbours, lifted on side
## faces (darkened, alpha), a light bevel on the upper edges, and a per-cell lighten / darken of the ink.
@export var cell_raised: bool = true
@export var cell_inset_k: float = 0.86
@export var cell_depth_px: float = 10.0
@export var cell_side_dark: float = 0.55
@export var cell_side_alpha: float = 0.9
@export var cell_bevel_alpha: float = 0.8
@export var cell_vary: float = 0.12
## RS1b pass 11 (judge raid_ig14: "one highlight per drag"): the drag card snaps lifted over the hovered cell (px), its
## shadow on the cell; false = the pass 9 card on the pointer with the pass 10 silhouette.
@export var ghost_card_snap: bool = true
## RS1b pass 12 (judge raid_ig15: "its bottom point touches the target cell"): the card's pointer, this tall (px).
@export var ghost_snap_lift_px: float = 16.0
@export var ghost_snap_shadow_alpha: float = 0.45
## RS1b pass 11 (judge raid_ig14: "label the cone"): each post's class beacon carries "<CALLSIGN> POST" (px).
@export var beacon_label_px: int = 18
## ... its plate's foot this far over the beacon's foot (beacon art px: over the strip's ring and the HACKER ghost).
@export var beacon_label_rise: float = 112.0
## RS1b pass 12 (judge raid_ig15: the plate crossed the ring's edge): per class where its strip stands taller (HACKER's
## ghost), else beacon_label_rise.
@export var beacon_label_rise_cls: Dictionary = {"HACKER": 150.0}
## RS1b pass 12: the plate this far right of the beacon (px), clear of a token on the cell behind it.
@export var beacon_label_dx: float = 22.0
## RS1b pass 11 (judge raid_ig14: "let the board breathe"): the corp card and the crew cards at this share of their size.
@export var hud_card_k: float = 0.8
## RS1b pass 9 (judge raid_ig12, HQ stop): the cleared plaza under the HQ board's cells: on, its ink and alpha, how
## many cells it reaches past the cells' hull, its drop shadow alpha and its kerb line's alpha.
## RS1b pass 10 (judge raid_ig13): the dark ellipse under the board's cells in the plan step (its alpha at the middle,
## its size as a multiple of the cells' bounds, its soft bands).
@export var ring_darken_alpha: float = 0.62
@export var ring_darken_k: float = 1.45
@export var ring_darken_steps: int = 5
@export var plaza_on: bool = true
@export var plaza_ink: Color = Palette.NIGHT_SKY
## RS1b pass 11 (judge raid_ig14: "the dead dark band inside the ring"): 0.7 -> 0.3, the district shows through.
@export var plaza_alpha: float = 0.3
@export var plaza_grow: float = 0.35
@export var plaza_shadow_alpha: float = 0.5
@export var plaza_kerb_alpha: float = 0.5
@export var reach_label_gap: float = 6.0
## Critic r1 (raid 4): the aftermath dims the board this much under the report (the plate keeps the city readable).
@export var after_dim_alpha: float = 0.35
## Critic r1 (raid 4): the 3D city takes the raid grade (lower value and contrast) under the marks at every raid step.
## Critic r2 (B5 / B3): off; B3's brighter grade on the city picture (raid_grade_*) replaces it.
@export var city_grade_under_marks: bool = false

@export_group("Beacons")
## The R3 class beacon (RaidBeaconLayer's baked strips) standing on each post: the strip by class id and the socket
## width it is drawn over, as a share of a cell.
@export var class_beacons: Dictionary = {}
@export var beacon_cell_share: float = 0.9
## The beacons fade to this alpha while a piece is held (the slots read first).
@export var beacon_held_alpha: float = 0.45

@export_group("Playback")
## Chain callouts are pink pills (set 7: no words): a glyph per chain token where one exists (else the token in
## Anton), then x n. Kill crosses are yellow pencil over the cell (size share of a cell); damage is red pencil.
@export var chain_pill: Color = Palette.NO_TINT
@export var chain_tokens: Dictionary = {}
@export var pill_lift_share: float = 0.9
@export var kill_share: float = 0.5
@export var pop_offset_share: Vector2 = Vector2(0.35, -0.45)

@export_group("Report")
## The after-action report is corp paper (kept as a document): letterhead height, the CLASSIFIED stamp (corp teal:
## a held raid is never red) and its tilt, the HELD sticker (yellow vinyl) and its tilt.
@export var letterhead_h: float = 96.0
@export var footer_h: float = 30.0
@export var classified: Color = Palette.NO_TINT
@export var stamp_tilt_deg: float = -6.0
@export var held_sticker: Color = Palette.NO_TINT
@export var held_tilt_deg: float = -5.0
## The report's label column ink (muted) and value ink.
@export var label_ink: Color = Palette.NO_TINT
## The report's paper margin round its lines (px).
@export var report_margin: float = 28.0

@export_group("Pencil")
## The Cell's pencil (PencilSet, the kit's one wax): its type step (UiTheme step value, as a plain int so the content
## tools load this without the autoloads), the tick's size and the small tally cross (px).
@export var pencil_step: int = 18
@export var tick_px: float = 9.0
@export var tally_cross_px: float = 7.0

@export_group("Stop marks")
## Art lane B batch 4 (B-107 raid plates a-f, `raid_marks.png` ROUTE): the route's stops on the raid city
## (RaidStopMarksLayer; the ring geometry is CityConfig's zr_mm_* block, as on the campaign map). The ring's ink by
## stop state (RaidStopMarks: cur, next, end, fell, held, taken, called_off), its line and halo (px, halo alpha).
@export var stop_inks: Dictionary = {"cur": Palette.HARM, "next": Palette.TEXT_HI, "end": Palette.CELL_PINK,
	"fell": Palette.HARM, "held": Palette.CELL_ACID, "taken": Palette.HARM, "called_off": Palette.TEXT_LO}
@export var stop_line_px: float = 4.0
@export var stop_halo_px: float = 10.0
@export var stop_halo_alpha: float = 0.35
## A lost site's glow (the corp's ink, B-107 "the lost sites glow Solace teal"): radius as a share of the ring, alpha.
@export var stop_glow_share: float = 1.6
@export var stop_glow_alpha: float = 0.35
## RS1b pass 8 (judge raid_ig11: "drop the full-screen pink-red wash at the HQ stop; a local rim round the HQ ring"):
## the HQ stop fought gets a soft rim from `hq_rim_in` to `hq_rim_out` of its ring's radius (alpha at the ring, fading
## out over `hq_rim_steps` bands) in place of the filled glow; false = the old filled glow.
@export var hq_rim_on: bool = true
@export var hq_rim_in: float = 0.92
@export var hq_rim_out: float = 1.28
## RS1b pass 12 (judge raid_ig15: "turn the outer red halo down about 30%"): 0.32 -> 0.22.
@export var hq_rim_alpha: float = 0.22
## RS1b pass 9 (judge raid_ig12: "fewer, wider bands"): 8 -> 3, each band overlapping the next by `hq_rim_overlap`.
@export var hq_rim_steps: int = 3
@export var hq_rim_overlap: float = 0.25
## A stop's building when the campaign has no city map (golden mode: the station's lot on the city plan): its side, lots.
@export var stop_cell_lots: int = 4
## The label chip over a ring (TARGET, THEN, END . HQ, FELL, HELD): fill by label id, its words' ink, Anton px,
## padding (px) and lift over the ring's top (px); the stamped labels (FELL, HELD) land with the motion entry.
@export var stop_chip_fills: Dictionary = {"target": Palette.HARM, "then": Palette.TEXT_HI, "end": Palette.CELL_PINK,
	"fell": Palette.HARM, "held": Palette.CELL_ACID}
@export var stop_chip_inks: Dictionary = {"target": Palette.TEXT_HI, "then": Palette.INK, "end": Palette.TEXT_HI, "fell": Palette.TEXT_HI,
	"held": Palette.INK}
@export var stop_chip_px: int = 20
@export var stop_chip_pad: Vector2 = Vector2(8.0, 3.0)
@export var stop_chip_lift: float = 10.0
## A label that would reach into the board's top band (build's stop banner and verdict chips, px from the board's top)
## goes under its ring instead.
@export var stop_label_top_clear: float = 140.0
## SC4c: a stop's chip keeps this far (px) over the free window's foot (the bottom strip under it).
@export var stop_label_bottom_clear: float = 8.0
## Critic r1 (raid_08 / raid_10): stop chips never overlap each other or an earlier stop's mark. The gap (px) kept
## between chips and the sideways step unit, how many steps each way, and the half size (px) kept round a stop's anchor
## (its ring and the site sticker the moments lay on it).
@export var stop_chip_gap: float = 6.0
@export var stop_chip_nudge_steps: int = 3
@export var stop_mark_keep: Vector2 = Vector2(34.0, 44.0)
@export var stop_land_motion: StringName = &"poster_stamp"
## The HQ stop's heart badge (pink hexagon, white heart): radius px.
@export var hq_badge_px: float = 15.0
## The dotted route stop to stop: dot radius and spacing (px), its outline, the called-off ink; an arrowhead at this
## share of each leg, its size (px).
## Critic r7 (judge: the route survives busy backgrounds): 4.5 -> 5.5, its dark edge (px), and a small arrowhead in
## place of every `route_chevron_every`th dot (size px; 0 = none) besides the leg's big head.
@export var route_dot_px: float = 5.5
@export var route_dot_edge_px: float = 2.5
@export var route_chevron_every: int = 4
@export var route_chevron_px: float = 7.0
@export var route_step_px: float = 15.0
@export var route_dot_ink: Color = Palette.TEXT_HI
@export var route_dot_edge: Color = Palette.INK
@export var route_off_ink: Color = Palette.TEXT_LO
@export var route_arrow_at: float = 0.72
@export var route_arrow_px: float = 11.0
## Critic r2 raid (B5 / B3 map marks): a travelled leg (PASSED) and a called-off leg (OFF) as dashes (length, gap, width
## px), the travelled one in the dot ink at this alpha.
@export var route_dash_px: float = 10.0
## RS1b pass 7 (judge raid_ig10: "thinner dashed path with chevrons and explicit end pins"): the route still to come as
## dashes `route_line_px` wide (false = the dot chain), a chevron every `route_chevron_step_px` px, an end pin radius px.
@export var route_dashed: bool = true
@export var route_line_px: float = 3.0
@export var route_chevron_step_px: float = 70.0
@export var route_pin_px: float = 6.0
## RS1b pass 7 (raid_ig10: "dim the Solace intel panel and the green hex about 25%"): on a compact plan the work order,
## the corp card and the corp's parked hex are darkened by this share; the entry badges the stop layer draws outside the
## ring have this radius px.
@export var intel_dim: float = 0.25
## RS1b pass 8 (judge raid_ig11: "show the x1 / x7 intel in one place"): in the plan step the round's unit counts are on
## the map's lane chips only (the corp card folds to its name and ROUND row); false = on both. The lane chip's unit icon
## is this many radii wide each side of its centre (its dashed ring reaches past the radius), so the lane letter before
## it and the count after it are never under the icon.
@export var intel_on_map_only: bool = true
## RS1b pass 8 (judge raid_ig11: "one route label system: B5's ribbon TARGET > THEN > END HQ, merged with the STOP
## breadcrumb"): in the plan step the stop banner's chips carry the role words (TARGET <id>, THEN <id>, END HQ) and a
## compact plan's map drops its TARGET / THEN chips; false = the map chips and a bare breadcrumb.
@export var route_ribbon_on: bool = true
@export var lane_chip_icon_ring_k: float = 1.6
## RS1b pass 12 (judge raid_ig15: "bigger A/B entry markers with inward arrows"): 12 -> 18, an arrow toward the ring.
@export var entry_badge_px: float = 18.0
@export var entry_arrow_px: float = 14.0
@export var route_gap_px: float = 8.0
@export var route_dash_w_px: float = 3.0
@export var route_passed_alpha: float = 0.45
## The grease-pencil stop rings (the kit's wax, its dark under-stroke): radii as a share of the projected ring's own
## half size (a hand ring a little wider than the crisp one), and a little squash on the ground.
@export var pencil_ring_k: float = 1.1
## Critic r3 (judge raid_ig2): the rings in the kit's hero width, over a dark drop shadow (extra width px, alpha, offset px).
@export var pencil_ring_hero: bool = true
@export var pencil_ring_halo_px: float = 5.0
@export var pencil_ring_halo_alpha: float = 0.8
@export var pencil_ring_halo_offset: Vector2 = Vector2(1.5, 2.0)
## RS1b pass 8 (judge raid_ig11: "the red scribble ring crowds the cells; a thin accent that frames them"): on a compact
## plan the stop fought's ring (still the THREAT ink, no new red) is this share of the wax width over a thinner shadow
## (px); hero_ring_pad_px keeps it off the cells.
@export var pencil_ring_cur_w_k: float = 0.45
@export var pencil_ring_cur_halo_px: float = 1.5
## RS1b pass 10 (judge raid_ig13: the ring passes in front of the blocks): its far half's wax is this share of the near
## half's (1 = one even ring).
@export var ring_back_w_k: float = 0.5
## Critic r4 (judge raid_ig3: "not a hand-drawn scribble"): one confident loop (turns) with a short tail (share of the
## radius past the line).
@export var pencil_ring_turns: float = 1.06
## Critic r5 (judge raid_ig4: "the stop rings float over the noise"): the rings lie on the stop's ground lot as decals
## (its inscribed ellipse in the camera's perspective, at least this share of it and never narrower than before), the
## HQ heart at the lot's centre inside its ring.
@export var pencil_ring_on_ground: bool = true
@export var pencil_ring_ground_k: float = 1.15
@export var pencil_ring_tail: float = 0.03
## Critic r6 (judge: B5's later stops): the THEN and END . HQ rings' wax as a multiple of the ring width (and their
## dark under-ring by the same).
@export var pencil_ring_later_w_k: float = 1.6
## Critic r4 (B5's lane intel on the map): the plan step's lane chips at the target board's lane entries: type px, unit
## icon radius, padding, gap between parts, the chip's distance out from the entry, its fill, edge, letter and count inks.
## RS1b pass 6 (raid_ig9: "pin counts at least 18 px"): 16 -> 18, icon 8 -> 9.
## RS1b pass 10 (judge raid_ig13: "raise the A/B xN spawn labels to at least 18 px"): 18 -> 22 (the layer draws them
## a little under their nominal size), icon 9 -> 11.
@export var lane_chip_px: int = 22
@export var lane_chip_icon_r: float = 11.0
## RS1b pass 6 (raid_ig9: "A/B pins clipped by the ring"): on a compact plan a lane chip sits just outside the stop
## fought's ring, toward its entry or turned round the ring in steps of this many degrees to a clear spot; it is moved
## out in steps of `lane_chip_ring_step_px` (at most `lane_chip_ring_steps`) until it clears the ring.
@export var lane_chip_ring_turn_deg: float = 10.0
@export var lane_chip_ring_step_px: float = 6.0
@export var lane_chip_ring_steps: int = 60
@export var lane_chip_pad: Vector2 = Vector2(6.0, 3.0)
@export var lane_chip_gap: float = 5.0
## Critic r7 (judge: anchor the intel chips to their entry roads): 14 -> 30, with a leader line (width px, the entry's
## dot radius px) from the lane's entry to the chip.
@export var lane_chip_out_px: float = 30.0
@export var lane_chip_leader_px: float = 2.5
@export var lane_chip_entry_r: float = 4.0
@export var lane_chip_fill: Color = Color(Palette.NIGHT_SKY, 0.88)
## A-219: the intel chips mark the foe's lanes, so their edge and letter default to HARM (no GAIN / cyan leaning on overrides).
@export var lane_chip_edge: Color = Palette.HARM
@export var lane_chip_letter: Color = Palette.HARM
@export var lane_chip_ink: Color = Palette.TEXT_HI
## Faint slot previews on the later stops' lots: the lot outline's and the slots' alpha, the slots' half size (share of
## the lot) and their centres (shares of the lot, 0..1 each way): never lit, never counted.
@export var preview_lot_alpha: float = 0.3
@export var preview_slot_alpha: float = 0.35
@export var preview_line_px: float = 1.5
## B3's city grade on the raid city's picture (shaders/city/city_map_grade.gdshader): a lit spot round each stop on the
## board (its radius and falloff, px), the city off the spots dimmed and desaturated (value, saturation, the cool wash
## and its share) and the spots lifted; our marks are drawn over it and stay bright.
## Critic r3 (judge raid_ig2: the target's slots unreadable at the whole-route frame; B5 frames the stops close): the
## plan step frames the stops in the free window under the top banner (px) and inside its sides (px), with this margin
## (BU, a stop ring's reach) and share of the extent each side, down to this ortho (BU across the window). Other steps
## keep CityConfig raid_fit_route_*.
@export var plan_frame_on: bool = true
## Critic r5 (judge raid_ig4): the landmarks' light beams (Halcyon HQ's eye beam) are hidden in the plan step: a city
## landmark's searchlight, no rule's mark, that cut across the TARGET.
@export var plan_hide_landmark_beams: bool = true
## Critic r6 (judge: "searchlights and bright off-target masses"): in the plan step the city's drawn nodes named with
## one of these words (the highway / road / sea-wall light strips, the shore's reflection smear, the landmarks' neon, lit windows and signs, beams)
## are hidden unless their centre is within `plan_damp_keep_bu` BU of a stop or the target.
@export var plan_damp_on: bool = true
## Critic r7 (judge: water reflections, highway loops and landmark silhouettes must still read): only the beams and the
## landmarks' emissive tops (neon, signs) off the route; the light strips, reflections and lit windows stay.
@export var plan_damp_words: PackedStringArray = PackedStringArray(["beam", "__neon", "__sign"])
@export var plan_damp_keep_bu: float = 40.0
## Critic r6: the water's white shore foam in the plan step, as a share of its set gain (the bright jagged lines along
## the canals; 1 = untouched).
## Critic r7: 0.15 -> 0.3 (the canals' edges read again, under the TARGET ring's light).
@export var plan_foam_k: float = 0.3
## Critic r5 (judge raid_ig4: "dark, noisy, low-contrast"; the noise is the city's pinpoint windows and signs): in the
## plan step the raid city's facades are quieter (fewer and dimmer lit windows, fewer and dimmer signs, softer trim and
## edge neon), enough window texture kept that the blocks still read as lived in; 1.0 again at every other step.
@export var plan_quiet_on: bool = true
## `plan_quiet_k` is city_building.gdshader's `quiet` (lit window share and emission, signs, trim and edge neon each
## scaled by it; 1.0 = untouched).
## Critic r6 (judge: "dim harder off the corridor"): 0.5 -> 0.3. Critic r7 (judge: r6 "dead"): back to 0.5.
## RS1b pass 5 (raid_ig8: the target district at full night light; the grade now dims the rest): 0.5 -> 0.6.
@export var plan_quiet_k: float = 0.6
## Critic r7 (judge: r6 "calm but dead", off-route a near-black grainy wash): the plan step's own grade off the route,
## in place of raid_grade_*: value and saturation kept (about 30-40% down), the highlight knee and the window thinning
## gentler (so water, highway loops and landmarks still read), and a soft halo along the route and round the stops
## (corridor radius / falloff px, the stops' spot falloff px).
@export var plan_grade_on: bool = true
## RS1b pass 5 (raid_ig8: "push the rest down 30-40%"): 0.75 -> 0.62 and 0.65 -> 0.58, inside r7's guard band
## (test_critic_raid_r7: never "dead" again).
@export var plan_grade_off_value: float = 0.62
@export var plan_grade_off_sat: float = 0.58
@export var plan_grade_off_hi_k: float = 0.8
@export var plan_grade_off_thin_k: float = 0.3
@export var plan_grade_corridor_r: float = 40.0
## RS1b pass 5 (at the closer zoom the halos lit most of the window): corridor falloff 200 -> 90, spots 180 -> 100.
@export var plan_grade_corridor_soft: float = 90.0
@export var plan_grade_spot_soft: float = 100.0
## RS1b pass 5 (judge raid_ig8: "lift the target district, push the rest down 30-40%, a vignette, a colour identity per
## district"; A-187: the look re-judged at the closer zoom). On a compact raid's plan the target district round the stop
## fought's ring is lit: its radius is the ring's outer radius x `plan_target_r_k` (falloff x `plan_target_soft_k`),
## lifted `plan_target_lift` more than the spots, with a soft local bloom (strength, tap px, the value it starts from).
@export var plan_target_r_k: float = 1.25
@export var plan_target_soft_k: float = 0.8
@export var plan_target_lift: float = 0.3
@export var plan_bloom_k: float = 0.45
@export var plan_bloom_px: float = 5.0
@export var plan_bloom_from: float = 0.5
## Each district's faint corp tint (CityPlan.territory_pair's owner, Palette.corp_color), sampled on a
## `plan_district_res` grid over the picture: its share off the lit areas, and on them as a share of that.
@export var plan_district_k: float = 0.14
@export var plan_district_lit_k: float = 0.25
@export var plan_district_res: Vector2i = Vector2i(64, 36)
## The plan step's vignette (strength at the corners, start as a share of the half diagonal), in place of raid_grade_*.
@export var plan_grade_vignette_k: float = 0.6
@export var plan_grade_vignette_r: float = 0.4
## The route keeps this far (px) outside the stop fought's ring and its wax, and is resampled every
## `route_resample_px` px to be routed round it.
@export var route_ring_clear_px: float = 8.0
@export var route_resample_px: float = 8.0
## RS1b pass 5: the cleaned route's jogs within this many px of a straighter line are dropped (0 = none).
@export var route_simplify_px: float = 10.0
## Critic r6 (judge: B5's closer zoom): the plan camera fits END . HQ pulled up to this share of the way back to the
## stop before it (0 = END fully framed; 1 = the frame closes on TARGET and THEN alone): the largest share, bisected in
## `plan_frame_pull_steps` steps, that still lands END . HQ's centre inside the plan frame by `plan_frame_end_inset_px`
## (its ring may sit at the edge).
@export var plan_frame_last_pull: float = 1.0
@export var plan_frame_pull_steps: int = 6
@export var plan_frame_end_inset_px: float = 6.0
## PG5c (the plate-scale city): when even the full fit (no pull) leaves END . HQ outside that window (its ring's lift and
## the stop inset on a denser city), the camera widens by `plan_frame_end_zoom_k` a step, up to `plan_frame_end_zoom_steps`
## steps, until it is inside: an orthographic widening pulls every point toward the frame's centre, at any cell size.
@export var plan_frame_end_zoom_k: float = 1.06
@export var plan_frame_end_zoom_steps: int = 12
## RC1 (1-lot cells, the 9 x 5 lot window): on the v5 board the plan camera fits the stop's whole window (its lanes'
## ends, the core, every legal cell) to the safe rect between the HUD bars, `plan_window_margin_share` of its size kept
## free on every side (BRaidView.fit_window); off = RaidHoloLook frame_lots across.
@export var plan_window_fit_on: bool = true
@export var plan_window_margin_share: float = 0.02
@export var plan_frame_top_px: float = 70.0
@export var plan_frame_side_px: float = 10.0
## Critic r6 (B5's closer zoom): 14 -> 8. RC1 (single-lot cells): the share 0.03 -> 0.08, the 1-lot board no longer pads the frame, so the stops need the room (the stop inset).
@export var plan_frame_margin_bu: float = 8.0
@export var plan_frame_margin_share: float = 0.0
@export var plan_frame_min_ortho: float = 60.0
## RS1b pass 6 (judge raid_ig9: "zoom so the site fills about 25-30% of the frame", B5's scale): on a compact raid's
## plan the camera centres on the target site (the cells lit for placing; BRaidView.site_world) and zooms in until
## the site's screen box is this share of the plan frame's area (never zooming out; 0 = off).
@export var plan_target_fill: float = 0.28
## RS1b pass 6 (raid_ig9: "CORE readout duplicated"): the board's core counter on the site is dropped while the view's
## CORE chip shows the same count.
@export var core_count_dedupe: bool = true
## RS1b art (designer A-188: "handwave the ends"): on a compact raid (BCampaignRaid.route_ends) the corp HQ the raid
## comes from and our HQ the route ends at are not on the map: each is a dotted path from its end stop toward the real
## HQ, run out to the free window's edge, with the HQ's glyph parked there (inset from the edge, px). The path's
## screen direction is taken from a probe this many lots along the end's `dir`. The parked glyph's radius (px) and the
## words of its chip (the corp's chip leads with the corp's name).
@export var edge_ends_on: bool = true
## RS1b pass 6 (judge raid_ig9: "HQ as a small edge symbol"): inset 54 -> 20 px (the true edge, the glyph's box inside
## the window), glyph 24 -> 16 px.
@export var edge_end_inset_px: float = 20.0
@export var edge_end_probe_lots: float = 12.0
@export var edge_end_glyph_px: float = 16.0
## RS1b pass 6 (designer ruling: the glyphs stay, their chips go; the glyph's shape says corp or home, the STOP strip
## names the route): false = no word chip by a parked glyph.
@export var edge_end_chip_on: bool = false
## RS1b pass 6 (raid_ig9: two dotted lines side by side near THEN): the corp's end path drawn at this alpha on a
## compact plan, so the route the raid takes is the one dotted line that reads.
@export var edge_corp_path_alpha: float = 0.4
@export var edge_end_corp_word: String = "HQ"
@export var edge_end_home_word: String = "OUR HQ"
## RS1b art pass 2 (coordinator, before the judge): one list of reserved screen rects that stop chips and the parked
## glyphs keep clear of: the view's nodes named here (the stop banner and CORE chip, the intercepted work order, the
## round's verdicts and HQ chips; pass 4: the briefing's RAID INCOMING / "<site> FELL" sticker and the right-hand step
## panel) and every crew sticker, each grown by `reserved_pad_px`. A parked glyph slides along the free window's inset
## edge in `edge_end_slide_px` steps to the nearest spot clear of them.
@export var reserved_nodes: PackedStringArray = PackedStringArray(["StopBanner", "CoreChip", "WorkOrder", "Verdicts", "Carried",
	"HqStop", "HqIn", "ResultChips", "RoundBar", "RaidIncoming", "SiteFell", "StepPanel"])
@export var reserved_pad_px: float = 8.0
@export var edge_end_slide_px: float = 24.0
## RS1b art pass 2: stop rings on the compact graph are sized from the site's footprint (world units, so they shrink
## with the closer camera). The stop fought keeps its full ring round its board; every other stop is a smaller pen
## circle (`stop_ring_small_k` of the footprint's inscribed ellipse), shrunk further so it keeps `stop_ring_gap_px`
## clear of the fought stop's ring and of each other, never below `stop_ring_min_px` across its smaller axis.
@export var stop_ring_small_k: float = 0.75
@export var stop_ring_gap_px: float = 16.0
@export var stop_ring_min_px: float = 18.0
## RS1b pass 3: on a compact graph the stop fought's ring hugs its placement board (the weapon slots' diamonds' bounds,
## RaidLookSkin._slot_box) with `hero_ring_pad_px` to spare, centred on the board, not the whole site footprint; it
## shrinks (by `hero_ring_shrink` a step) until it keeps clear of the reserved rects, never below `stop_ring_min_px`.
@export var hero_ring_pad_px: float = 26.0
@export var hero_ring_shrink: float = 0.95
## A stop chip that cannot sit by its ring moves outward in up to `stop_chip_leader_steps` rings of 8 spots, each
## `stop_chip_leader_step_px` further out, and a leader line (`stop_chip_leader_w_px` wide) joins it to its ring.
@export var stop_chip_leader_steps: int = 4
@export var stop_chip_leader_step_px: float = 36.0
@export var stop_chip_leader_w_px: float = 2.5
@export var raid_grade_on: bool = true
## A-219 (no yellow pool on execute): the spot grade (its warm focus pool, the dim off the stops) is off while the
## raid view plays a stop back; true brings the critic r2 grade back on execute.
@export var raid_grade_execute_on: bool = false
@export var raid_grade_r: float = 80.0
@export var raid_grade_soft: float = 70.0
## Critic r4 (judge raid_ig3: "busy and similar in value all over"): off the route corridor and the stops the city is
## pulled down further (value, saturation, a deeper cool wash).
## Critic r5 (judge raid_ig4: the r4 calm "read as murk"): lift, don't only darken: the city off the route keeps most of
## its value and loses its colour instead (desaturated, a light wash); the mid-tones are lifted over the whole picture.
@export var raid_grade_off_value: float = 0.72
@export var raid_grade_off_sat: float = 0.22
@export var raid_grade_wash: Color = Palette.NIGHT_BLOCK_LIT
@export var raid_grade_wash_k: float = 0.1
@export var raid_grade_on_lift: float = 0.3
## B3: contrast and gamma over the whole raid city picture (gamma under 1 lifts the night city's darks so it reads brighter).
## Critic r3 (judge raid_ig2: "murky, near-black purple mush"): an exposure first, so the city sits in the mid tones.
@export var raid_grade_contrast: float = 1.0
@export var raid_grade_gamma: float = 0.64
@export var raid_grade_exposure: float = 2.0
## Critic r3 (B5's light pools): a warm pool on the stop being fought (its landmark lit) and cool pools on the later
## stops, added as light (tint, strength, lit radius and falloff px); `light_base` is the light a black surface takes.
@export var raid_grade_focus_tint: Color = Palette.CRT_AMBER
@export var raid_grade_focus_k: float = 0.7
@export var raid_grade_focus_r: float = 80.0
@export var raid_grade_focus_soft: float = 200.0
@export var raid_grade_pool_tint: Color = Palette.NIGHT_LIGHT_COOL
@export var raid_grade_pool_k: float = 0.35
@export var raid_grade_pool_r: float = 40.0
@export var raid_grade_pool_soft: float = 180.0
@export var raid_grade_light_base: float = 0.15
## Critic r4: the route corridor kept lit (radius and falloff px round the route still to come), the soft glow under the
## route (tint, radius, falloff px, strength) and the vignette (strength at the corners, start as a share of the half
## diagonal).
@export var raid_grade_corridor_r: float = 24.0
@export var raid_grade_corridor_soft: float = 50.0
@export var raid_grade_glow_tint: Color = Palette.TEXT_HI
@export var raid_grade_glow_r: float = 4.0
@export var raid_grade_glow_soft: float = 26.0
@export var raid_grade_glow_k: float = 0.14
@export var raid_grade_vignette_k: float = 0.28
@export var raid_grade_vignette_r: float = 0.55
## Critic r5 (the off-route window glitter): off the route and the stops, values over `from` are softly compressed
## by `k` (far lit windows fade toward the blocks' tone; 0 = none).
@export var raid_grade_off_hi_from: float = 0.3
@export var raid_grade_off_hi_k: float = 2.5
## Critic r5 (the off-route window density, like B5): off the route and the stops, a pixel brighter than its
## neighbourhood (`px` px round it) is pulled to that mean by `k`, except in a fixed `keep` share of `cell` px cells
## (sparse windows stay). 0 = none.
@export var raid_grade_off_thin_k: float = 0.9
@export var raid_grade_off_thin_px: float = 3.0
@export var raid_grade_off_thin_cell: float = 8.0
@export var raid_grade_off_thin_keep: float = 0.2
## Critic r5: the facade quiet for raid view step `step`: plan_quiet_k in the plan step (when on), else 1.0.
func plan_quiet(step: String) -> float:
	return plan_quiet_k if plan_quiet_on and step == STEP_PLAN else 1.0


## An off-board stop pins its label to the board's edge (inset px) with a pointer toward it (px).
@export var stop_edge_inset: float = 34.0
@export var stop_pointer_px: float = 10.0
## The pencil on the city (the kit's wax, PencilSet on the skin's pencil layer; its type step, px): "retake: tier easier"
## beside a lost site, "<CS> falls back" beside the falls-back arrow (the bend as a share of the leg, the head px; the
## width is the material's).
@export var map_pencil_px: int = 22
@export var falls_back_bend: float = 0.45
@export var falls_back_head_px: float = 14.0

@export_group("Crew states")
## The chip under each CREW sticker (RaidCrewStates: HERE / HELPS / AT HQ / OFF / FELL BACK / DEFENDS): fill and ink
## by state, Anton px, padding (px).
@export var crew_state_fills: Dictionary = {"here": Palette.HARM, "helps": Palette.CELL_ACID, "at_hq": Palette.CELL_PINK,
	"off": Palette.TEXT_LO, "fell_back": Palette.CRT_AMBER, "defends": Palette.CELL_PINK}
@export var crew_state_inks: Dictionary = {"here": Palette.TEXT_HI, "helps": Palette.INK, "at_hq": Palette.TEXT_HI, "off": Palette.INK,
	"fell_back": Palette.INK, "defends": Palette.TEXT_HI}
@export var crew_state_px: int = 17
@export var crew_chip_pad: Vector2 = Vector2(6.0, 2.0)
## The LEVEL UP sticker over a sticker on the result (dark vinyl, lime words, tilted deg; crewStats `up` > 0; the rules
## keep no XP, so there is no +XP chip) and the band it takes over each roster row (px).
@export var level_up_fill: Color = Palette.INK
@export var level_up_ink: Color = Palette.CELL_ACID
@export var level_up_px: int = 20
@export var level_up_tilt_deg: float = -4.0
@export var result_band_px: float = 44.0
## "salvage kept" under the roster: the kept weapon's gear tag and the pencil (its type step, px; the skin lays it), the
## block's height (px).
@export var salvage_px: int = 20
@export var salvage_h: float = 44.0
@export_group("Noir")
## A-196 (user: "a side version of raid view that mimics the reference: darken the city, glow the paths, have that
## light reflect a little off the darkened city, keep the node buildings where we can stash people undarkened"): the
## raid view's noir look, behind this switch (false = the shipped look, untouched). View only: RaidNoirLayer draws the
## route ribbons, their spill and the holo ring stacks; the 3D buildings and the picture grade take the numbers below.
## A-206: on (shipped): the A-205 flow (briefing on the color city, planning and execution on the overhead view).
@export var noir_on: bool = true
## A-196 blend (user 2026-11-18): with noir on, "full" shows every raid step on the noir stage; "plan_only" shows
## the briefing and planning on it and blends into the live raid view for execution (and back for the next
## planning); the after-action report stays on the live view.
## A-203 (user): "holo" = the briefing on the city view (panned by the player), planning on the holoboard
## (the camera pitches down, the city dissolves), execution on the holoboard or the city view (a toggle).
## A-206: "holo" shipped (with RaidNoirStageLook holo_board_on false: no holoboard, no noir city).
@export_enum("full", "plan_only", "holo") var noir_mode: String = "holo"
## Street scale (the reference: a close oblique over a few blocks): every step's camera centred on the stop fought's
## site, zoomed in until the site fills this share of the free window's area (0 = the shipped framing), never below
## `noir_min_ortho` BU across. The board must stay whole, so this is as close as the placement allows.
@export var noir_target_fill: float = 0.62
@export var noir_min_ortho: float = 40.0
## City darkening (city_building.gdshader noir_*): every building off the kept boxes at this value and saturation,
## mixed toward the slate ink by `noir_slate_k`; its emission down to `noir_emit`, except a sparse `noir_win_keep`
## share of buildings that keep `noir_win_emit` of theirs, warmed toward `noir_warm` by `noir_warm_k`.
@export var noir_value: float = 0.2
@export var noir_sat: float = 0.3
@export var noir_slate: Color = Palette.NIGHT_STREET
@export var noir_slate_k: float = 0.25
@export var noir_emit: float = 0.1
@export var noir_win_keep: float = 0.15
@export var noir_win_emit: float = 0.8
@export var noir_warm: Color = Palette.CRT_AMBER
@export var noir_warm_k: float = 0.6
## The kept buildings: the route's stops (their site's footprint, BCampaignRaid's route banner) and, when
## `noir_keep_stations`, every site with crew stationed (BCampaignState.stn_at), each footprint grown by this many lots.
@export var noir_keep_stations: bool = true
@export var noir_keep_grow_lots: float = 0.5
## The picture's grade (the ground, trees, roads, props: what the building shader does not reach): value, saturation,
## the cool wash share and the contrast off the kept spots (a spot of `noir_spot_r` px, falloff px, round each kept
## stop); the corridor and route glow of the shipped grade off.
@export var noir_grade_value: float = 0.85
@export var noir_grade_sat: float = 0.85
@export var noir_grade_wash_k: float = 0.3
@export var noir_grade_contrast: float = 1.1
@export var noir_spot_r: float = 40.0
@export var noir_spot_soft: float = 40.0
## Light fog (city_map_grade fog_*: its ink, strength at the top of the picture, the UV y it is full at and gone by)
## and the vignette (strength at the corners, start as a share of the half diagonal).
@export var noir_fog_ink: Color = Palette.NIGHT_BLOCK_LIT
@export var noir_fog_k: float = 0.3
@export var noir_fog_far: float = 0.0
@export var noir_fog_near: float = 0.7
@export var noir_vignette_k: float = 0.6
@export var noir_vignette_r: float = 0.35
## The route ribbons (RaidNoirLayer): strands across the street (their inks in order across, cyan dominant), the gap
## between them and their core width (px), the corner fillet radius (px), a wide soft glow under every strand (width
## px, alpha) and the core's alpha. Drawn additive.
@export var noir_strand_inks: Array[Color] = [Palette.NET_CYAN, Palette.CELL_PINK, Palette.NET_CYAN, Palette.NET_CYAN, Palette.CELL_PINK, Palette.NET_CYAN]
@export var noir_strand_gap_px: float = 4.5
@export var noir_strand_px: float = 2.0
@export var noir_corner_px: float = 30.0
## The street walk's one-lot jogs within this many px of a straighter line are dropped before the fillets.
@export var noir_simplify_px: float = 16.0
@export var noir_corner_steps: int = 6
@export var noir_glow_px: float = 10.0
@export var noir_glow_alpha: float = 0.13
@export var noir_core_alpha: float = 0.75
## The data traffic along the strands: dashes `noir_dash_px` long every `noir_dash_every_px`, `noir_dash_w_px` wide,
## running at `noir_dash_speed` px/s (each strand phase shifted by `noir_dash_shift`), in the white-hot ink.
@export var noir_dash_px: float = 8.0
@export var noir_dash_every_px: float = 75.0
@export var noir_dash_w_px: float = 1.6
@export var noir_dash_speed: float = 70.0
@export var noir_dash_shift: float = 0.37
@export var noir_dash_ink: Color = Palette.TEXT_HI
## The white-hot core's share of the leg's strength.
@export var noir_dash_hot: float = 0.45
## A leg's strength by its place on the route (the shipped route language: the walked part dim, the next leg full, the
## later legs between, a leg past a hold faint; no new red), and the off-map ends' strength.
@export var noir_leg_k: Dictionary = {"walked": 0.3, "next": 1.0, "later": 0.55, "off": 0.15}
@export var noir_end_k: float = 0.4
## The shipped dashed route is not drawn under the ribbons.
@export var noir_hide_dashes: bool = true
## Light spill: a wide blurred copy of every ribbon on the road (`noir_spill_layers` additive strokes up to
## `noir_spill_px` wide, each at `noir_spill_alpha`), and the faint light on the walls by the route
## (city_building.gdshader: its ink, strength, reach and height, in lots).
@export var noir_spill_ink: Color = Palette.NET_CYAN
@export var noir_spill_px: float = 80.0
@export var noir_spill_layers: int = 5
@export var noir_spill_alpha: float = 0.06
@export var noir_wall_ink: Color = Palette.NET_CYAN
@export var noir_wall_k: float = 2.0
@export var noir_wall_r_lots: float = 2.0
@export var noir_wall_h_lots: float = 1.2
## The holo ring stack at each stop (on its ground ellipse): rings at these shares of the stop's ring, their width (px),
## ink and alpha; a pink arc of `noir_arc_deg` on the outer ring turning at `noir_arc_dps`; `noir_ticks` tick marks
## `noir_tick_px` long round the middle ring; a centre glyph (a diamond) `noir_glyph_px` across. `noir_ring_cur` = the
## stop fought gets a stack too; `noir_rings_replace` = the later stops' wax rings are not laid under the stack.
@export var noir_rings_on: bool = true
@export var noir_ring_shares: Array[float] = [0.45, 0.72, 1.0]
@export var noir_ring_px: float = 1.6
@export var noir_ring_ink: Color = Palette.NET_CYAN
@export var noir_ring_alpha: float = 0.85
@export var noir_arc_ink: Color = Palette.CELL_PINK
@export var noir_arc_deg: float = 70.0
@export var noir_arc_dps: float = 18.0
@export var noir_ticks: int = 24
@export var noir_tick_px: float = 5.0
@export var noir_glyph_px: float = 9.0
@export var noir_ring_cur: bool = false
## The stop fought's stack: thin holo rings just outside its own ring (shares of it), ticks on the middle one, no glyph.
@export var noir_ring_cur_shares: Array[float] = [1.05, 1.09]
## The off-map ends' glyphs (the corp's HQ, ours) sit in a stack this many px across (radius), squashed to the ground.
@export var noir_end_ring_px: float = 30.0
@export var noir_end_ring_squash: float = 0.55
## Node rings at the route's street corners (the walk's turns; intersections on the road): a stack `noir_node_r_lots`
## lots in radius on the ground, at most `noir_nodes_max`, each at least `noir_node_gap_lots` from the others and the
## stops; a small holo chip (glyph and a code) beside each, `noir_chip_px` type, its ink alpha.
@export var noir_nodes_max: int = 8
@export var noir_node_r_lots: float = 1.0
@export var noir_node_gap_lots: float = 4.0
## The street walk's jogs within this many lots of a straighter line are not corners.
@export var noir_node_jog_lots: float = 1.5
@export var noir_stop_r_lots: float = 1.6
@export var noir_chip_px: int = 13
@export var noir_chip_alpha: float = 0.8
@export var noir_chip_gap_px: float = 8.0
@export var noir_rings_replace: bool = true

## A-196: a capture's or a dev's noir switch over the shipped `noir_on` (-1 = the look's, 0 off, 1 on); a view-side
## static, so the loaded look is never written.
static var noir_override: int = -1
## A-196 blend: the capture's `--noir_mode=` override ("" = the look's own `noir_mode`).
static var noir_mode_override: String = ""


## A-196: the noir side version is on (the override, else `noir_on`).
func noir() -> bool:
	return noir_on if noir_override < 0 else noir_override == 1


## A-196 blend: true when noir shows only the briefing and planning (the mode, or its override).
## A-203: true in the holo mode (the mode, or its override).
func noir_holo() -> bool:
	return (noir_mode if noir_mode_override == "" else noir_mode_override) == "holo"


func noir_plan_only() -> bool:
	return (noir_mode if noir_mode_override == "" else noir_mode_override) == "plan_only"




static var _shared: RaidLook = null


## The shipped look (loaded once; read-only).
static func shared() -> RaidLook:
	if _shared == null:
		_shared = load(PATH) as RaidLook
	return _shared


## The cap height (px on a 1080 p screen) of `px` text in the display face (`mono` = the mono face).
func cap_1080(px: float, mono: bool = false) -> float:
	return px * (cap_share_mono if mono else cap_share_display) * ref_height / maxf(1.0, layout_height)


## The vinyl colour of class `cls`.
func class_color(cls: String) -> Color:
	return class_colors.get(cls, class_default)


## The die-cut silhouette of class `cls` (DefaceDraw shape id).
func class_shape(cls: String) -> String:
	return String(class_shapes.get(cls, DefaceDraw.SHAPE_TAG))
