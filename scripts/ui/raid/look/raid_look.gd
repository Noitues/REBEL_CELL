class_name RaidLook
extends Resource
## The raid look (Deface v3, raid direction C, set 7: art-pass `docs/concepts/raid_v3/NOTES.md` Layers table and the
## designer rulings 2026-11-15; `low_text/LOW_TEXT.md` direction C): the colours, sizes and glyph maps the raid
## screen's look draws its seams with (WorkOrder, RaidStrip, CrewPanel, RaidBoard playback, FactsPanel). View-side
## only, like DefaceLook: read-only content at `content/config/raid_look.tres`; a view never writes it. The shared
## Deface kit (DefaceDraw stickers, PencilSet pencil, RaidVehicle v4 unit icons, RaidBeaconLayer beacons) keeps its
## own numbers.

const PATH := "res://content/config/raid_look.tres"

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
@export var glyph_core: String = "picto_hp"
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
## The unfolded order draws this many z steps over the screen's later panels (it covers the shop while held).
@export var open_z: int = 20
## The tilt of the paper under the glass (deg).
@export var paper_tilt_deg: float = -1.2

@export_group("Units")
## Corp units are the bible's v4 icons (designer ruling 2; RaidVehicle): the icon type by unit id, the corp whose
## icons draw (until the raid names its corp), the shape radius as a share of a cell, the frame's status letters
## to the baked ring statuses, the extra status pip (a letter with no baked ring) and its colour.
@export var unit_types: Dictionary = {}
@export var unit_corp: String = "solace"
@export var unit_r_share: float = 0.2
@export var unit_stack_share: float = 0.18
@export var status_rings: Dictionary = {}
@export var pip_color: Color = Palette.NO_TINT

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
