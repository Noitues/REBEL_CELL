class_name BHqScreen
extends Control
## Campaign B HQ workshop (slice S8b; PORT_SPEC 4.3 "HQ", ART_CANDIDATES 3.6). SC1: the DEFENSE door's HQ upgrades;
## weapons and the dossier have their own screens (BWeaponsScreen, BDossierScreen).
## Shows HQ integrity (as damage to the place), the workshop (repair, inventory, depot, Vault, device stars, a weapon
## order), the city services (deflect heat, safety net, repair HQ x3, restation; the map sells nothing; deck removal /
## upgrade are the shop's) and the crew (class, level, station, traits, weapons, the slot buy, talent offers). Every
## control emits a move upward (`intent`); the flow applies it to the session and calls `show_result` (Signal Up, Call
## Down: this view never changes the session). A buy the rules refuse is greyed with its reason (BHqWhy), before and
## after it is pressed. No red on this screen.
## Art port A8 (critic alts/hq_cyber alt_A8, "HQ // OUR SERVER"): three columns of slate panels under BGame's HUD bar
## (HQ round 5: one hero; the cell's side is painted slate with a drop shadow and a bevel, never glass, which is the
## corp's). /ROOT is the hero (pink): the platter (art's HqPlatter in "PlatterSlot") with the NEXT sector ringed in grease
## and the lit pink REPAIR card, the screen's one solid buy (REPAIR HQ +N under it, the secondary repair); taped CORRUPTED
## strips over the damaged arc; BUILD's three partitions as rack bays under it. WORKSHOP holds the device stickers (their
## own tints, MAX on a starred device), WEAPON ORDER a page of weapon stickers (the picked operative's class first, paged by the arrows in its head),
## the star stepper and ORDER. CITY SERVICES are stickers with a red pen price (READY a pen check); CREW the operatives
## as polaroids (the round 39 portrait finish; the crew file as the polaroid's tooltip), the picked one lifted under
## orange tape, their loadout chips, the picked file's weapon-slot row, and the ARCHIVE door. The
## HUD bar's MENU [ESC] is the way out (ESC closes; no second ESC here). Contract: docs/handoff/STATE_screens_s8b.md.
## HQ B9a2 port (critic alts/hq_cyber alt_B9a2, locked by A-200; A-198): every panel is one HqTiltFrame (same chamfer,
## the right-hand ones mirrored, the edge and rail in the panel's colour at one intensity) with the B8b board inside,
## cut out from under every line of content; the wires branch from the wheel's bus into every panel and end in emitter
## pads; nothing is disabled (no grade, no grey panels); REPAIR is a small panel right of the wheel holding one City
## Services row (wrench ring, PATCH +N, the reason, its buy), with the wheel's damaged arc turned to face it (a view
## rotation) and the NEXT wedge in a lime bracket pointing at it; one buy rule (affordable: lime outline and price;
## short: desaturated, locked); the hologram only on the panel under the pointer or the keyboard's focus.

## A move for the session (BCampaignSession.move), e.g. "ws:repair", "recruit:CLASS", "talent:1@0".
signal intent(move: String)
## Offer `n` of the waiting doctrines goes on `wedge` of /root and the rules will take it. Said just before the move is sent, so what stands is
## still the old wheel. The sticker was held at `from` (screen px), `radius` from its middle to its edge.
signal picked(n: int, wedge: int, from: Vector2, radius: float)
## The player leaves the HQ (the flow goes back to the map / the screen it came from).
signal closed()
## A door to a sibling screen was pressed (BWorkshopScreen.TAB_DOSSIER): BGame opens it.
signal tab_requested(tab: String)

## HQ B5 "Core Stage" (alt_B5): where each part stands, as shares of the stage (the screen inside its safe margin, laid
## out at 1280 x 720): the left terminals (CREW, full height), the right ones (WEAPON ORDER over CITY SERVICES), the
## /root wheel and the REPAIR card in the middle, BUILD's two slot plates under the wheel either side of its traces, the
## WORKSHOP console along the foot, the title over the wheel's corner.
const STAGE_RECTS := {
	"CREW": Rect2(0.0, 0.0, 0.235, 1.0),
	"REPAIR": Rect2(0.765, 0.0, 0.235, 0.1),
	"BUILD": Rect2(0.765, 0.115, 0.235, 0.205),
	"BUILD_R": Rect2(0.765, 0.335, 0.235, 0.205),
	"SERVICES": Rect2(0.765, 0.555, 0.235, 0.445),
	"CORE": Rect2(0.33, 0.0, 0.34, 0.48),
	"TITLE": Rect2(0.33, 0.0, 0.2, 0.06),
	"WORKSHOP": Rect2(0.245, 0.5, 0.505, 0.27),
}
## PNC1 (2.9): the ARCHIVE book at the foot of the screen like the other closed notebooks (only its top shows: the title box and the
## word), centred under the workshop: its width, the height that shows and its full height (the rest is under the screen's edge).
## PHB2 (designer 2026-11-29, D): the book is FULL size (one page of the open ARCHIVE: BDossierScreen's) sitting low, the screen's edge hides all
## but its top (NotebookCover.parked_visible_h); the title's lettering scales with it.
const ARCHIVE_BOOK_W := BDossierScreen.BOOK_W * 0.5
const ARCHIVE_BOOK_H := BDossierScreen.BOOK_H
const ARCHIVE_WORD := 3.2
## PHB3 (designer 2026-11-29, 3): the parked book sinks this many px lower still (the bottom of the title may be cut by the screen's edge).
const ARCHIVE_SINK := 36.0
## The terminals and how each tilts (the far edge faces the core; the console pitches back), and the core's light on
## each side's far edge (the cell's pink on the crew's side, cyan on the build side).
const TILTS := {
	"CREW": HqTiltFrame.Tilt.FAR_RIGHT,
	"SERVICES": HqTiltFrame.Tilt.FLAT_MIRROR,
	"WORKSHOP": HqTiltFrame.Tilt.FAR_TOP,
	"BUILD": HqTiltFrame.Tilt.FLAT_MIRROR,
	"BUILD_R": HqTiltFrame.Tilt.FLAT_MIRROR,
	"REPAIR": HqTiltFrame.Tilt.FLAT_MIRROR,
}
## HQ4 (designer 2026-11-29): the right-hand stack, top to bottom, stacked by what each panel's content needs with this gap between
## frames (px; the leftover height widens it up to STACK_GAP_MAX). A frame never leaves its own band: FAR_LEFT frames drew corners outside it.
const STACK := ["REPAIR", "BUILD", "BUILD_R", "SERVICES"]
const STACK_GAP := 8.0
const STACK_GAP_MAX := 16.0
## REPAIR's hand-written price hangs below its card: the room its frame keeps for it (px).
const REPAIR_PRICE_ROOM := 16.0
## B9a2: each panel's colour (its frame, rail, board and wire): the crew's side orange, the build and city side cyan,
## the workshop yellow, REPAIR the cell's pink. The build and city side (ORDER, SERVICES, BUILD, BUILD_R) is not listed:
## it takes the city cyan through the skin (panel_colour).
const PANEL_COLOURS := {
	"CREW": Palette.ROUTE_ELITE,
	"WORKSHOP": Palette.END_NOTE_YELLOW,
	"REPAIR": Palette.CELL_PINK,
}
## B9a2: REPAIR's subtle pink glow (the frame halo's strength; the others' is 1).
const REPAIR_GLOW := 3.0
## B9a2: the wheel's damaged arc faces REPAIR (compass degrees: the panel sits right of the wheel).
const NEXT_FACE_DEG := 90.0
## B9a2: REPAIR's trunk leaves the rim low enough to run under the panel's foot (px of clearance under the lead).
const REPAIR_TRUNK_CLEAR := 6.0
## B9a2: small grey lettering about 12 % larger, lifted this share toward TEXT_HI; the soft dark halo round light
## lettering (outline px, alpha).
const SMALL_GREY_GROW := 1.12
const SMALL_GREY_LIFT := 0.35
const TEXT_HALO_PX := 4
const TEXT_HALO_A := 0.6
## B9a2's one buy rule: an affordable buy's dark fill and lime rim (px); REPAIR's rim.
const BUY_FILL_A := 0.45
const BUY_RIM := 2
const BUY_RIM_HOT := 3
## B9a2: the NEXT wedge's bracket: its pad round the wedge (px, degrees), the outline's and the corner brackets' widths
## (px), the brackets' length (share of the side), the dark bed's extra width (px); the NEXT tag's slant (px).
const NEXT_PAD := 3.0
const NEXT_PAD_DEG := 1.5
const NEXT_LINE_PX := 1.5
const NEXT_BRACKET_PX := 3.5
const NEXT_BRACKET_LEN := 0.3
const NEXT_BED := 3.0
const NEXT_ARC_STEPS := 8
const NEXT_TAG_SLANT := 8.0
## B9a2: REPAIR's service row (its least height, its ring).
const REPAIR_ROW_H := 48.0
## PCW1: a doctrine pick button and its ink border.
const DOC_PICK_SIZE := Vector2(132, 58)
const DOC_PICK_BORDER := 3
## PCW1: the pick panel's backing alpha, padding and its lift from the screen foot (over the workshop).
const DOC_PICK_BG_A := 0.92
const DOC_PICK_PAD := 12
const DOC_PICK_LIFT := 180
## PTT2: the wheel2 picks panel's inset from the left edge and lift from the screen foot.
const WHEEL2_PICK_INSET := 16.0
const WHEEL2_PICK_W_SHARE := 0.42
const REPAIR_RING := 34.0
## A-197: the trunks' drop columns in the gap between the BUILD plates (how many; their inset past a plug's lead, px),
## and how far over the BUILD plates' heads the CREW lane runs (px).
const PLUG_COLS := 5
const PLUG_COL_PAD := 4.0
const PLUG_LANE_LIFT := 12.0
## The weapon order's paging keys (the keycaps in its head show these very keys).
const PAGE_PREV_KEY := KEY_BRACKETLEFT
const PAGE_NEXT_KEY := KEY_BRACKETRIGHT
## The pager: a page dot's radius and gap (px), a keycap's size.
const PAGE_DOT := 3.0
const PAGE_DOT_GAP := 6.0
const KEYCAP := Vector2(18, 20)
## The data motes drifting up through the volume: how many, their life (s), their rise (px/s), size (px), alpha.
const MOTES := 90
const MOTE_LIFE := 7.0
const MOTE_RISE := 26.0
const MOTE_PX := 2.0
const MOTE_A := 0.55
## /root: the platter, its stage, the REPAIR card beside it (REPAIR HQ +N under the card, the secondary repair).
const PLATTER_SIZE := Vector2(306, 306)
const STAGE_SIZE := Vector2(320, 320)
## The NEXT link socket's rim lift.
const CARD_RIM_LIFT := 0.6
## The wrench's size (px; REPAIR's ring scales it).
const WRENCH_PX := 34.0
## The screen's title tab (top-left of the /ROOT frame) and the answer toast (bottom centre, over the panels).
const TITLE_TAB_CUT := 8
const TOAST_MARGIN := 12
## The masking tape's alpha (the crew's tape, the tape headers).
const TAPE_ALPHA := 0.9
## The REPAIR card's cut corner and the panels' (top-left, bottom-right); the hero's edge width, a panel's edge, the
## hero's glow size, the plate's chamfer.
const CUT := 14
const PANEL_CUT := 10
const EDGE_HERO := 3
const EDGE_A := 2
const EDGE_B := 1
const GLOW_HERO := 16
const GLOW_A := 6
const GLOW_ALPHA := 0.35
## The hero's outer glow rings.
const GLOW_STEPS := 6
const PLATE_CUT := 10
## HQ round 5 (A8's material): the panels' slate (desk dark toward the server navy), their edge, the bevel's light and
## dark alphas, the drop shadow (offset, size, alpha); a row slab's lift (and on hover); a recess's fill alpha.
const SLATE := Color(Palette.HQ_SLATE, 0.96)
const SLATE_EDGE := Palette.DESK_METAL
const BEVEL_LIGHT_A := 0.1
const BEVEL_DARK_A := 0.6
const PANEL_DROP := Vector2(0, 6)
const PANEL_SHADOW := 12
const PANEL_SHADOW_A := 0.65
const SLAB_LIFT := 0.06
const SLAB_HOT := 0.06
const WELL_A := 0.55
## A header sticker: the die-cut edge (px), its corner, its tilt (deg); a tape header's tilt and alpha.
const PLATE_DIE := 3
const PLATE_CORNER := 4
const PLATE_TILT := -2.0
const TAPE_TILT := -1.5
const PANEL_PAD := 10
## Stickers (device, weapon, door): the die-cut edge, the corner, the tile sizes.
const DIE_PX := 3
const STICKER_CORNER := 7
## B5: the WORKSHOP console holds the seven devices in one row.
const DEVICE_TILE := Vector2(64, 96)
const DEVICE_STICKER := Vector2(58, 48)
## round 6: a weapon tile is as tall as its head, sticker and name (no dead band under the name).
## B5: five to a page in the right-hand terminal; a name may take two lines there (the narrow column).
const WEAPON_TILE := Vector2(48, 78)
const WEAPON_STICKER := Vector2(48, 42)
## Room above a sticker for the chip that stands on its edge (PICKED).
const TILE_HEAD := 10.0
## WEAPON ORDER shows a page of stickers (columns x rows), paged by the arrows in its head (round 5: two rows, not a
## spreadsheet).
const ORDER_COLS := 5
const ORDER_ROWS := 1
const PAGE_ARROW := Vector2(30, 26)
## A-197: the pictogram on the picked weapon's plate (px).
const PICK_ICON := 22.0
## A sticker's name never cuts and never wraps (round 5): it steps down in size onto one line, not under this share.
const NAME_MIN_SCALE := 0.62
## B7 judge: WEAPON ORDER's names start at BODY and never step under this share of it (19 px of the 1080 frame).
const ORDER_NAME_STEP := UiTheme.BODY
const ORDER_NAME_MIN_SCALE := 0.85
const STICKER_ICON := 30.0
## The fewest device stickers a WORKSHOP row holds (the flow takes more when the frame is wider).
const DEVICE_COLS_MIN := 8
## hq_ig5: the disk grows into the /root panel's room up to this scale of STAGE_SIZE.
const DISK_GROW_MAX := 1.3
## hq_ig5 sticker finish (alt_A8): the drop shadow's offset (px) and alpha, the bevel's width (px) and its light / dark
## shares, the rim light's alpha, the sheen band's width (share of the face) and alpha, the gloss alpha, the foil's
## stripe pitch (px) and alpha.
const STICKER_DROP := Vector2(0, 3)
const STICKER_DROP_A := 0.45
const BEVEL_PX := 3.0
const BEVEL_LIGHT := 0.22
const BEVEL_DARK := 0.3
const RIM_A := 0.85
const SHEEN_W := 0.22
const SHEEN_A := 0.17
const GLOSS_A := 0.07
const FOIL_PITCH := 7.0
const FOIL_A := 0.35
## A scroll's rail (px) and its alpha.
const SCROLL_W := 4
const RAIL_ALPHA := 0.15
## Partitions: a rack bay's size and gap, the most bays drawn.
const BAY := Vector2(32, 38)
const BAY_GAP := 4
const BAY_MAX_DRAWN := 6
## Pills: height, corner; the service row's height and ring icon.
const PILL_H := 26.0
const PILL_CORNER := 13
## PTC1 RW13: the pen price: the loop's radius as a share of the pill height, its pad past the number (px), the pill's least width as a share of its height.
const PEN_LOOP_K := 0.85
const PEN_LOOP_PAD := 10.0
const PEN_PILL_W_K := 1.8
const SVC_ROW_H := 58.0
## B7 judge: CITY SERVICES' titles at 27 px and reasons at 22 px of the 1080 frame (LABEL and BODY here).
const SVC_TITLE_STEP := UiTheme.LABEL
const SVC_LINE_STEP := UiTheme.BODY
## The crew's weapon-slot row (one line: the slot, whose, the price).
const SLOT_ROW_H := 36.0
const SVC_RING := 40.0
## PTH1 HQ1: the STAR sticker's key in the device list, its tint's darkening, and the pen amount's room in a head (px).
const STAR_KEY := "__star__"
## PTH1 HQ7: the empty crew place's BOT icon (the head's width as a share of the place's short side), its dotted outline
## (alpha, inset, dash, gap, line px).
const BOT_K := 0.42
const BOT_A := 0.6
const BOT_INSET := 4.0
const BOT_DASH := 8.0
const BOT_GAP := 6.0
const BOT_LINE := 2.0
## PTH1 HQ2: a city service sticker's icon (px), its line's ink alpha, the pen answer's room (px), the pen price's type step
## (bigger than the look's) and the checkmark's size (px).
const SVC_STICKER_ICON := 26.0
const SVC_LINE_INK_A := 0.7
const SVC_PEN := Vector2(86.0, 50.0)
const SVC_PEN_STEP := 42
const SVC_REFUSED_A := 0.55
const SVC_CHECK := Vector2(46.0, 34.0)
const STAR_TINT_DARK := 0.45
const HEAD_PEN := Vector2(120.0, 28.0)
const STAR_PX := 11.0
const STAR_INNER := 0.45
const STAR_GAP := 3.0
## Crew polaroids: the card, the photo window inside it, the lift and tilt of the picked one, the tape.
const POLAROID := Vector2(116, 158)
const POLAROID_PHOTO := Vector2(100, 92)
const POLAROID_PAD := 8.0
## HQ round 6: the callsign row and the class . trait line inside the print, under the photo (px).
const POLAROID_NAME_H := 26.0
const POLAROID_ROLE_H := 16.0
const PICKED_LIFT := 1.04
## PRS2: how faint a benched operative's print is.
const BENCH_ALPHA := 0.55
const PICKED_TILT := -2.5
const REST_TILT := 2.0
const TAPE_SIZE := Vector2(86, 20)
const BADGE_R := 19.0
## A-197 (B7): the class badge's tilt (deg).
const BADGE_TILT := 12.0
const PORTRAIT_RIM := 0.9
const PORTRAIT_HAZE := 0.35
const LOADOUT_CHIP := Vector2(40, 28)
## The doors (ARCHIVE): A8's chunky stickers, the word under each.
## B5 judge: smaller door chips in the crew's corner.
const DOOR_TILE := Vector2(76, 58)
const DOOR_STICKER := Vector2(72, 32)
const DOOR_ICON := 22.0
## PNA1 NB2: the ARCHIVE door's cover (px) and its title scale.
const DOOR_COVER := Vector2(72.0, 34.0)
const DOOR_COVER_WORD := 0.45
## The restation prices, in the order the buttons show them.
const STATION_PAYS: Array[String] = ["free", "heat", "cr"]
## The look tokens: the hero's pink, the one primary buy's lime, the picked orange, a refused buy's grey, the plates.
const PRIMARY := Palette.CELL_PINK
const CORE_STAGE := preload("res://shaders/b_hq/hq_core_stage.gdshader")
const PICKED := Palette.CELL_ACID
const SELECTED := Palette.ROUTE_ELITE
## B7 judge: small grey lettering stays at 65 % value or more (TEXT_LO is 61 %; TEXT_MID is 84 %).
const REFUSED := Palette.TEXT_MID
## HQ round 6: the header stickers in A8's cream (only the REPAIR hero carries saturated colour).
const PLATE_YELLOW := Palette.PAPER
## A-197 (B7): the cyan title banner (a slanted strip, dark lettering) heading BUILD, DEPOT / VAULT and CITY SERVICES;
## its slant (px) and the services' tint (the rows' edge and the ring's colour).
## (the banner's colour is banner_colour(): the city cyan through the skin)
const BANNER_SLANT := 14.0
const SVC_EDGE_A := 0.55
const SVC_FILL_A := 0.85
const MAX_FOIL := Palette.END_NOTE_YELLOW
const ROW_EDGE_ALPHA := 0.45
## An affordable secondary buy's outline alpha (neutral: the REPAIR card's pill is the one filled lime).
const SECONDARY_EDGE_ALPHA := 0.7
## Critic UI r1: the closed stamp's tilt (deg) and the closed panels' alpha.
const CLOSED_TILT := -6.0
const CLOSED_ALPHA := 0.35

var gs: BCampaignSession = null
## The last answer in words (what was done, or why it was refused).
var note: String = ""
var note_refused: bool = false
## move id -> Button, rebuilt by `refresh` (tests and the flow find a control by its move).
var buttons: Dictionary = {}
var platter_slot: Control = null
## PCW1 view state: the cracked /root wedge REPAIR aims at (-1 = the lowest) and the doctrine pick chosen (-1 = none).
var repair_aim: int = -1
var doc_sel: int = -1
## The crew file open on the CREW frame (operative id; -1 = the first).
var picked_op: int = -1
## The weapon order's picks (the weapon sticker and the star stepper's value); "" = the waiting order's weapon, else the
## first orderable weapon.
## PNC1 (2.9): the ARCHIVE book parked at the foot of the screen.
var _archive_nb: ClosedNotebook = null
var order_key: String = ""
var order_st: int = 1
var order_star: SpinBox = null
## The WEAPON ORDER page shown (-1: the page of the picked weapon, set on the first draw).
var order_page: int = -1
## The stage (the screen inside its safe margin) and each part's slot on it (STAGE_RECTS name -> VBoxContainer).
var _body: Control = null
var _slots: Dictionary = {}
var _wires: HqCircuitWires = null
var _disk: Control = null
## root_rect: whether the page that stands is laid out, and where the wheel stood on the page before.
var _root_laid: bool = false
var _root_was := Rect2()
var _root_shown: bool = true
var _note: Label = null


## Call Down: the session this screen shows (read only).
func setup(session: BCampaignSession) -> void:
	gs = session
	note = ""
	note_refused = false
	refresh()


## Call Down: the flow applied `move`; `r` is the session's answer. The note says it in words, then the screen redraws.
func show_result(move: String, r: Dictionary) -> void:
	note_refused = not bool(r.get("ok", false))
	note = BHqWhy.text(r) if note_refused else BHqWhy.tr_fmt(TextDb.mark("Done: %s."), [_move_words(move)])
	refresh()


## Where /root stands on the screen (its disc, without the panels round it). Right at any moment: while a redrawn page is not laid out
## yet it is where the wheel stood before. Empty before the first page.
func root_rect() -> Rect2:
	return platter_slot.get_global_rect() if _root_laid and is_instance_valid(platter_slot) and platter_slot.is_inside_tree() else _root_was


## The die-cut edge of wedge `w` of /root on the screen; empty when there is no such wedge.
func wedge_outline(w: int) -> PackedVector2Array:
	var layer := _doctrine_layer()
	if layer == null or w < 0 or w >= layer.platter.wedge_count():
		return PackedVector2Array()
	var r := root_rect()
	return Transform2D(0.0, r.size / PLATTER_SIZE, 0.0, r.position) * RootDoctrineLayer.sector_of(layer.platter, PLATTER_SIZE, w)


## The middle of wedge `w` of /root on the screen: half way out, on its middle line.
func wedge_middle(w: int) -> Vector2:
	var r := root_rect()
	var layer := _doctrine_layer()
	if layer == null:
		return r.get_center()
	var out := (layer.platter.look.r_in + layer.platter.look.r_out) * 0.5 * r.size.x * 0.5
	return r.get_center() + Vector2.UP.rotated(deg_to_rad(layer.platter.wedge_deg(w))) * out


## /root once more as a plain picture that takes no press: the disc as it stands now with the stickers `doc` (wedge -> doctrine id) on it.
## The caller adds, places (`root_rect`) and frees it.
func root_picture(doc: Dictionary) -> Control:
	var out := Control.new()
	out.name = "RootPicture"
	out.size = PLATTER_SIZE
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put_platter(out)
	(out.get_child(0) as HqPlatter).mouse_filter = Control.MOUSE_FILTER_IGNORE
	_show_platter(out, gs.c.hq_hp, gs.c.hq_max, doc)
	return out


## Shows or hides the page's own wheel, also through a redraw. Hidden, it takes no press.
func root_visible(on: bool) -> void:
	_root_shown = on
	if is_instance_valid(platter_slot):
		platter_slot.visible = on


func _ready() -> void:
	theme = UiTheme.build(1.0)
	# B9a2: light lettering on the board gets a soft dark halo (ink on paper clears its shadow: BHqLook.text)
	theme.set_color(&"font_shadow_color", &"Label", Color(Palette.NET_BG_OUTER, TEXT_HALO_A))
	theme.set_constant(&"shadow_outline_size", &"Label", TEXT_HALO_PX)
	theme.set_constant(&"shadow_offset_x", &"Label", 0)
	theme.set_constant(&"shadow_offset_y", &"Label", 0)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if gs != null:
		refresh()


## Rebuilds every control from the session.
func refresh() -> void:
	_root_was = root_rect()
	_root_laid = false
	BView.clear(self)
	buttons.clear()
	if gs == null:
		return
	# critic UI r1: the map stays behind, dimmed and blurred; A8: the server room's dark over it, a vignette at the edges
	var scrim := GlassScrim.full_screen()
	scrim.dim_alpha = BHqLook.BACKDROP_DIM
	scrim.sync()
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(scrim)
	# HQ B5: the data volume our server stands in, the traces from the wheel's foot to the edges, the drifting motes
	add_child(_core_stage())
	_wires = HqCircuitWires.new()
	_wires.set_anchors_preset(Control.PRESET_FULL_RECT)
	_wires.cyan = BHqLook.cyan()
	add_child(_wires)
	add_child(_motes())
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, UiTheme.SAFE_MARGIN)
	add_child(m)
	_body = Control.new()
	_body.name = "Stage"
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(_body)
	_slots.clear()
	for nm in STAGE_RECTS:
		var slot := VBoxContainer.new()
		slot.name = "Slot_" + String(nm)
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_theme_constant_override("separation", 0)
		_slots[nm] = slot
	# back to front: the core, the title and the BUILD plates, the console, the terminals, the REPAIR card on top
	for nm in ["CORE", "WORKSHOP", "BUILD", "BUILD_R", "CREW", "SERVICES", "TITLE", "REPAIR"]:
		_body.add_child(_slots[nm])
	_build_root(_slots["CORE"])
	(_slots["TITLE"] as VBoxContainer).add_child(_title_tab())
	# HQ2 (designer 2026-11-29): no 'N of M sectors intact' line under the title tab
	_repair_card(_slots["REPAIR"])
	_build_partitions(_slots["BUILD"], _slots["BUILD_R"])
	_build_workshop(_slots["WORKSHOP"])
	_build_crew(_slots["CREW"])
	_build_services(_slots["SERVICES"])
	_archive_book()
	# A-198 / B9a2: nothing is disabled: no grade steps the side panels back
	_lift_small_grey(_body)
	# HQ1 (designer 2026-11-29): no line from REPAIR to a wedge (the NEXT -> REPAIR connector is gone)
	_body.resized.connect(_layout)
	_layout()
	if not BCampaignSession.WS_SCREENS.has(gs.c.screen):
		# critic UI r1: closed between raids: the panels fade under a CLOSED stamp (the rows still answer in words)
		_body.modulate.a = CLOSED_ALPHA
		var cc := CenterContainer.new()
		cc.set_anchors_preset(Control.PRESET_FULL_RECT)
		cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(cc)
		var st := RubberStamp.new(tr("CLOSED  //  BETWEEN RAIDS"), Palette.CELL_PINK, UiTheme.DISPLAY, CLOSED_TILT)
		st.name = "ClosedStamp"
		cc.add_child(st)
	_doctrine_pick(self)  # PCW1: the open milestone pick floats over the workshop (a decision waiting)
	_wheel2_pickers()
	_build_toast()


## Leaves the HQ (ESC; the HUD bar's MENU [ESC] is the drawn control).
func back() -> void:
	closed.emit()


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	match k.keycode:
		KEY_ESCAPE: back()
		KEY_T: tab_requested.emit(BWorkshopScreen.TAB_DOSSIER)
		PAGE_PREV_KEY: _turn_page(-1)
		PAGE_NEXT_KEY: _turn_page(1)
		_: return
	accept_event()


# ------------------------------------------------------------------ the look kit (frames, plates, stickers, pills)


## A vertical scroll that takes the frame's spare height, with a thin cyan rail (never the stock bar).
func _scroll() -> ScrollContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var bar: VScrollBar = sc.get_v_scroll_bar()
	var rail := StyleBoxFlat.new()
	rail.bg_color = Color(Palette.TEXT_LO, RAIL_ALPHA)
	rail.content_margin_left = SCROLL_W
	bar.add_theme_stylebox_override("scroll", rail)
	for k in ["grabber", "grabber_highlight", "grabber_pressed"]:
		var g := StyleBoxFlat.new()
		g.bg_color = Palette.TEXT_LO
		bar.add_theme_stylebox_override(k, g)
	return sc



## HQ B5: the data volume (floor and ceiling grid converging on the core, the horizon fog, the core's light, the vignette).
func _core_stage() -> ColorRect:
	var r := ColorRect.new()
	r.name = "CoreStage"
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = CORE_STAGE
	mat.set_shader_parameter("col_void", Palette.INK)
	mat.set_shader_parameter("col_deep", Palette.NET_BG_INNER)
	mat.set_shader_parameter("col_grid", BHqLook.cyan())
	mat.set_shader_parameter("col_core", BHqLook.cyan())
	mat.set_shader_parameter("col_cell", PRIMARY)
	r.material = mat
	r.resized.connect(func() -> void: mat.set_shader_parameter("px_size", r.size))
	return r


## HQ B5: data motes drifting up through the volume (a fixed seed: the same drift every time).
func _motes() -> GPUParticles2D:
	var g := GPUParticles2D.new()
	g.name = "Motes"
	g.amount = MOTES
	g.lifetime = MOTE_LIFE
	g.preprocess = MOTE_LIFE
	g.use_fixed_seed = true
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.direction = Vector3(0.0, -1.0, 0.0)
	pm.spread = 12.0
	pm.gravity = Vector3.ZERO
	pm.initial_velocity_min = MOTE_RISE * 0.6
	pm.initial_velocity_max = MOTE_RISE
	pm.scale_min = MOTE_PX * 0.5
	pm.scale_max = MOTE_PX
	var ramp := Gradient.new()
	ramp.set_color(0, Color(BHqLook.cyan(), 0.0))
	ramp.add_point(0.25, Color(BHqLook.cyan(), MOTE_A))
	ramp.set_color(ramp.get_point_count() - 1, Color(BHqLook.cyan(), 0.0))
	var rt := GradientTexture1D.new()
	rt.gradient = ramp
	pm.color_ramp = rt
	g.process_material = pm
	return g


## Places every slot on the stage (STAGE_RECTS), points each terminal's tilt at the core, and redraws the traces, the
## grade and the NEXT -> REPAIR connector.
func _layout() -> void:
	if _body == null or _body.size.x <= 0.0:
		return
	var sz: Vector2 = _body.size
	for nm in _slots:
		var r: Rect2 = STAGE_RECTS[nm]
		var slot: VBoxContainer = _slots[nm]
		slot.position = (r.position * sz).floor()
		slot.size = (r.size * sz).floor()
	_stack_right(sz)
	var core_r: Rect2 = STAGE_RECTS["CORE"]
	var vp: Vector2 = (core_r.position + core_r.size * 0.5) * sz
	for nm in TILTS:
		var slot: VBoxContainer = _slots[nm]
		for f in slot.get_children():
			if f is HqTiltFrame:
				(f as HqTiltFrame).set_vp(vp.y - slot.position.y - (f as Control).position.y)
	_place_motes(vp, sz)
	_place_archive()
	if _wires != null and _disk != null:
		var k: float = _disk.scale.x
		var to_w: Transform2D = _wires.get_global_transform().affine_inverse() * _body.get_global_transform()
		# A-197: a trunk to every panel's terminal, each along a lane through the gaps between the panels (left to right
		# round the rim: CREW, WORKSHOP, then the right stack REPAIR, BUILD, DEPOT, CITY SERVICES)
		var rr: Dictionary = {}
		for nm in ["BUILD", "BUILD_R", "WORKSHOP", "CREW", "SERVICES", "REPAIR"]:
			rr[nm] = Rect2((_slots[nm] as Control).position, (_slots[nm] as Control).size)
		var ws: Rect2 = rr["WORKSHOP"]
		var crew_lane: float = (rr["BUILD"] as Rect2).position.y - PLUG_LANE_LIFT
		var far_l: float = 1.0 - HqTiltFrame.SQUEEZE
		var core_px: float = PLATTER_SIZE.x * 0.5 * k
		# PNC1 (2.9): the right side is a stack (REPAIR, BUILD, DEPOT, CITY SERVICES): each plugs in at its near edge, level with its middle
		var plugs: Array = [
			_plug_at(to_w, Vector2((rr["CREW"] as Rect2).position.x + (rr["CREW"] as Rect2).size.x * far_l, crew_lane), Vector2.RIGHT, crew_lane, NAN, "CREW"),
			_plug_at(to_w, Vector2(ws.get_center().x, ws.position.y), Vector2.UP, ws.position.y - HqCircuitWires.PLUG.y, ws.get_center().x, "WORKSHOP"),
		]
		for nm in ["REPAIR", "BUILD", "BUILD_R", "SERVICES"]:
			var pr: Rect2 = rr[nm]
			var lane: float = pr.get_center().y
			plugs.append(_plug_at(to_w, Vector2(pr.position.x + pr.size.x * HqTiltFrame.SQUEEZE, lane), Vector2.LEFT, lane, NAN, nm))
		# HQ1: the panels' rects, in the wire layer's coordinates, are what the routed trunks go round
		var obst: Array[Rect2] = []
		for nm in ["BUILD", "BUILD_R", "WORKSHOP", "CREW", "SERVICES", "REPAIR"]:
			var rc: Rect2 = rr[nm]
			obst.append(Rect2(to_w * rc.position, rc.size * to_w.get_scale()))
		_wires.set_core(to_w * vp, core_px, plugs, obst)
		# the board in each panel is brightest where its wire enters
		var ins: Dictionary = {}
		for pl in plugs:
			var nm: String = String(pl[6])
			# an Array (a packed array is a value: appending to the dictionary's copy would be lost)
			if not ins.has(nm):
				ins[nm] = []
			(ins[nm] as Array).append(_wires.get_global_transform() * (pl[0] as Vector2))
		for nm in ins:
			var f: HqTiltFrame = _frame_of(nm)
			if f != null:
				var loc := PackedVector2Array()
				for g in ins[nm]:
					loc.append(f.get_global_transform().affine_inverse() * g)
				f.set_entries(loc)
				f.refresh_mask.call_deferred()


## HQ4: the right-hand stack one under the other, each as tall as its content needs, STACK_GAP between (more when height is spare).
## Nothing overlaps: the bands were fractions of the stage that the contents outgrew, and the frames drew over each other.
func _stack_right(sz: Vector2) -> void:
	var hs: Array[float] = []
	var total: float = 0.0
	for nm in STACK:
		var h: float = ceilf((_slots[nm] as Control).get_combined_minimum_size().y)
		h += REPAIR_PRICE_ROOM if nm == "REPAIR" else 0.0
		hs.append(h)
		total += h
	var gap: float = clampf((sz.y - total) / float(STACK.size() - 1), STACK_GAP, STACK_GAP_MAX)
	var y: float = 0.0
	for i in STACK.size():
		var slot: Control = _slots[STACK[i]]
		slot.position.y = floorf(y)
		slot.size.y = hs[i]
		y += hs[i] + gap


## One trunk's plug for the wire layer: where it sits, its normal, its lane's height and its drop column (stage
## coordinates in, the wire layer's out; NAN: no drop column / the stub's height), its panel's colour, the rim angle
## (NAN: its place round the rim) and the panel's name.
func _plug_at(to_w: Transform2D, at: Vector2, nrm: Vector2, lane: float, col: float, panel: String, rim_a: float = NAN) -> Array:
	var p: Vector2 = to_w * at
	var l: float = NAN if is_nan(lane) else (to_w * Vector2(at.x, lane)).y
	var c: float = NAN if is_nan(col) else (to_w * Vector2(col, at.y)).x
	return [p, nrm, l, c, panel_colour(panel), rim_a, panel]


## B9a2: panel `nm`'s colour (the city cyan through the skin).
static func panel_colour(nm: String) -> Color:
	return PANEL_COLOURS.get(nm, BHqLook.cyan())


## A-197 (B7): the title banner's colour (the city cyan through the skin).
static func banner_colour() -> Color:
	return BHqLook.cyan()


## The HqTiltFrame of panel `nm` (null when it is not built).
func _frame_of(nm: String) -> HqTiltFrame:
	var slot: Control = _slots.get(nm)
	if slot == null:
		return null
	for f in slot.get_children():
		if f is HqTiltFrame:
			return f
	return null


## B9a2: small grey lettering about 12 % larger and a little brighter (every label drawn in TEXT_MID under `n`; a
## pill's price only brightens, its size is the pill's).
func _lift_small_grey(n: Node) -> void:
	for c in n.get_children():
		var l := c as Label
		if l != null and l.has_theme_color_override(&"font_color") and l.get_theme_color(&"font_color") == Palette.TEXT_MID:
			l.add_theme_color_override(&"font_color", small_grey())
			if l.name != &"Price":
				l.add_theme_font_size_override(&"font_size", roundi(l.get_theme_font_size(&"font_size") * SMALL_GREY_GROW))
		_lift_small_grey(c)


## B9a2's small grey (TEXT_MID lifted toward TEXT_HI).
static func small_grey() -> Color:
	return Palette.TEXT_MID.lerp(Palette.TEXT_HI, SMALL_GREY_LIFT)


func _place_motes(vp: Vector2, sz: Vector2) -> void:
	var g: GPUParticles2D = find_child("Motes", false, false) as GPUParticles2D
	if g == null:
		return
	var pm := g.process_material as ParticleProcessMaterial
	g.position = _body.position + Vector2(vp.x, sz.y)
	pm.emission_box_extents = Vector3(sz.x * 0.5, sz.y * 0.25, 0.0)
	g.visibility_rect = Rect2(-sz.x * 0.5, -sz.y * 1.2, sz.x, sz.y * 1.4)


## A slate panel (HQ round 5, A8's material: the cell's side is painted, never glass): its drop shadow, the cut corners,
## a bevel (light along the head, dark along the foot) and a dark edge; the hero (/ROOT) alone takes the accent's edge and
## glow. Its plate (`word` on `plate`: a die-cut sticker, masking tape, or the hero's pink tab) and the caption `sub` head
## it. `rank` "hero" / "a" / "b" (only the hero is lit). Returns its content box.
func _frame(col: VBoxContainer, nm: String, word: String, plate: Color, sub: String, accent: Color, rank: String,
		expand: bool = false) -> VBoxContainer:
	if TILTS.has(nm):
		return _terminal(col, nm, word, plate, sub)
	var panel := PanelContainer.new()
	panel.name = "Panel_" + nm
	# B5: a part fills its slot on the stage
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var hero: bool = rank == "hero"
	var sb := StyleBoxFlat.new()
	sb.bg_color = SLATE
	sb.border_color = accent if hero else SLATE_EDGE
	sb.set_border_width_all(EDGE_HERO if hero else EDGE_B)
	sb.corner_radius_top_left = PANEL_CUT
	sb.corner_radius_bottom_right = PANEL_CUT
	sb.corner_detail = 1
	sb.shadow_color = Color(Palette.INK, PANEL_SHADOW_A)
	sb.shadow_size = PANEL_SHADOW
	sb.shadow_offset = PANEL_DROP
	sb.set_content_margin_all(PANEL_PAD)
	panel.add_theme_stylebox_override("panel", sb)
	panel.draw.connect(func() -> void:
		var r := Rect2(Vector2.ZERO, panel.size)
		if hero:
			for i in GLOW_STEPS:
				var t: float = float(i + 1) / float(GLOW_STEPS)
				var ring: PackedVector2Array = _cut_outline(r.grow(GLOW_HERO * t), PANEL_CUT + GLOW_HERO * t * 0.4)
				ring.append(ring[0])
				panel.draw_polyline(ring, Color(accent, GLOW_ALPHA * (1.0 - t) * (1.0 - t)), GLOW_HERO / float(GLOW_STEPS) + 1.0, true)
		_bevel(panel, r.grow(-float(sb.border_width_top)), PANEL_CUT))
	col.add_child(panel)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", UiTheme.SP_XS)
	panel.add_child(pv)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", UiTheme.SP_S)
	pv.add_child(head)
	head.add_child(_plate(word, plate, sub))
	if sub != "" and plate != banner_colour():
		var s := BHqLook.text(sub, Palette.body(), UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_MID)
		s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		head.add_child(s)
	return pv


## HQ B5: a holo-terminal (HqTiltFrame: the tilted glass frame, flat content) filling its slot, headed by its plate and
## caption like a slate panel. Returns its content box.
func _terminal(col: VBoxContainer, nm: String, word: String, plate: Color, sub: String) -> VBoxContainer:
	# A-197 (B7): CITY SERVICES sits in the net's navy glass (the city's side); B9a2: every frame in its panel's colour
	var svc: bool = nm == "SERVICES"
	var pc: Color = panel_colour(nm)
	var panel := HqTiltFrame.new(TILTS[nm], Palette.NET_BG_INNER if svc else Palette.HQ_SLATE, pc, pc)
	panel.name = "Panel_" + nm
	# A-202: its board is the concept's router, seeded by the panel's id
	panel.set_board(nm)
	if nm == "REPAIR":
		panel.glow_k = REPAIR_GLOW
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(panel)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", UiTheme.SP_XS)
	panel.add_child(pv)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", UiTheme.SP_S)
	pv.add_child(head)
	head.add_child(_plate(word, plate, sub))
	if sub != "" and plate != banner_colour():
		var s := BHqLook.text(sub, Palette.body(), UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_MID)
		s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		head.add_child(s)
	return pv


## The cut-corner outline of `r` (the top-left and bottom-right corners cut by `k`), clockwise from the top edge.
func _cut_outline(r: Rect2, k: float) -> PackedVector2Array:
	return PackedVector2Array([r.position + Vector2(k, 0.0), Vector2(r.end.x, r.position.y), r.end - Vector2(0.0, k),
		r.end - Vector2(k, 0.0), Vector2(r.position.x, r.end.y), r.position + Vector2(0.0, k)])


## A bevel inside `r` on `c`: a light line along the head, a dark one along the foot (`k`: the cut corners to skip).
func _bevel(c: CanvasItem, r: Rect2, k: float = 0.0) -> void:
	c.draw_line(r.position + Vector2(k, 0.5), Vector2(r.end.x - 1.0, r.position.y + 0.5), Color(Palette.TEXT_HI, BEVEL_LIGHT_A), 1.0)
	c.draw_line(Vector2(r.position.x + 1.0, r.end.y - 1.0), Vector2(r.end.x - k, r.end.y - 1.0), Color(Palette.INK, BEVEL_DARK_A), 2.0)


## A row slab (a service, the slot buy, a crew-file row): a raised slate face with a dark foot and a small drop; `hot`
## lifts it (hover). The head's light line is drawn by `_bevel_on`.
func _slab(hot: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = SLATE.lightened(SLAB_LIFT + (SLAB_HOT if hot else 0.0))
	sb.border_color = Color(Palette.INK, BEVEL_DARK_A)
	sb.border_width_bottom = 2
	sb.border_width_right = 1
	sb.set_corner_radius_all(3)
	sb.shadow_color = Color(Palette.INK, PANEL_SHADOW_A * 0.5)
	sb.shadow_size = 2
	sb.shadow_offset = Vector2(0, 2)
	return sb


## A CITY SERVICES row (B9a2: no sub-panels, the panel's board is the row's only ground; on hover a faint cyan
## keyline).
func _svc_slab(hot: bool) -> StyleBox:
	if not hot:
		return StyleBoxEmpty.new()
	var sb := StyleBoxFlat.new()
	sb.draw_center = false
	sb.border_color = Color(BHqLook.cyan(), SVC_EDGE_A)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	return sb


## Gives a slab-styled control the bevel's light line along its head.
func _bevel_on(c: Control) -> void:
	c.draw.connect(func() -> void:
		c.draw_line(Vector2(3.0, 0.5), Vector2(c.size.x - 3.0, 0.5), Color(Palette.TEXT_HI, BEVEL_LIGHT_A * 1.5), 1.0))


## A recess (rack bays): a dark sunk fill, a faint light lip along its foot.
func _well() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(Palette.INK, WELL_A)
	sb.border_color = Color(Palette.TEXT_HI, BEVEL_LIGHT_A)
	sb.border_width_bottom = 1
	sb.set_corner_radius_all(3)
	sb.set_content_margin_all(UiTheme.SP_XS)
	return sb


## A frame's plate. Yellow: a die-cut header sticker (white edge, ink keyline, the word in ink), tilted a little, with a
## drop. Manila: a strip of masking tape. The hero's pink: a flat tab chamfered at its right foot. A tilted plate sits in
## a plain holder (a container would undo the tilt).
func _plate(word: String, fill: Color, sub: String = "") -> Control:
	if fill == banner_colour():
		return _banner(word, sub)
	var lbl := BHqLook.text(word.to_upper(), Palette.display(), UiTheme.font_px(UiTheme.LABEL), Palette.INK)
	if fill == PRIMARY:
		var tab := PanelContainer.new()
		tab.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := StyleBoxFlat.new()
		sb.bg_color = fill
		sb.corner_radius_bottom_right = PLATE_CUT
		sb.corner_radius_top_left = PLATE_CUT / 2
		sb.corner_detail = 1
		sb.content_margin_left = UiTheme.SP_S
		sb.content_margin_right = UiTheme.SP_M
		tab.add_theme_stylebox_override("panel", sb)
		tab.add_child(lbl)
		return tab
	var outer := PanelContainer.new()
	outer.name = "Plate"
	outer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tilt: float = TAPE_TILT
	if fill == PLATE_YELLOW:
		tilt = PLATE_TILT
		var die := StyleBoxFlat.new()
		die.bg_color = Palette.STICKER_DIE_CUT
		die.set_corner_radius_all(PLATE_CORNER + PLATE_DIE)
		die.set_content_margin_all(PLATE_DIE)
		die.shadow_color = Color(Palette.INK, STICKER_DROP_A)
		die.shadow_size = 3
		die.shadow_offset = STICKER_DROP
		outer.add_theme_stylebox_override("panel", die)
		var tag := PanelContainer.new()
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := StyleBoxFlat.new()
		sb.bg_color = fill
		sb.border_color = Palette.INK
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(PLATE_CORNER)
		sb.content_margin_left = UiTheme.SP_S
		sb.content_margin_right = UiTheme.SP_S
		tag.add_theme_stylebox_override("panel", sb)
		tag.add_child(lbl)
		outer.add_child(tag)
	else:
		var tape := StyleBoxFlat.new()
		tape.bg_color = Color(fill, TAPE_ALPHA)
		tape.content_margin_left = UiTheme.SP_M
		tape.content_margin_right = UiTheme.SP_M
		tape.shadow_color = Color(Palette.INK, STICKER_DROP_A * 0.6)
		tape.shadow_size = 2
		tape.shadow_offset = STICKER_DROP * 0.5
		outer.add_theme_stylebox_override("panel", tape)
		outer.add_child(lbl)
	var holder := Control.new()
	holder.name = "PlateHolder"
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	holder.add_child(outer)
	var fit := func() -> void:
		var ms: Vector2 = outer.get_combined_minimum_size()
		holder.custom_minimum_size = ms + Vector2(0.0, PLATE_DIE)
		outer.size = ms
		outer.pivot_offset = ms * 0.5
	outer.minimum_size_changed.connect(fit)
	fit.call()
	outer.rotation_degrees = tilt
	return holder


## A-197 (B7): a cyan title banner: a slanted strip with the word in dark display type and its caption beside it.
func _banner(word: String, sub: String) -> Control:
	var p := PanelContainer.new()
	p.name = "Banner"
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxEmpty.new()
	sb.content_margin_left = UiTheme.SP_S
	sb.content_margin_right = UiTheme.SP_S + BANNER_SLANT
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	p.add_theme_stylebox_override("panel", sb)
	p.draw.connect(func() -> void:
		var w: float = p.size.x
		var h: float = p.size.y
		p.draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w, 0.0), Vector2(w - BANNER_SLANT, h), Vector2(0.0, h)]), banner_colour())
		p.draw_line(Vector2(0.0, h - 1.0), Vector2(w - BANNER_SLANT, h - 1.0), Color(Palette.INK, BEVEL_DARK_A), 1.0))
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", UiTheme.SP_S)
	p.add_child(h)
	h.add_child(BHqLook.text(word.to_upper(), Palette.display(), UiTheme.font_px(UiTheme.LABEL), Palette.INK))
	if sub != "":
		var s := BHqLook.text(sub, Palette.body(), UiTheme.font_px(UiTheme.BODY), Palette.INK)
		s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(s)
	return p


## A flat button that draws nothing of its own (its children are the look); `move` emits on press.
func _bare(move: String, words: String, size: Vector2) -> Button:
	var b := Button.new()
	b.text = ""
	b.custom_minimum_size = size
	UiTip.note(b, words)
	b.set_meta("words", words)
	b.focus_mode = Control.FOCUS_NONE
	var none := StyleBoxEmpty.new()
	for k in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		b.add_theme_stylebox_override(k, none)
	var f := StyleBoxFlat.new()
	f.draw_center = false
	f.border_color = PICKED
	f.set_border_width_all(2)
	f.set_corner_radius_all(STICKER_CORNER)
	b.add_theme_stylebox_override("focus", f)
	if move != "":
		b.pressed.connect(func() -> void: intent.emit(move))
		buttons[move] = b
	return b


## A die-cut sticker (white edge, keyline, the bevelled field in `tint`) with a pictogram, `size`; `foil` swaps the edge
## for the gold MAX foil, `picked` is the lift (the caller's scale and tilt): no keyline, no glow (KVG4).
func _sticker(size: Vector2, tint: Color, icon: Control, foil: bool = false, picked: bool = false) -> Control:
	var c := Control.new()
	c.custom_minimum_size = size
	c.size = size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		var r := Rect2(Vector2.ZERO, c.size)
		# hq_ig5 (alt_A8's recipe): a drop shadow lifts it off the glass
		var sh := StyleBoxFlat.new()
		sh.bg_color = Color(Palette.INK, STICKER_DROP_A)
		sh.set_corner_radius_all(STICKER_CORNER)
		c.draw_style_box(sh, Rect2(r.position + STICKER_DROP, r.size))
		var e := StyleBoxFlat.new()
		e.bg_color = MAX_FOIL if foil else Palette.STICKER_DIE_CUT
		e.set_corner_radius_all(STICKER_CORNER)
		c.draw_style_box(e, r)
		if foil:
			# the MAX foil's diagonal stripes (the keyline and face cover the inside)
			var edge := PackedVector2Array([Vector2.ZERO, Vector2(r.size.x, 0.0), r.size, Vector2(0.0, r.size.y)])
			var fx: float = -r.size.y
			while fx < r.size.x:
				var stripe := PackedVector2Array([Vector2(fx, r.size.y), Vector2(fx + r.size.y, 0.0), Vector2(fx + r.size.y + 1.5, 0.0),
					Vector2(fx + 1.5, r.size.y)])
				for poly in Geometry2D.intersect_polygons(stripe, edge):
					c.draw_colored_polygon(poly, Color(Palette.PAPER, FOIL_A))
				fx += FOIL_PITCH
		var k := StyleBoxFlat.new()
		k.bg_color = Palette.INK
		k.set_corner_radius_all(STICKER_CORNER - 1)
		c.draw_style_box(k, r.grow(-DIE_PX))
		# the bevel: the field's rim dark at the foot, light at the head and left, the face inset inside it
		var fr: Rect2 = r.grow(-DIE_PX - 1.0)
		var bv := StyleBoxFlat.new()
		bv.bg_color = tint.darkened(BEVEL_DARK)
		bv.border_color = tint.lightened(BEVEL_LIGHT)
		bv.border_width_top = int(BEVEL_PX)
		bv.border_width_left = int(BEVEL_PX) - 1
		bv.set_corner_radius_all(STICKER_CORNER - 2)
		c.draw_style_box(bv, fr)
		var face := Rect2(fr.position + Vector2(BEVEL_PX - 1.0, BEVEL_PX), fr.size - Vector2(BEVEL_PX * 2.0 - 1.0, BEVEL_PX * 2.0))
		var fld := StyleBoxFlat.new()
		fld.bg_color = tint
		fld.set_corner_radius_all(maxi(1, STICKER_CORNER - 3))
		c.draw_style_box(fld, face)
		# the face's foot in shade, its head a touch lighter (gloss)
		c.draw_rect(Rect2(face.position + Vector2(0.0, face.size.y * 0.62), Vector2(face.size.x, face.size.y * 0.38)), Color(Palette.INK, 0.18))
		c.draw_rect(Rect2(face.position + Vector2(1.0, 1.0), Vector2(face.size.x - 2.0, face.size.y * 0.4)), Color(Palette.PAPER, GLOSS_A))
		# the sheen band: one diagonal light stripe across the face, clipped to it
		var sw: float = face.size.x * SHEEN_W
		var x0: float = face.position.x + face.size.x * 0.55
		var lean: float = face.size.y * 0.6
		var band := PackedVector2Array([Vector2(x0, face.position.y), Vector2(x0 + sw, face.position.y),
			Vector2(x0 + sw - lean, face.end.y), Vector2(x0 - lean, face.end.y)])
		var box := PackedVector2Array([face.position, Vector2(face.end.x, face.position.y), face.end, Vector2(face.position.x, face.end.y)])
		for poly in Geometry2D.intersect_polygons(band, box):
			c.draw_colored_polygon(poly, Color(Palette.PAPER, SHEEN_A))
		# the rim light along the face's head
		c.draw_line(face.position + Vector2(STICKER_CORNER - 3.0, 0.5), Vector2(face.end.x - STICKER_CORNER + 3.0, face.position.y + 0.5),
			Color(tint.lightened(0.6), RIM_A), 1.0, true))
	if icon != null:
		icon.position = (size - icon.custom_minimum_size) * 0.5
		c.add_child(icon)
	return c


## A small chip (MAX, PICKED, SELECTED, AT HQ) in ink on `fill`.
func _chip(word: String, fill: Color, px: int = UiTheme.CAPTION) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = Palette.INK
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	p.add_theme_stylebox_override("panel", sb)
	p.add_child(BHqLook.text(word, Palette.display(), UiTheme.font_px(px), Palette.INK))
	return p


## The price pill of a buy: `hot` (the screen's primary: lime fill, ink keyline, "BUY N cr"), secondary (lime outline,
## "BUY N cr"), locked (credits short: a lock and "Need N Credits", the price never the shortfall), or the rules' other
## answer (`done_word`, e.g. READY, or a muted reason). The label is named "Price".
func _pill(cost: int, why: Dictionary, hot: bool, done_word: String = "") -> PanelContainer:
	var p := PanelContainer.new()
	p.name = "Pill"
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_horizontal = Control.SIZE_SHRINK_END
	p.custom_minimum_size.y = PILL_H
	var short: bool = why.has("need")
	var other: bool = not why.is_empty() and not short
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(PILL_CORNER)
	sb.content_margin_left = UiTheme.SP_S
	sb.content_margin_right = UiTheme.SP_S
	sb.set_border_width_all(2)
	var ink: Color = PICKED
	if why.is_empty():
		# B9a2's one buy rule: every buy the cell can make is outlined with a lime price (never filled); REPAIR's (`hot`)
		# a touch bolder, with a soft lime glow
		sb.bg_color = Color(Palette.INK, BUY_FILL_A)
		sb.border_color = PICKED
		sb.set_border_width_all(BUY_RIM_HOT if hot else BUY_RIM)
		if hot:
			sb.shadow_color = Color(PICKED, GLOW_ALPHA)
			sb.shadow_size = GLOW_A
		ink = PICKED
	elif other and done_word != "":
		sb.bg_color = Color(Palette.TEXT_HI, BEVEL_LIGHT_A * 0.6)
		sb.border_color = Color(Palette.TEXT_MID, SECONDARY_EDGE_ALPHA)
		sb.set_border_width_all(1)
		ink = Palette.TEXT_HI
	elif short:
		# B9a2: a buy the cell can't pay yet is desaturated, with a lock (never filled)
		sb.bg_color = Color(Palette.INK, BUY_FILL_A * 0.5)
		sb.border_color = Color(Palette.TEXT_LO, SECONDARY_EDGE_ALPHA)
		sb.set_border_width_all(1)
		ink = Palette.TEXT_MID
	else:
		sb.bg_color = Color(Palette.INK, 0.4)
		sb.border_color = Color(Palette.TEXT_MID, ROW_EDGE_ALPHA)
		ink = REFUSED
	p.add_theme_stylebox_override("panel", sb)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", UiTheme.SP_XS)
	p.add_child(h)
	if short:
		h.add_child(_stat_icon(StatIcon.LOCK, UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_LO))
	elif other and done_word != "":
		h.add_child(_stat_icon(StatIcon.CHECK, UiTheme.font_px(UiTheme.CAPTION), ink))
	var t: String = str(cost)  # PTC1 RW13: the price is the number alone, circled in grease pen (`_pen_price`)
	if short:
		t = BWorkshopScreen.needs_words(int(why["need"]))
	elif other and done_word != "":  # CO2-b1: a refusal is the row's hover (tooltip), never a chip beside the status it repeats
		t = done_word
	var l := BHqLook.text(t, Palette.display(), UiTheme.font_px(UiTheme.LABEL if hot else UiTheme.BODY), ink)
	l.name = "Price"
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(l)
	if why.is_empty():
		_pen_price(p, l, cost)
	return p


## PTC1 RW13: a price is never printed on a pill: the number is circled in grease pen over the pill (BCostPen), the pill's own
## label keeping the number (invisible) so the row's layout and its readers still find it, the pill plate gone.
func _pen_price(pill: PanelContainer, lab: Label, cost: int) -> void:
	lab.text = str(cost)
	lab.add_theme_color_override("font_color", Color(Palette.CLEAR, 0.0))
	var sb := StyleBoxEmpty.new()
	sb.content_margin_left = UiTheme.SP_S
	sb.content_margin_right = UiTheme.SP_S
	pill.add_theme_stylebox_override("panel", sb)
	pill.custom_minimum_size.x = maxf(pill.custom_minimum_size.x, float(PILL_H) * PEN_PILL_W_K)
	var lay := func() -> void:
		BCostPen.attach(pill, BCostPen.credit_text(int(lab.text)), pill.size * 0.5, maxf(float(PILL_H) * PEN_LOOP_K, lab.size.x * 0.5 + PEN_LOOP_PAD), GreasePencilMark.Ink.CREDIT)  # PTK2 CR1: red "$" price
	if not pill.resized.is_connected(lay):
		pill.resized.connect(lay)
	lay.call()


## A refused control's look: the lettering greys (it stays pressable: the rules answer in words).
func _grey_if(b: Button, why: Dictionary) -> void:
	if not why.is_empty():
		b.add_theme_color_override("font_color", REFUSED)


## A kit stat icon (StatIcon) as a control, `px` square.
func _stat_icon(kind: StringName, px: float, col: Color) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(px, px)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void: StatIcon.draw(c, c.size * 0.5, px * 0.42, kind, col))
	return c


## `total` drawn stars, the first `lit` lit (lime), the rest dim.
func _stars(lit: int, total: int, px: float = STAR_PX) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.custom_minimum_size = Vector2(total * (px + STAR_GAP), px)
	c.draw.connect(func() -> void:
		for i in total:
			var at := Vector2(i * (px + STAR_GAP) + px * 0.5, px * 0.5)
			var pts := PackedVector2Array()
			for j in BHqLook.STAR_POINTS * 2:
				var r: float = px * 0.5 * (1.0 if j % 2 == 0 else STAR_INNER)
				pts.append(at + Vector2.from_angle(-PI * 0.5 + PI * j / BHqLook.STAR_POINTS) * r)
			c.draw_colored_polygon(pts, MAX_FOIL if i < lit else Color(Palette.TEXT_LO, 0.6)))
	return c


## A sticker's name under it, `w` px wide: centred on one line, shrunk (not under NAME_MIN_SCALE) to fit. Never
## trimmed, never wrapped.
func _tile_name(t: String, w: float, col: Color) -> Label:
	var l := BHqLook.text(t, Palette.display(), UiTheme.font_px(UiTheme.CAPTION), col, true)
	l.name = "Title"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fit_name(l, w)
	# hq_ig5: the tile grows with its grid; the name refits to the room it is given (never below the start width)
	l.resized.connect(func() -> void: _fit_name(l, maxf(w, l.size.x)))
	return l


## B5: a weapon's name in the narrow terminal: at most two lines, broken between words, each word fitted to the width
## (never trimmed, never under NAME_MIN_SCALE). Named "Title2".
## A-197: a weapon's one-line tile word: the whole name when it fits the tile at the floor size, else its longest word
## that fits and no other weapon on the page shares (the noun on a tie), else the content's abbr; the full name is the
## tile's tooltip and stands on the detail plate.
func tile_word(k: String, page: Array) -> String:
	var full: String = _weapon_name(k).to_upper()
	var font: Font = Palette.display()
	var px: int = maxi(1, roundi(UiTheme.font_px(ORDER_NAME_STEP) * ORDER_NAME_MIN_SCALE))
	var room: float = WEAPON_TILE.x + UiTheme.SP_XS
	var fits := func(t: String) -> bool: return font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= room
	if fits.call(full):
		return full
	var words: Array = Array(full.split(" ", false))
	words.reverse()
	var best: String = ""
	for wd in words:
		var shared: bool = false
		for o in page:
			if String(o) != k and _weapon_name(String(o)).to_upper().split(" ", false).has(wd):
				shared = true
		if not shared and fits.call(wd) and String(wd).length() > best.length():
			best = wd
	if best != "":
		return best
	var w: BWeaponData = gs.RK.weapons.get(k)
	return TextDb.t(w, "abbr").to_upper() if w != null and w.abbr != "" else String(words[0])


func _tile_name2(t: String, w: float, col: Color) -> Label:
	var l := BHqLook.text(t, Palette.display(), UiTheme.font_px(ORDER_NAME_STEP), col, true)
	l.name = "Title2"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# A-197: one line (the tile word is a single word)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.max_lines_visible = 1
	l.custom_minimum_size.x = w
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var font: Font = Palette.display()
	var px: int = UiTheme.font_px(ORDER_NAME_STEP)
	# B7 judge: a weapon name never under 19 px of the 1080 frame (a long word stands a little past its tile)
	var low: int = maxi(1, roundi(UiTheme.font_px(ORDER_NAME_STEP) * ORDER_NAME_MIN_SCALE))
	var widest: float = 0.0
	for word in t.split(" ", false):
		widest = maxf(widest, font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x / float(px))
	while px > low and widest * float(px) > w:
		px -= 1
	l.add_theme_font_size_override(&"font_size", px)
	return l


## Sizes a tile's name: CAPTION, stepped down (to NAME_MIN_SCALE, the condensed step) until it sits on one line. Never
## wraps (round 5); at the floor a name that still does not fit widens its tile rather than wrap or clip.
func _fit_name(l: Label, w: float) -> void:
	var font: Font = Palette.display()
	var top: int = UiTheme.font_px(UiTheme.CAPTION)
	var low: int = maxi(1, int(top * NAME_MIN_SCALE))
	var px: int = top
	while px > low and font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > w:
		px -= 1
	if l.get_theme_font_size(&"font_size") != px:
		l.add_theme_font_size_override(&"font_size", px)
	l.max_lines_visible = 1


func _centred(t: String, font: Font, px: int, col: Color) -> Label:
	var l := BHqLook.text(t, font, px, col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return l


# ------------------------------------------------------------------ head

## The answer in words (`note`) as a toast at the bottom centre over the panels (it takes no layout room); none while
## there is nothing to say.
func _build_toast() -> void:
	_note = null
	if note == "":
		return
	_note = BHqLook.text(note, Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), Palette.HEAT_FLAGGED if note_refused else Palette.CELL_ACID, true)
	_note.name = "Note"
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var p := PanelContainer.new()
	p.name = "Toast"
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := BHqLook.box(Color(Palette.INK, 0.85), Palette.HEAT_FLAGGED if note_refused else Palette.CELL_ACID, 1.0, 4)
	sb.set_content_margin_all(UiTheme.SP_S)
	p.add_theme_stylebox_override("panel", sb)
	p.add_child(_note)
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, TOAST_MARGIN)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(p)


## The screen's title as a small cut-corner tab (ink, cyan keyline) leading the /ROOT frame's head; its line is the
## tooltip (between raids: why the workshop is closed).
func _title_tab() -> PanelContainer:
	var tab := PanelContainer.new()
	tab.name = "TitleTab"
	var sb := StyleBoxFlat.new()
	sb.bg_color = Palette.INK
	sb.border_color = SLATE_EDGE
	sb.set_border_width_all(1)
	sb.corner_radius_top_left = TITLE_TAB_CUT
	sb.corner_radius_bottom_right = TITLE_TAB_CUT
	sb.corner_detail = 1
	sb.content_margin_left = UiTheme.SP_S
	sb.content_margin_right = UiTheme.SP_S
	tab.add_theme_stylebox_override("panel", sb)
	tab.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var line: String = tr("repair it . build it out . stock the next raid")
	if not BCampaignSession.WS_SCREENS.has(gs.c.screen):
		line = tr("The workshop opens between raids, back in the city.")
	UiTip.note(tab, line)
	var t := BHqLook.text(tr("HQ  //  OUR SERVER"), Palette.display(), UiTheme.font_px(UiTheme.BODY), Palette.TEXT_HI)
	t.name = "Title"
	tab.add_child(t)
	return tab



# ------------------------------------------------------------------ /root (the hero) and BUILD

## /ROOT (B5: the core, floating in the volume with no frame): the platter (the first read) with the NEXT sector ringed
## and the damaged arc taped. Integrity shows once, as the HUD bar's figure (B3: the sectors are the countable picture).
func _build_root(col: VBoxContainer) -> void:
	var c: BCampaignState = gs.c
	var stage := Control.new()
	stage.name = "PlatterStage"
	stage.custom_minimum_size = STAGE_SIZE
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(stage)
	# hq_ig5: the disk, its tapes and its ring scale as one into the stage's room
	var disk := Control.new()
	disk.name = "Disk"
	disk.size = STAGE_SIZE
	disk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(disk)
	_disk = disk
	stage.resized.connect(func() -> void:
		var k: float = clampf(minf(stage.size.x / STAGE_SIZE.x, stage.size.y / STAGE_SIZE.y), 1.0, DISK_GROW_MAX)
		disk.scale = Vector2(k, k)
		disk.position = ((stage.size - STAGE_SIZE * k) * 0.5).floor()
		_root_laid = _body.size.x > 0.0
		_layout.call_deferred())
	platter_slot = Control.new()
	platter_slot.name = "PlatterSlot"
	platter_slot.custom_minimum_size = PLATTER_SIZE
	platter_slot.size = PLATTER_SIZE
	platter_slot.position = (STAGE_SIZE - PLATTER_SIZE) * 0.5
	platter_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	platter_slot.visible = _root_shown
	disk.add_child(platter_slot)
	_mount_platter(c.hq_hp, c.hq_max)
	# A-198: no CORRUPTED tapes (the pink glitch says it); A-200: the NEXT wedge in a bracket in the frames' language
	_next_mark(disk)


## A-200 (B9a2): the NEXT wedge's highlight in the panel frames' language: a lime outline round the wedge (pad all
## round) over a dark bed, beveled brackets on its four corners, and a slanted lime NEXT tag at its outer end (the side
## the link to REPAIR leaves from). Nothing when every sector is intact.
func _next_mark(stage: Control) -> void:
	var pl := platter_slot.get_child(0) as HqPlatter
	var idx: int = pl.next_index()
	if idx < 0:
		return
	var n: int = maxi(1, pl.wedge_count())
	var deg: float = pl.wedge_deg(idx)
	var half: float = 180.0 / float(n) + NEXT_PAD_DEG
	var r: float = PLATTER_SIZE.x * 0.5
	var r0: float = r * pl.look.r_in - NEXT_PAD
	var r1: float = r * pl.look.rim_out + NEXT_PAD
	var centre: Vector2 = STAGE_SIZE * 0.5
	var dir := Vector2(sin(deg_to_rad(deg)), -cos(deg_to_rad(deg)))
	# B5: the connector to REPAIR leaves from the wedge's outer end
	stage.set_meta(&"next_at", centre + dir * (r1 + NEXT_BED))
	var at := func(rad: float, d: float) -> Vector2:
		return centre + Vector2(sin(deg_to_rad(d)), -cos(deg_to_rad(d))) * rad
	var mark := Control.new()
	mark.name = "NextMark"
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.set_anchors_preset(Control.PRESET_FULL_RECT)
	mark.draw.connect(func() -> void:
		var ring := PackedVector2Array()
		for i in NEXT_ARC_STEPS + 1:
			ring.append(at.call(r1, deg - half + 2.0 * half * float(i) / float(NEXT_ARC_STEPS)))
		for i in NEXT_ARC_STEPS + 1:
			ring.append(at.call(r0, deg + half - 2.0 * half * float(i) / float(NEXT_ARC_STEPS)))
		ring.append(ring[0])
		mark.draw_polyline(ring, Color(Palette.INK, WELL_A), NEXT_LINE_PX + NEXT_BED, true)
		mark.draw_polyline(ring, PICKED, NEXT_LINE_PX, true)
		# the brackets: an L on each corner, along the side and the arc
		for c in [[r1, -1.0], [r1, 1.0], [r0, -1.0], [r0, 1.0]]:
			var rad: float = float(c[0])
			var sgn: float = float(c[1])
			var corner: Vector2 = at.call(rad, deg + sgn * half)
			var other: float = r0 if rad == r1 else r1
			var along: Vector2 = corner.lerp(at.call(other, deg + sgn * half), NEXT_BRACKET_LEN)
			var round_: Vector2 = at.call(rad, deg + sgn * half * (1.0 - NEXT_BRACKET_LEN * 2.0))
			var l := PackedVector2Array([along, corner, round_])
			mark.draw_polyline(l, Color(Palette.INK, WELL_A), NEXT_BRACKET_PX + NEXT_BED, true)
			mark.draw_polyline(l, PICKED, NEXT_BRACKET_PX, true))
	stage.add_child(mark)


## B9a2 (A-198: REPAIR is one of the cell's assets, at a BUILD plate's size): REPAIR's panel right of the wheel, under
## its pink sticker, holding one City Services row: the wrench in its ring, PATCH +N, what one REPAIR does, and its buy
## (the one buy rule, a touch bolder). Refused, the reason stands as its tooltip and the pill says it.
func _repair_card(row: VBoxContainer) -> void:
	var K: TakeoverContent = gs.K
	# PCW1: REPAIR mends the wedge picked on /root (the lowest cracked one until another is clicked)
	var aim: String = str(repair_aim) if repair_aim >= 0 and gs.c.root_dmg.has(repair_aim) and gs.cell.aim_on() else ""  # SY12: no aimed repair at gap1129 1 / aimRepair 0
	var why: Dictionary = gs.ws_why("repair", aim)
	var pv := _frame(row, "REPAIR", tr("REPAIR"), PRIMARY, "", PRIMARY, "a")
	# PNC1 (2.9): REPAIR is a small panel: the word and its icon (the wrench), nothing else but the price
	(pv.get_child(0) as Control).visible = false
	var mv: String = "ws:repair" if aim == "" else "ws:repair:" + aim
	var b := _service(pv, tr("REPAIR"), "", &"", gs.ws_cost("repair"), mv, why, "", REPAIR_ROW_H, SVC_TITLE_STEP, UiTheme.BODY, true)
	buttons["ws:repair"] = b
	b.name = "RepairCard"
	b.set_meta("words", tr("REPAIR"))
	UiTip.note(b, tr("REPAIR") if why.is_empty() else BHqWhy.text(why))
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL


## The pink wrench under REPAIR (drawn: a handle and an open jaw ring), centred.
func _wrench(col: Color) -> Control:
	var c := Control.new()
	c.name = "Wrench"
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.custom_minimum_size = Vector2(WRENCH_PX, WRENCH_PX)
	c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	c.draw.connect(func() -> void:
		var s: float = minf(c.size.x, c.size.y)
		var head := Vector2(s * 0.68, s * 0.32)
		var r: float = s * 0.2
		var w: float = s * 0.14
		c.draw_line(Vector2(s * 0.14, s * 0.86), head + Vector2(-r, r) * 0.7, col, w, true)
		c.draw_circle(Vector2(s * 0.14, s * 0.86), w * 0.5, col)
		# the jaw: a thick ring open toward the top right
		c.draw_arc(head, r, deg_to_rad(-10.0), deg_to_rad(260.0), 20, col, w, true))
	return c


## A locked pill: the lock and the price ("BUY 22 cr", B9a2); the shortfall in words is its tooltip.
func _price_only(pill: PanelContainer, cost: int, why: Dictionary, any_refusal: bool = false) -> void:
	var pl: Label = pill.find_child("Price", true, false)
	if pl != null and why.has("need"):
		pl.text = str(cost)
		UiTip.note(pl, BWorkshopScreen.needs_words(int(why["need"])))
		_pen_price(pill, pl, cost)
	elif pl != null and any_refusal and not why.is_empty():
		# CO2-b2: a refused buy keeps its greyed price (the row's own tooltip says why), so the chip never outgrows the
		# row and clips the service's name
		pl.text = str(cost)
		_pen_price(pill, pl, cost)


## BUILD (B5: two slot plates hung under the wheel, either side of its traces): INVENTORY on the left plate, DEPOT and
## VAULT on the right, as rack bays (built / empty, now / max) with their own price pills.
func _build_partitions(left: VBoxContainer, right: VBoxContainer) -> void:
	var K: TakeoverContent = gs.K
	var u: Dictionary = gs.c.up
	var pv := _frame(left, "BUILD", tr("BUILD"), banner_colour(), tr("slots on our server"), SLATE_EDGE, "b")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UiTheme.GUTTER)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pv.add_child(row)
	_partition(row, tr("INVENTORY"), StatIcon.ARMORY, int(u["inv"]), K.lv("buyInvMax"), gs.ws_cost("inv"), "ws:inv", gs.ws_why("inv", ""))
	var pr := _frame(right, "BUILD_R", tr("DEPOT / VAULT"), banner_colour(), tr("stock on our server"), SLATE_EDGE, "b")
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", UiTheme.GUTTER)
	row2.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pr.add_child(row2)
	_partition(row2, tr("DEPOT"), StatIcon.RACK, int(u["depot"]), K.lv("depotMax"), gs.ws_cost("depot"), "ws:depot", gs.ws_why("depot", ""))
	_partition(row2, tr("VAULT"), StatIcon.LOCK, int(u["vault"]), K.lv("vaultMax"), gs.ws_cost("vault"), "ws:vault", gs.ws_why("vault", ""))


## A headless slate plate (the second BUILD plate: the first one's head names them both). Returns its content box.
func _plate_frame(col: VBoxContainer, nm: String) -> VBoxContainer:
	var pv := _frame(col, nm, "", BHqLook.MANILA, "", SLATE_EDGE, "b")
	var head: Control = pv.get_child(0) as Control
	head.visible = false
	return pv


## One partition: its icon, name and now / max, a bay per slot (built: a lit drive; empty: the recess with "+1"), the pill.
func _partition(row: HBoxContainer, word: String, kind: StringName, now: int, most: int, cost: int, move: String, why: Dictionary) -> void:
	var built: bool = now >= most
	var b := _bare(move, word, Vector2(0, 0))
	b.name = "Partition_" + word
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(b)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", UiTheme.SP_XS)
	b.add_child(box)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(head)
	head.add_child(_stat_icon(kind, UiTheme.font_px(UiTheme.BODY), Palette.TEXT_MID))
	var t := BHqLook.text(word, Palette.display(), UiTheme.font_px(UiTheme.BODY), Palette.TEXT_HI)
	t.name = "Title"
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	head.add_child(BHqLook.text("%d/%d" % [now, most], Palette.display(), UiTheme.font_px(UiTheme.BODY), Palette.TEXT_MID))
	# round 5: the bays sit sunk in a rack tray (hardware, not a flat box)
	var tray := PanelContainer.new()
	tray.name = "Tray"
	tray.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tray.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	tray.add_theme_stylebox_override("panel", _well())
	box.add_child(tray)
	var bays := HBoxContainer.new()
	bays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bays.add_theme_constant_override("separation", BAY_GAP)
	tray.add_child(bays)
	for i in mini(most, BAY_MAX_DRAWN):
		bays.add_child(_bay(i < now, kind))
	var pill := _pill(cost, why if not built else {"rule": "built"}, false, tr("BUILT") if built else "")
	if not built:
		_price_only(pill, cost, why)
	box.add_child(pill)
	box.resized.connect(func() -> void: b.custom_minimum_size.y = box.get_combined_minimum_size().y)
	b.custom_minimum_size.y = box.get_combined_minimum_size().y
	_grey_if(b, why if not built else {})


## A rack bay: the recess (an empty slot reads "+1", its head in shade) or a built drive (a raised slate face with its
## bevel and a small LED).
func _bay(built: bool, kind: StringName) -> Control:
	var c := Control.new()
	c.custom_minimum_size = BAY
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		var r := Rect2(Vector2.ZERO, c.size)
		c.draw_rect(r, Color(Palette.INK, WELL_A))
		c.draw_line(Vector2(0.0, 1.0), Vector2(r.size.x, 1.0), Color(Palette.INK, BEVEL_DARK_A), 2.0)
		c.draw_line(Vector2(0.0, r.size.y - 0.5), Vector2(r.size.x, r.size.y - 0.5), Color(Palette.TEXT_HI, BEVEL_LIGHT_A), 1.0)
		if built:
			var f: Rect2 = r.grow(-3.0)
			c.draw_rect(f, SLATE.lightened(SLAB_LIFT * 3.0))
			_bevel(c, f)
			c.draw_circle(r.end - Vector2(7, 7), 2.0, PICKED)
		else:
			StatIcon.draw(c, Vector2(c.size.x * 0.5, c.size.y * 0.38), c.size.x * 0.18, kind, Color(Palette.TEXT_LO, 0.8))
			c.draw_string(Palette.display(), Vector2(0, c.size.y - 4.0), "+1", HORIZONTAL_ALIGNMENT_CENTER, c.size.x,
				UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_MID))
	return c


## Fills the PlatterSlot with art's HqPlatter (once, sized to the slot) and shows the integrity on it; the next wedge is
## marked when the HQ is damaged (REPAIR fixes it).
func _mount_platter(p_integrity: int, p_max: int) -> void:
	if platter_slot.get_child_count() == 0:
		_put_platter(platter_slot)
		var pl := platter_slot.get_child(0) as HqPlatter
		# PCW1: the wedges answer clicks (aim REPAIR at a cracked wedge, or put the picked doctrine on a free one)
		pl.set_pickable(true)
		pl.wedge_pressed.connect(_on_wedge)
	_show_platter(platter_slot, p_integrity, p_max, gs.c.doc if gs != null else {})


## The disc and the layer of its stickers, put into `into`.
func _put_platter(into: Control) -> void:
	var pl := HqPlatter.new()
	pl.name = "Platter"
	pl.set_anchors_preset(Control.PRESET_FULL_RECT)
	pl.custom_minimum_size = Vector2.ZERO
	into.add_child(pl)
	# A-198: the damaged arc faces REPAIR (a view rotation of the sector layout)
	pl.set_facing(NEXT_FACE_DEG)
	var layer := RootDoctrineLayer.new()
	layer.name = "DoctrineLayer"
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.platter = pl
	into.add_child(layer)


func _doctrine_layer() -> RootDoctrineLayer:
	return platter_slot.get_node_or_null("DoctrineLayer") as RootDoctrineLayer if is_instance_valid(platter_slot) else null


## The state on the disc in `into`, with the stickers `doc`.
func _show_platter(into: Control, p_integrity: int, p_max: int, doc: Dictionary) -> void:
	var p := into.get_child(0) as HqPlatter
	if gs == null or gs.cell == null or gs.c.root_dmg.size() != gs.c.hq_max - gs.c.hq_hp:
		# a state the rules have not synced (a test fixture setting integrity by hand): the counted layout
		p.show_integrity(p_integrity, p_max, p_integrity < p_max)
		return
	# PCW1: the damage sits on its own wedges; REPAIR aims at the picked one (the lowest cracked one until a wedge is clicked)
	var c: BCampaignState = gs.c
	if not c.root_dmg.has(repair_aim):
		repair_aim = c.root_dmg[0] if not c.root_dmg.is_empty() else -1
	p.show_wedges(c.root_dmg, p_max, repair_aim)
	# a combo's seam only where both its stickers are
	var combos := c.doc_combos.filter(func(cb: Dictionary) -> bool: return (cb["wedges"] as Array).all(func(w: int) -> bool: return doc.has(w)))
	(into.get_node("DoctrineLayer") as RootDoctrineLayer).show_doctrine(doc, c.root_dmg, combos, -1)


## PCW1: a /root wedge was clicked: with a doctrine pick chosen, a free wedge takes it (`doc:pick:N@W`); a cracked wedge becomes the one
## REPAIR mends (view state; the move carries it).
func _on_wedge(w: int) -> void:
	var c: BCampaignState = gs.c
	if doc_sel >= 0 and doc_sel < c.doc_offer.size() and not c.doc.has(w):
		var mv: String = "doc:pick:%d@%d" % [doc_sel, w]
		var held := buttons.get("doc:pick:%d" % doc_sel) as Control
		if held != null and gs.cell.why(mv.trim_prefix("doc:")).is_empty():
			var at := held.get_global_rect()
			picked.emit(doc_sel, w, at.get_center(), minf(at.size.x, at.size.y) * 0.5)
		doc_sel = -1
		intent.emit(mv)
		return
	if c.root_dmg.has(w):
		repair_aim = w
		refresh()


## PTT2 (wheel2): the SECOND HOLSTER and MENDER picks, a framed panel over the workshop's lower left while one is waiting (the
## moves are open on the map, the safe, the brief, the aftermath and recruit; the rules refuse them elsewhere).
func _wheel2_pickers() -> void:
	if not BWheel2Pickers.needed(gs):
		return
	var p := BWheel2Pickers.new().setup(gs)
	# AV1 (PTT2 leftover): the panel sits in the free band under the workshop, right of the CREW plate (it covered the crew slots at the left)
	p.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var stage_w: float = size.x - 2.0 * float(UiTheme.SAFE_MARGIN)
	p.offset_left = float(UiTheme.SAFE_MARGIN) + stage_w * (STAGE_RECTS["CREW"] as Rect2).end.x + WHEEL2_PICK_INSET
	p.offset_bottom = -float(UiTheme.SAFE_MARGIN)  # over the parked ARCHIVE book's top while a pick waits (it is on top)
	p.custom_minimum_size.x = size.x * WHEEL2_PICK_W_SHARE
	p.intent.connect(func(m: String) -> void: intent.emit(m))
	add_child(p)
	buttons["wheel2_pickers"] = p


## PCW1: the open milestone pick, a framed panel over the workshop under the wheel: three doctrine stickers (click one, then a free
## wedge on /root).
func _doctrine_pick(col: Control) -> void:
	var c: BCampaignState = gs.c
	if gs.cell == null or c.doc_offer.is_empty():
		return
	var frame := PanelContainer.new()
	frame.name = "DoctrinePickFrame"
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = Color(Palette.TOON_INK, DOC_PICK_BG_A)
	fsb.border_color = Palette.CELL_ACID
	fsb.set_border_width_all(DOC_PICK_BORDER)
	fsb.set_content_margin_all(DOC_PICK_PAD)
	frame.add_theme_stylebox_override(&"panel", fsb)
	frame.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	frame.grow_horizontal = Control.GROW_DIRECTION_BOTH
	frame.grow_vertical = Control.GROW_DIRECTION_BEGIN
	frame.offset_bottom = -DOC_PICK_LIFT
	col.add_child(frame)
	var box := VBoxContainer.new()
	box.name = "DoctrinePick"
	frame.add_child(box)
	var head := Label.new()
	head.text = tr("MILESTONE: PICK A DOCTRINE, THEN A WEDGE")
	head.add_theme_font_override(&"font", Palette.display())
	head.add_theme_color_override(&"font_color", Palette.CELL_ACID)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(head)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)
	for i in c.doc_offer.size():
		var d: BCellDoctrineData = BCellDoctrine.doc_of(c.doc_offer[i])
		if d == null:
			continue
		var b := Button.new()
		b.name = "DocPick%d" % i
		b.toggle_mode = true
		b.button_pressed = i == doc_sel
		b.text = "%s\n%s" % [tr(d.tags[0]), TextDb.t(d, "display_name")]
		b.custom_minimum_size = DOC_PICK_SIZE
		b.add_theme_color_override(&"font_color", Palette.TOON_INK)
		b.add_theme_color_override(&"font_pressed_color", Palette.TOON_INK)
		var sb := StyleBoxFlat.new()
		sb.bg_color = RootDoctrineLayer.tag_color(d.tags[0]) if i != doc_sel else Palette.CELL_PINK
		sb.border_color = Palette.TOON_INK
		sb.set_border_width_all(DOC_PICK_BORDER)
		for st in [&"normal", &"hover", &"pressed", &"focus"]:
			b.add_theme_stylebox_override(st, sb)
		UiTip.note(b, TextDb.t(d, gs.cell.text_field(d)))
		b.pressed.connect(func() -> void:
			doc_sel = i
			refresh())
		buttons["doc:pick:%d" % i] = b
		row.add_child(b)


# ------------------------------------------------------------------ WORKSHOP (devices + NEXT RAID) and WEAPON ORDER

func _build_workshop(col: VBoxContainer) -> void:
	var pv := _frame(col, "WORKSHOP", tr("WORKSHOP"), PLATE_YELLOW, "", SLATE_EDGE, "a")
	_head_pen(pv.get_child(0) as HBoxContainer, BHqWhy.tr_fmt(TextDb.mark("$%d each"), [gs.ws_cost("dev")]))  # PTFIX1 B4: a device price, never worded like the wallet ("20 Credits" read as a second balance beside the bar
	# hq_ig5: one grid of DEVICE_COLS_MIN columns that fill the panel (round 5: NEXT RAID is its own card by the crew)
	var grid := GridContainer.new()
	grid.name = "DeviceGrid"
	grid.columns = DEVICE_COLS_MIN
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", UiTheme.SP_XS)
	grid.add_theme_constant_override("v_separation", UiTheme.SP_XS)
	pv.add_child(grid)
	# round 6: the full rows fill the grid; a short last row stands centred under them (no empty slot)
	var ks: Array = gs.cr.workshop_devices.duplicate()
	ks.append(STAR_KEY)  # PTH1 HQ1: the STAR sticker closes the devices
	var full: int = ks.size() - ks.size() % DEVICE_COLS_MIN
	for i in full:
		_device_or_star(grid, String(ks[i]))
	if full < ks.size():
		var last := HBoxContainer.new()
		last.name = "DeviceRowLast"
		last.add_theme_constant_override("separation", UiTheme.SP_XS)
		pv.add_child(last)
		var side: float = (DEVICE_COLS_MIN - (ks.size() - full)) * 0.5
		last.add_child(_side_gap(side))
		for i in range(full, ks.size()):
			_device_or_star(last, String(ks[i]))
		last.add_child(_side_gap(side))


func _device_or_star(grid: Container, k: String) -> void:
	if k == STAR_KEY:
		_star_tile(grid)
	else:
		_device_tile(grid, k)


## A blank that takes `ratio` of a tile's width in a centred row.
func _side_gap(ratio: float) -> Control:
	var g := Control.new()
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.size_flags_stretch_ratio = ratio
	return g


## One device sticker: its own tint, its pictogram, the name, its stars (MAX in gold foil when starred), the price.
func _device_tile(grid: Container, k: String) -> void:
	var d: BDeviceData = gs.RK.devices.get(k)
	var nm: String = TextDb.t(d, "display_name") if d != null else k
	var why: Dictionary = gs.ws_why("dev", k)
	var done: bool = (gs.c.up["dev"] as Dictionary).has(k)
	var b := _bare("ws:dev:" + k, nm, DEVICE_TILE)
	b.name = "Device_" + k
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(b)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 1)
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	b.add_child(box)
	var ic: Control = BHqLook.icon(gs.RK, k, true, Vector2(STICKER_ICON, STICKER_ICON), Palette.PAPER)
	var st := _sticker(DEVICE_STICKER, _device_tint(d), ic, done)
	st.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(st)
	if done:
		var chip := _chip(tr("MAX"), MAX_FOIL)
		chip.position = Vector2(DEVICE_STICKER.x - 22.0, -6.0)
		st.add_child(chip)
	box.add_child(_tile_name(nm.to_upper(), DEVICE_TILE.x, Palette.TEXT_HI))
	var stars := _stars(2 if done else 1, 2)
	stars.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(stars)
	_grey_if(b, why)
	# PTH1 HQ1: no price under a sticker (the WORKSHOP head carries it in pen); the reason is the hover
	if not why.is_empty() and not done:
		UiTip.note(b, BWorkshopScreen.needs_words(int(why["need"])) if why.has("need") else BHqWhy.text(why))


## PTH1 HQ1: the STAR sticker among the device stickers: what a device buy earns (it presses nothing), a lit star on a gold sticker.
func _star_tile(grid: Container) -> void:
	var b := _bare("", tr("+1 STAR on a device"), DEVICE_TILE)
	b.name = "StarSticker"
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(b)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 1)
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	b.add_child(box)
	var ic := _stars(1, 1, STICKER_ICON)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var st := _sticker(DEVICE_STICKER, MAX_FOIL.darkened(STAR_TINT_DARK), ic)
	st.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(st)
	box.add_child(_tile_name(tr("STAR"), DEVICE_TILE.x, Palette.TEXT_HI))


## PTH1 HQ1: a credit amount written in red grease pen ("20 Credits") in a head, beside its plate (BCostPen, Ink.CREDIT).
func _head_pen(head: HBoxContainer, words: String) -> void:
	var h := Control.new()
	h.name = "HeadPen"
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.custom_minimum_size = HEAD_PEN
	h.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(h)
	BCostPen.attach(h, words, HEAD_PEN * 0.5, 0.0, GreasePencilMark.Ink.CREDIT)


## A device's sticker tint: the content's own color (BDeviceData.color), else the HQ cyan, deepened for the sticker field.
func _device_tint(d: BDeviceData) -> Color:
	if d != null and d.color != "" and Color.html_is_valid(d.color):
		return Color(d.color).darkened(0.25)
	return BHqLook.cyan().darkened(0.45)


## The weapon order (delivered at the next raid): weapon stickers by class, the star stepper, the picked weapon, ORDER.
func _build_order(col: VBoxContainer) -> void:
	var K: TakeoverContent = gs.K
	# B5: the head carries the pager; "arrives next raid" stands by ORDER in the bar
	var pv := _frame(col, "ORDER", tr("Weapon order"), PLATE_YELLOW, "", SLATE_EDGE, "a", true)
	var od: Variant = gs.c.up.get("order")
	var waiting: bool = od is Dictionary and not (od as Dictionary).is_empty()
	var keys: Array = _orderable()
	if order_key == "" and waiting and keys.has(String(od["k"])):
		order_key = String(od["k"])
		order_st = int(od["st"])
	if order_key == "" or not keys.has(order_key):
		order_key = String(keys[0]) if not keys.is_empty() else ""
	var per: int = ORDER_COLS * ORDER_ROWS
	var pages: int = maxi(1, ceili(keys.size() / float(per)))
	if order_page < 0:
		order_page = maxi(0, keys.find(order_key)) / per
	order_page = clampi(order_page, 0, pages - 1)
	# B5: the pager is its own lit row under the head (the narrow terminal's head holds only its plate)
	var pager := HBoxContainer.new()
	pager.name = "OrderPager"
	pager.add_theme_constant_override("separation", UiTheme.SP_XS)
	pv.add_child(pager)
	_page_arrows(pager, pages)
	var chips := GridContainer.new()
	chips.name = "OrderChips"
	chips.columns = ORDER_COLS
	chips.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chips.add_theme_constant_override("h_separation", UiTheme.SP_XS)
	chips.add_theme_constant_override("v_separation", UiTheme.SP_S)
	# B7: the page sits right under the pager; the frame's spare height goes between the dots and the detail
	pv.add_child(chips)
	for i in range(order_page * per, mini(keys.size(), (order_page + 1) * per)):
		chips.add_child(_weapon_chip(String(keys[i]), keys.slice(order_page * per, (order_page + 1) * per)))
	pv.add_child(_page_dots(pages))
	# A-197 (B7): the picked weapon's detail plate fills the terminal's lower half: its sticker plate and class chip, then
	# the STAR / ORDER bar
	var detail := PanelContainer.new()
	detail.name = "OrderDetail"
	detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# B9a2: no sub-panel: the board is the detail's ground
	var dsb := StyleBoxEmpty.new()
	dsb.set_content_margin_all(UiTheme.SP_S)
	detail.add_theme_stylebox_override("panel", dsb)
	pv.add_child(detail)
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", UiTheme.SP_S)
	detail.add_child(dv)
	order_star = SpinBox.new()
	order_star.min_value = 1
	order_star.max_value = maxi(1, K.lv("orderStarMax"))
	order_st = clampi(order_st, 1, int(order_star.max_value))
	order_star.value = order_st
	# round 6: the footer is one bar in a slab: the picked weapon, the STAR stepper, the ORDER price, centred on one line
	var bar := PanelContainer.new()
	bar.name = "OrderBar"
	bar.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bar.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	dv.add_child(bar)
	# B7: the bar holds two lines: STAR - n + with the per-star prices, then "arrives next raid" and ORDER N cr
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", UiTheme.SP_S)
	lines.alignment = BoxContainer.ALIGNMENT_END
	bar.add_child(lines)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UiTheme.SP_XS)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	lines.add_child(row)
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", UiTheme.SP_XS)
	lines.add_child(row2)
	var mv: String = order_move()
	var ow: Dictionary = gs.ws_why("order", mv.trim_prefix("ws:order:"))
	var waiting_rule: bool = ow.get("rule", "") == "order_waiting"
	# B5: the picked weapon's name on its own plate over the bar (the narrow terminal has no room for it in the bar);
	# hq_ig5: while an order waits, NEXT RAID names the weapon and the bar's state chip stands alone
	if order_key != "":
		var pick := _order_pick(order_key)
		dv.add_child(pick)
		dv.move_child(pick, bar.get_index())
	# B7: STAR, the stepper, the star's price; the next star's price beside it (real prices: ws_order_cost)
	var sl := BHqLook.text(tr("STAR"), Palette.body(), UiTheme.font_px(UiTheme.BODY), Palette.TEXT_HI)
	sl.name = "StarMark"
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(sl)
	var stepper := ValueStepper.new(order_star, "OrderStar")
	# B5: the narrow terminal's stepper takes small chips (the number stays big)
	for chip in [stepper.down, stepper.up]:
		(chip as MenuChip).label_step = UiTheme.CAPTION
	stepper.refit()
	row.add_child(stepper)
	stepper.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	order_star.value_changed.connect(func(v: float) -> void:
		order_st = int(v)
		refresh())
	var costs := VBoxContainer.new()
	costs.name = "StarCosts"
	costs.add_theme_constant_override("separation", 0)
	costs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(costs)
	costs.add_child(BHqLook.text(BHqWhy.tr_fmt(TextDb.mark("$%d"), [gs.ws_order_cost(order_st, true)]), Palette.body(),
		UiTheme.font_px(UiTheme.BODY), Palette.PENCIL_THREAT))
	if order_st < int(order_star.max_value):
		costs.add_child(BHqLook.text(BHqWhy.tr_fmt(TextDb.mark("star %d . $%d"), [order_st + 1, gs.ws_order_cost(order_st + 1, true)]),
			Palette.body(), UiTheme.font_px(UiTheme.CAPTION), Palette.PENCIL_THREAT))
	var arrives := BHqLook.text(tr("arrives next raid"), Palette.body(), UiTheme.font_px(UiTheme.BODY), Palette.TEXT_MID)
	arrives.name = "Arrives"
	arrives.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row2.add_child(arrives)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row2.add_child(sp)
	var ob := _bare("", tr("ORDER"), Vector2(0, 0))
	ob.name = "OrderTile"
	ob.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ob.pressed.connect(func() -> void: intent.emit(mv))
	buttons["ws:order"] = ob
	row2.add_child(ob)
	var oh := HBoxContainer.new()
	oh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	oh.add_theme_constant_override("separation", UiTheme.SP_XS)
	ob.add_child(oh)
	var pill := _pill(gs.ws_order_cost(order_st, true), ow, false, tr("ORDERED") if waiting_rule else "")
	if waiting_rule:
		# hq_ig5 (a tiny WAITING undersold the order): the state at body size, ticked
		pill.name = "OrderedChip"
		var wl: Label = pill.find_child("Price", true, false)
		if wl != null:
			wl.add_theme_font_override(&"font", Palette.body_medium())
			wl.add_theme_font_size_override(&"font_size", UiTheme.font_px(UiTheme.BODY))
	var pl: Label = pill.find_child("Price", true, false)
	if pl != null and ow.is_empty():
		pl.text = BHqWhy.tr_fmt(TextDb.mark("ORDER $%d"), [gs.ws_order_cost(order_st, true)])
		# B7: ORDER N cr at 27 px of the 1080 frame (LABEL here)
		pl.add_theme_font_size_override(&"font_size", UiTheme.font_px(UiTheme.LABEL))
	oh.add_child(pill)
	ob.custom_minimum_size = oh.get_combined_minimum_size()
	oh.resized.connect(func() -> void: ob.custom_minimum_size = oh.get_combined_minimum_size())
	_grey_if(ob, ow)
	if not ow.is_empty() and not ow.has("need"):
		UiTip.note(ob, BHqWhy.text(ow))


## A-197 (B7): the detail plate's head: the picked weapon's sticker plate (a dark tilted plate with its pictogram and its
## full name) and its class chip (the class it leans to, when the content names one).
func _order_pick(k: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.name = "OrderPick"
	h.add_theme_constant_override("separation", UiTheme.SP_S)
	var plate := PanelContainer.new()
	plate.name = "PickPlate"
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Palette.DESK_DARK
	sb.border_color = Palette.STICKER_DIE_CUT
	sb.set_border_width_all(PLATE_DIE)
	sb.set_corner_radius_all(PLATE_CORNER)
	sb.content_margin_left = UiTheme.SP_S
	sb.content_margin_right = UiTheme.SP_S
	sb.content_margin_top = UiTheme.SP_XS
	sb.content_margin_bottom = UiTheme.SP_XS
	sb.shadow_color = Color(Palette.INK, STICKER_DROP_A)
	sb.shadow_size = 3
	sb.shadow_offset = STICKER_DROP
	plate.add_theme_stylebox_override("panel", sb)
	var ph := HBoxContainer.new()
	ph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ph.add_theme_constant_override("separation", UiTheme.SP_XS)
	plate.add_child(ph)
	ph.add_child(BHqLook.icon(gs.RK, k, false, Vector2(PICK_ICON, PICK_ICON), Palette.TEXT_HI))
	var nm := BHqLook.text(_weapon_name(k).to_upper(), Palette.display(), UiTheme.font_px(UiTheme.LABEL), Palette.TEXT_HI)
	nm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ph.add_child(nm)
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(plate)
	var fit := func() -> void:
		var ms: Vector2 = plate.get_combined_minimum_size()
		holder.custom_minimum_size = ms + Vector2(0.0, PLATE_DIE * 2.0)
		plate.size = ms
		plate.pivot_offset = ms * 0.5
	plate.minimum_size_changed.connect(fit)
	fit.call()
	plate.rotation_degrees = PLATE_TILT
	h.add_child(holder)
	var sp := Control.new()
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(sp)
	var w: BWeaponData = gs.RK.weapons.get(k)
	if w != null and not w.starter_bias_classes.is_empty():
		var cls: String = String(w.starter_bias_classes[0])
		var chip := _chip(_class_name(cls).to_upper(), BHqLook.class_color(cls))
		chip.name = "PickClass"
		chip.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		h.add_child(chip)
	return h


## Turns the weapon order's page by `step` (the [ ] keys); nothing past either end.
func _turn_page(step: int) -> void:
	var per: int = ORDER_COLS * ORDER_ROWS
	var pages: int = maxi(1, ceili(_orderable().size() / float(per)))
	var to: int = clampi(order_page + step, 0, pages - 1)
	if to != order_page:
		order_page = to
		refresh()


## WEAPON ORDER's paging in its head (right): <, the page (n / N), >. An arrow at an end greys and does nothing.
func _page_arrows(head: HBoxContainer, pages: int) -> void:
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(sp)
	head.add_child(_page_arrow("OrderPrev", "<", -1, order_page > 0))
	var n := BHqLook.text("%d / %d" % [order_page + 1, pages], Palette.display(), UiTheme.font_px(UiTheme.LABEL), Palette.TEXT_HI)
	n.name = "OrderPage"
	n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(n)
	head.add_child(_page_arrow("OrderNext", ">", 1, order_page < pages - 1))
	# B5 judge: the keycaps show the keys that page (never an empty [ ])
	for k in [PAGE_PREV_KEY, PAGE_NEXT_KEY]:
		head.add_child(_keycap(String.chr(k)))


## A keycap: the bound key's glyph in a small outlined box.
func _keycap(glyph: String) -> PanelContainer:
	var p := PanelContainer.new()
	p.name = "Keycap"
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.custom_minimum_size = KEYCAP
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.add_theme_stylebox_override("panel", BHqLook.box(Color(Palette.INK, 0.5), Color(Palette.TEXT_MID, SECONDARY_EDGE_ALPHA), 1.0, 3))
	var l := _centred(glyph, Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_HI)
	l.name = "Key"
	p.add_child(l)
	return p


## The page dots under the order's row: the open page lit.
func _page_dots(pages: int) -> Control:
	var d := Control.new()
	d.name = "OrderDots"
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	d.custom_minimum_size = Vector2(0.0, PAGE_DOT * 2.0 + UiTheme.SP_XS)
	d.draw.connect(func() -> void:
		var w: float = float(pages) * PAGE_DOT * 2.0 + float(pages - 1) * PAGE_DOT_GAP
		var x: float = (d.size.x - w) * 0.5 + PAGE_DOT
		for i in pages:
			var lit: bool = i == order_page
			d.draw_circle(Vector2(x, d.size.y * 0.5), PAGE_DOT, BHqLook.cyan() if lit else Color(Palette.TEXT_MID, ROW_EDGE_ALPHA))
			x += PAGE_DOT * 2.0 + PAGE_DOT_GAP)
	return d


func _page_arrow(nm: String, glyph: String, step: int, live: bool) -> Button:
	var b := Button.new()
	b.name = nm
	b.text = glyph
	b.custom_minimum_size = PAGE_ARROW
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.focus_mode = Control.FOCUS_NONE
	var edge: Color = Color(Palette.TEXT_MID, SECONDARY_EDGE_ALPHA) if live else Color(Palette.TEXT_LO, ROW_EDGE_ALPHA)
	# B5: a live arrow is a filled cyan button (the pager reads at a glance)
	b.add_theme_stylebox_override("normal", BHqLook.box(BHqLook.cyan().darkened(0.35) if live else Color(Palette.INK, 0.4), edge, 1.0, 4))
	b.add_theme_stylebox_override("hover", BHqLook.box(SLATE.lightened(SLAB_HOT), Palette.TEXT_HI if live else edge, 1.0, 4))
	b.add_theme_stylebox_override("pressed", BHqLook.box(SLATE.lightened(SLAB_HOT), Palette.TEXT_HI if live else edge, 1.0, 4))
	b.add_theme_font_override("font", Palette.display())
	b.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.BODY))
	b.add_theme_color_override("font_color", Palette.TEXT_HI if live else REFUSED)
	UiTip.note(b, tr("previous page") if step < 0 else tr("next page"))
	b.pressed.connect(func() -> void:
		if live:
			order_page += step
			refresh())
	return b


## One weapon sticker of the order picker: tinted by its class, its pictogram, the name, PICKED on the picked one.
func _weapon_chip(k: String, keys_on_page: Array = []) -> Button:
	var b := _bare("", _weapon_name(k), WEAPON_TILE)
	b.name = "OrderWeapon_" + k
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var on: bool = k == order_key
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 0)
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	b.add_child(box)
	# room above the sticker for the PICKED chip that stands on its edge (inside the tile: never clipped)
	var head := Control.new()
	head.custom_minimum_size.y = TILE_HEAD
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(head)
	var ic: Control = BHqLook.icon(gs.RK, k, false, Vector2(STICKER_ICON, STICKER_ICON), Palette.PAPER)
	var st := _sticker(WEAPON_STICKER, _weapon_tint(k), ic, false, on)
	st.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(st)
	if on:
		var chip := _chip(tr("PICKED"), PICKED)
		chip.name = "PickedChip"
		chip.position = Vector2(WEAPON_STICKER.x - 38.0, -TILE_HEAD)
		st.add_child(chip)
	box.add_child(_tile_name2(tile_word(k, keys_on_page), WEAPON_TILE.x, PICKED if on else Palette.TEXT_HI))
	b.pressed.connect(func() -> void:
		order_key = k
		refresh())
	return b


## A weapon's sticker tint: the class it leans to (BWeaponData.starter_bias_classes), else the HQ cyan.
func _weapon_tint(k: String) -> Color:
	var w: BWeaponData = gs.RK.weapons.get(k)
	if w != null and not w.starter_bias_classes.is_empty():
		return BHqLook.class_color(String(w.starter_bias_classes[0])).darkened(0.25)
	return BHqLook.cyan().darkened(0.45)


## The order move of the picked weapon and star ("ws:order:KEY:STAR").
func order_move() -> String:
	if order_key == "":
		return "ws:order:"
	return "ws:order:%s:%d" % [order_key, order_st]


## The weapon keys the workshop can order now, in the order the pages show them: the weapons the picked operative's
## class leans to first (the class's starter bias: campaign rules' starter_weapon_bias, the weapon's
## starter_bias_classes), then the rest; each group sorted by id.
func orderable_keys() -> Array:
	return _orderable()


func _orderable() -> Array:
	var sel: BOperativeState = _selected_op()
	var lean: Array = gs.cr.starter_weapon_bias.get(sel.cls, []) if sel != null else []
	var first: Array = []
	var rest: Array = []
	for k in gs.RK.weapons:
		if not gs.orderable(String(k)):
			continue
		var w: BWeaponData = gs.RK.weapons[k]
		var carries: bool = lean.has(String(k)) or (sel != null and w.starter_bias_classes.has(sel.cls))
		(first if carries else rest).append(String(k))
	IdSort.sort_ids(first)
	IdSort.sort_ids(rest)
	return first + rest


## The operative the crew column shows picked (the first one when none is picked), or null with no crew.
func _selected_op() -> BOperativeState:
	for o in gs.c.crew:
		if o.id == picked_op:
			return o
	return gs.c.crew[0] if not gs.c.crew.is_empty() else null


func _weapon_name(k: String) -> String:
	var w: BWeaponData = gs.RK.weapons.get(k)
	return TextDb.t(w, "display_name") if w != null else k


func _class_name(k: String) -> String:
	var d: Resource = gs.K.classes.get(k)
	return TextDb.t(d, "display_name") if d != null else k


func _talent_name(k: String) -> String:
	var d: Resource = gs.RK.talents.get(k)
	if d == null:
		d = gs.RK.traits.get(k)
	return TextDb.t(d, "display_name") if d != null else k


# ------------------------------------------------------------------ CITY SERVICES and CREW

## The city services as rows (the map sells nothing; these live on the HQ): DEFLECT HEAT, SAFETY NET (REPAIR HQ +N sits
## under the REPAIR card, the secondary repair).
func _build_services(col: VBoxContainer) -> void:
	var K: TakeoverContent = gs.K
	var pv := _frame(col, "SERVICES", tr("City services"), banner_colour(), "", SLATE_EDGE, "b")
	# B3 / B5: REPAIR HQ +N (the city's bulk patch, bought help) heads the services; REPAIR on the card does one thing
	_service(pv, BHqWhy.tr_fmt(TextDb.mark("REPAIR HQ +%d"), [K.lv("shopHq")]), BHqWhy.tr_fmt(TextDb.mark("%d sectors at once"), [K.lv("shopHq")]), StatIcon.HOME,
		gs.shop_hq_cost(), "shop:hq", gs.shop_why("hq", ""))
	_service(pv, tr("DEFLECT HEAT"), BHqWhy.tr_fmt(TextDb.mark("Heat -%d"), [K.lv("shopHeatDown")]), StatIcon.COOLING, K.lv("shopHeat"),
		"shop:heat", gs.shop_why("heat", ""))
	var net_why: Dictionary = gs.shop_why("net", "")
	_service(pv, tr("SAFETY NET"), tr("restored") if gs.c.safety_net else tr("restore the net"), StatIcon.ICE, K.lv("shopNet"), "shop:net", net_why,
		tr("READY") if gs.c.safety_net else "")


## One service row: the ringed icon, the name and its line, the price pill (or READY).
## `repair` (B9a2's REPAIR panel): the wrench in a pink ring, the line wraps, the pill stands under the words.
func _service(pv: VBoxContainer, word: String, line: String, kind: StringName, cost: int, move: String, why: Dictionary, done_word: String = "",
		row_h: float = SVC_ROW_H, title_step: int = SVC_TITLE_STEP, line_step: int = SVC_LINE_STEP, repair: bool = false) -> Button:
	var city: bool = move.begins_with("shop:")
	if city and not repair:
		return _service_sticker(pv, word, line, kind, cost, move, why, done_word, row_h)
	var b := _bare(move, word, Vector2(0, row_h))
	b.name = "Service_" + move.trim_prefix("shop:")
	# B9a2: no sub-panels: a row's ground is its panel's board
	b.add_theme_stylebox_override("normal", _svc_slab(false))
	b.add_theme_stylebox_override("hover", _svc_slab(true))
	var ring_col: Color = PRIMARY if repair else (BHqLook.cyan() if city else Color(Palette.TEXT_MID, SECONDARY_EDGE_ALPHA))
	pv.add_child(b)
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, UiTheme.SP_S)
	b.add_child(m)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", UiTheme.SP_S)
	m.add_child(h)
	var rs: float = minf(REPAIR_RING if repair else SVC_RING, row_h - UiTheme.SP_XS)
	var ring := Control.new()
	ring.custom_minimum_size = Vector2(rs, rs)
	ring.size_flags_vertical = Control.SIZE_SHRINK_BEGIN if repair else Control.SIZE_SHRINK_CENTER
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.draw.connect(func() -> void:
		var cc: Vector2 = ring.size * 0.5
		ring.draw_arc(cc, rs * 0.48, 0.0, TAU, 32, ring_col, 1.5, true)
		if kind != &"":
			StatIcon.draw(ring, cc, rs * 0.24, kind, ring_col.lerp(Palette.TEXT_HI, 0.5)))
	h.add_child(ring)
	if repair:
		var wr := _wrench(ring_col)
		wr.custom_minimum_size = Vector2(rs, rs) * 0.56
		wr.position = (Vector2(rs, rs) - wr.custom_minimum_size) * 0.5
		ring.add_child(wr)
	var tv := VBoxContainer.new()
	tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	tv.add_theme_constant_override("separation", 0)
	h.add_child(tv)
	var t := BHqLook.text(word, Palette.display(), UiTheme.font_px(title_step), Palette.TEXT_HI)
	t.name = "Title"
	t.clip_text = true
	tv.add_child(t)
	var ln := BHqLook.text(line, Palette.body(), UiTheme.font_px(line_step), Palette.TEXT_HI if repair else Palette.TEXT_MID, repair)
	ln.name = "Line"
	ln.clip_text = not repair
	tv.add_child(ln)
	var pill := _pill(cost, why, repair, done_word)
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_price_only(pill, cost, why, not repair and done_word == "")
	if city and done_word != "":
		# B7: READY in the city's cyan
		var psb := (pill.get_theme_stylebox("panel") as StyleBoxFlat).duplicate() as StyleBoxFlat
		psb.border_color = BHqLook.cyan()
		pill.add_theme_stylebox_override("panel", psb)
		var rl: Label = pill.find_child("Price", true, false)
		if rl != null:
			rl.add_theme_color_override("font_color", BHqLook.cyan())
	if repair:
		tv.alignment = BoxContainer.ALIGNMENT_BEGIN
		tv.add_theme_constant_override("separation", UiTheme.SP_XS)
		pill.size_flags_horizontal = Control.SIZE_SHRINK_END
		tv.add_child(pill)
	else:
		h.add_child(pill)
	_grey_if(b, why)
	if not why.is_empty() and not why.has("need"):
		UiTip.note(b, BHqWhy.text(why))
	return b


## PTH1 HQ2: a city service as a paper sticker (the icon, the name, its line) with its price beside it in red pen, big and
## un-circled; a done service (READY) shows a big pen checkmark instead. The whole row is the button (`move`).
func _service_sticker(pv: VBoxContainer, word: String, line: String, kind: StringName, cost: int, move: String, why: Dictionary,
		done_word: String, row_h: float) -> Button:
	var b := _bare(move, word, Vector2(0, row_h))
	b.name = "Service_" + move.trim_prefix("shop:")
	pv.add_child(b)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.add_theme_constant_override("separation", UiTheme.SP_S)
	b.add_child(h)
	var outer := PanelContainer.new()
	outer.name = "Sticker"
	outer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var die := StyleBoxFlat.new()
	die.bg_color = Palette.STICKER_DIE_CUT
	die.set_corner_radius_all(PLATE_CORNER + PLATE_DIE)
	die.set_content_margin_all(PLATE_DIE)
	die.shadow_color = Color(Palette.INK, STICKER_DROP_A)
	die.shadow_size = 3
	die.shadow_offset = STICKER_DROP
	outer.add_theme_stylebox_override("panel", die)
	h.add_child(outer)
	var tag := PanelContainer.new()
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Palette.PAPER
	sb.border_color = Palette.INK
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(PLATE_CORNER)
	sb.content_margin_left = UiTheme.SP_S
	sb.content_margin_right = UiTheme.SP_S
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	tag.add_theme_stylebox_override("panel", sb)
	outer.add_child(tag)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", UiTheme.SP_S)
	tag.add_child(row)
	var isz: float = SVC_STICKER_ICON
	var ic := Control.new()
	ic.custom_minimum_size = Vector2(isz, isz)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.draw.connect(func() -> void: StatIcon.draw(ic, ic.size * 0.5, isz * 0.5, kind, Palette.INK))
	row.add_child(ic)
	var tv := VBoxContainer.new()
	tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_theme_constant_override("separation", 0)
	row.add_child(tv)
	var t := BHqLook.text(word, Palette.display(), UiTheme.font_px(SVC_TITLE_STEP), Palette.INK)
	t.name = "Title"
	t.clip_text = true
	tv.add_child(t)
	var ln := BHqLook.text(line, Palette.body(), UiTheme.font_px(SVC_LINE_STEP), Color(Palette.INK, SVC_LINE_INK_A))
	ln.name = "Line"
	ln.clip_text = true
	tv.add_child(ln)
	# the answer beside the sticker: the red pen price, or the pen checkmark when it is done
	var pen := Control.new()
	pen.name = "ServicePen"
	pen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pen.custom_minimum_size = SVC_PEN
	pen.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(pen)
	if done_word != "":
		pen.name = "ServiceReady"
		BCostPen.check(pen, SVC_PEN * 0.5, SVC_CHECK)
	else:
		pen.set_meta(&"price", cost)
		BCostPen.attach(pen, BCostPen.credit_text(cost), SVC_PEN * 0.5, 0.0, GreasePencilMark.Ink.CREDIT, SVC_PEN_STEP)
	if not why.is_empty() and not why.has("need") and done_word == "":
		outer.modulate.a = SVC_REFUSED_A  # a refused service (nothing to cool, HQ whole) is dimmed; its price stays
	_grey_if(b, why)
	if not why.is_empty():
		UiTip.note(b, BWorkshopScreen.needs_words(int(why["need"])) if why.has("need") else BHqWhy.text(why))
	return b


## CREW: the operatives as polaroids (the picked one lifted under the orange tape), their class / trait and state, the
## loadout chips, the picked file's own buys (the slot, restation, a talent pick), the ARCHIVE door.
func _build_crew(col: VBoxContainer) -> void:
	var c: BCampaignState = gs.c
	var pv := _frame(col, "CREW", tr("Crew"), PLATE_YELLOW, "", SLATE_EDGE, "a", true)
	var sc := _scroll()
	pv.add_child(sc)
	var inner := VBoxContainer.new()
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.add_theme_constant_override("separation", UiTheme.SP_XS)
	sc.add_child(inner)
	# the picked polaroid's tape stands above its card: room for it inside the scroll
	var tape_room := Control.new()
	tape_room.custom_minimum_size.y = TAPE_SIZE.y * 0.6
	tape_room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(tape_room)
	if c.crew.is_empty():
		inner.add_child(BHqLook.text(tr("No operatives yet."), Palette.body(), UiTheme.font_px(UiTheme.BODY), Palette.TEXT_MID))
	var sel: BOperativeState = _selected_op()
	var grid := GridContainer.new()
	grid.columns = 2
	# round 6: room for the tilt and lift between prints (they never overlap)
	grid.add_theme_constant_override("h_separation", UiTheme.SP_M)
	grid.add_theme_constant_override("v_separation", UiTheme.SP_M)
	inner.add_child(grid)
	for o in c.crew:
		grid.add_child(_polaroid(o, o == sel))
	# PTH1 HQ7: every place the crew has (crewPlaces): an empty one is a dotted outline holding a BOT icon
	for i in range(c.crew.size(), gs.roster_cap()):
		grid.add_child(_bot_slot(i))
	if sel != null:
		_build_bench_rows(inner, sel)
		_build_restation(inner, sel)
		_build_talents(inner, sel)
	# PNC1 (2.9): the ARCHIVE book left the crew panel for the foot of the screen (`_archive_book`)
	# M11HQ (HQ9): no RECRUIT door anywhere: recruiting is a netrun-complete reward (nreward)


## PNC1 (2.9): the ARCHIVE as a closed notebook parked at the bottom of the screen like the other books (only its top shows: the black
## band, the title box and the word; the rest is under the screen's edge). A press slides it up and the archive opens (the screen
## the BGame shows for `tab_requested`).
func _archive_book() -> void:
	var nb := ClosedNotebook.new(tr("ARCHIVE"), NotebookCoverArt.STYLE_ARCHIVE)
	nb.name = "Door_ARCHIVE"
	nb.fit(Vector2(ARCHIVE_BOOK_W, ARCHIVE_BOOK_H), ARCHIVE_WORD)
	nb.rotation_degrees = 0.0
	nb.pivot_offset = Vector2.ZERO
	UiTip.note(nb, tr("ARCHIVE"))
	nb.pressed.connect(func() -> void:
		nb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var up: Tween = Motion.run(&"pcn2_nb_rise", nb, ^"position:y", nb.position.y - (ARCHIVE_BOOK_H - archive_peek()))
		if up == null:
			tab_requested.emit(BWorkshopScreen.TAB_DOSSIER)
		else:
			up.finished.connect(func() -> void: tab_requested.emit(BWorkshopScreen.TAB_DOSSIER), CONNECT_ONE_SHOT))
	add_child(nb)
	_archive_nb = nb
	_place_archive()


## The height of the parked ARCHIVE book that shows over the screen's bottom edge.
static func archive_peek() -> float:
	return NotebookCover.parked_visible_h(ARCHIVE_BOOK_H)


## Parks the ARCHIVE book: centred under the workshop, its top archive_peek() px above the screen's bottom edge.
func _place_archive() -> void:
	if _archive_nb == null or not is_instance_valid(_archive_nb):
		return
	var ws: Control = _slots.get("WORKSHOP") as Control
	var cx: float = size.x * 0.5
	if ws != null and _body != null:
		cx = _body.position.x + ws.position.x + ws.size.x * 0.5
	_archive_nb.position = Vector2(roundf(cx - ARCHIVE_BOOK_W * 0.5), size.y - archive_peek() + ARCHIVE_SINK)


## PTH1 HQ7: an empty crew place: a dotted outline the size of a polaroid with a BOT icon (a robot head) in it.
func _bot_slot(i: int) -> Control:
	var c := Control.new()
	c.name = "BotSlot_%d" % i
	c.custom_minimum_size = POLAROID
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTip.note(c, tr("An empty place in the crew."))
	c.draw.connect(func() -> void:
		var ink: Color = Color(Palette.TEXT_MID, BOT_A)
		var r := Rect2(Vector2.ZERO, c.size).grow(-BOT_INSET)
		var corners: Array[Vector2] = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
		for j in 4:
			var a: Vector2 = corners[j]
			var b: Vector2 = corners[(j + 1) % 4]
			var n: int = maxi(2, int(a.distance_to(b) / (BOT_DASH + BOT_GAP)))
			for k in n:
				var t0: float = float(k) / float(n)
				c.draw_line(a.lerp(b, t0), a.lerp(b, t0 + BOT_DASH / a.distance_to(b)), ink, BOT_LINE, true)
		_draw_bot(c, c.size * 0.5, minf(c.size.x, c.size.y) * BOT_K, ink))
	return c


## A robot head centred on `at`, `u` px wide: the head, two eyes, a mouth grille, an antenna and ear bolts (the BOT icon).
func _draw_bot(c: CanvasItem, at: Vector2, u: float, ink: Color) -> void:
	var head := Rect2(at - Vector2(u * 0.5, u * 0.4), Vector2(u, u * 0.8))
	c.draw_rect(head, ink, false, BOT_LINE, true)
	for dx in [-0.22, 0.22]:
		c.draw_rect(Rect2(at + Vector2(u * dx - u * 0.07, -u * 0.18), Vector2(u * 0.14, u * 0.14)), ink)
	c.draw_line(at + Vector2(-u * 0.22, u * 0.18), at + Vector2(u * 0.22, u * 0.18), ink, BOT_LINE, true)
	c.draw_line(at + Vector2(0.0, -u * 0.4), at + Vector2(0.0, -u * 0.62), ink, BOT_LINE, true)
	c.draw_circle(at + Vector2(0.0, -u * 0.66), u * 0.05, ink)
	for sx in [-1.0, 1.0]:
		c.draw_rect(Rect2(at + Vector2(u * 0.5 * sx - (0.0 if sx > 0.0 else u * 0.08), -u * 0.1), Vector2(u * 0.08, u * 0.2)), ink)


## One door sticker: its tinted sticker with the icon, the word under it, the key in a box.
func _door(word: String, tab: String, kind: StringName, tint: Color, key: String) -> Button:
	var b := _bare("", word, DOOR_TILE)
	b.name = "Door_" + word.to_upper()
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(func() -> void: tab_requested.emit(tab))
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 1)
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	b.add_child(v)
	var st: Control = null
	if tab != BWorkshopScreen.TAB_DOSSIER:
		st = _sticker(DOOR_STICKER, tint.darkened(0.2), _stat_icon(kind, DOOR_ICON, Palette.PAPER))
	else:
		# PNA1 NB2: the ARCHIVE door is the archive's own sticker-bombed notebook cover (the tile takes the press)
		var nb := ClosedNotebook.new(word, NotebookCoverArt.STYLE_ARCHIVE)
		nb.name = "ArchiveCover"
		nb.fit(DOOR_COVER, DOOR_COVER_WORD)
		nb.rotation_degrees = 0.0
		nb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		nb.focus_mode = Control.FOCUS_NONE
		st = nb
	st.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(st)
	# A-197 (B7): the word under the sticker with its key in a keycap beside it
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", UiTheme.SP_XS)
	v.add_child(row)
	row.add_child(BHqLook.text(word, Palette.display(), UiTheme.font_px(UiTheme.BODY), Palette.TEXT_HI))
	if key != "":
		row.add_child(_keycap(key))
	return b


## An operative's polaroid (a button that opens the file): the white print with the bust (PortraitFeed with the round 39
## finish: rim light, class haze, scan lines), the callsign and level, the station chip (the real station), the class
## badge; the picked one lifted and tilted under the orange SELECTED tape with an orange glow. Under it: class . trait
## and the state.
func _polaroid(o: BOperativeState, picked: bool) -> Control:
	var c: BCampaignState = gs.c
	var holder := VBoxContainer.new()
	holder.add_theme_constant_override("separation", 0)
	# round 5: the print sits in a plain mount so its tilt and lift hold (a container resets rotation and scale)
	var mount := Control.new()
	mount.name = "Mount"
	mount.custom_minimum_size = POLAROID
	mount.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(mount)
	var b := _bare("", o.cs, POLAROID)
	b.name = "Crew_%d" % o.id
	b.size = POLAROID
	b.pivot_offset = POLAROID * 0.5
	b.rotation_degrees = PICKED_TILT if picked else REST_TILT
	if picked:
		b.scale = Vector2.ONE * PICKED_LIFT
	UiTip.note(b, crew_file_text(o))
	if gs.is_benched(o.id):
		b.modulate.a = BENCH_ALPHA  # PRS2: a benched operative's print is dimmed (it does not fight)
	var oid: int = o.id
	b.pressed.connect(func() -> void:
		picked_op = oid
		refresh())
	mount.add_child(b)
	var card := Control.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.draw.connect(func() -> void:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Palette.STICKER_DIE_CUT
		sb.set_corner_radius_all(2)
		sb.shadow_color = Color(SELECTED, 0.6) if picked else Color(Palette.INK, 0.6)
		sb.shadow_size = GLOW_HERO if picked else 4
		card.draw_style_box(sb, Rect2(Vector2.ZERO, card.size)))
	b.add_child(card)
	var photo := Control.new()
	photo.name = "Photo"
	photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	photo.clip_contents = true
	photo.position = Vector2(POLAROID_PAD, POLAROID_PAD)
	photo.size = POLAROID_PHOTO
	b.add_child(photo)
	var set_id: StringName = BHqLook.CLASS_BUST.get(o.cls.to_upper(), &"")
	if set_id != &"" and PortraitBust.has_class(set_id):
		var feed := PortraitFeed.new(set_id, StringName(o.cs), o.cs, PortraitFeed.Mode.IDLE)
		feed.name = "Feed"
		feed.chrome = false
		feed.size = POLAROID_PHOTO * 1.35
		feed.position = Vector2((POLAROID_PHOTO.x - feed.size.x) * 0.5, POLAROID_PHOTO.y - feed.size.y * 0.92)
		feed.set_finish(PORTRAIT_RIM, PORTRAIT_HAZE)
		photo.add_child(feed)
	else:
		photo.add_child(BHqLook.bust(o.cls, o.cs, POLAROID_PHOTO))
	var station: String = String(c.station_of(o.id))
	var at := _chip(BHqWhy.tr_fmt(TextDb.mark("AT %s"), [station.to_upper()]), Palette.PAPER)
	at.name = "Station"
	at.position = Vector2(POLAROID_PHOTO.x - 50.0, POLAROID_PHOTO.y - 14.0)
	b.add_child(at)
	var badge := Control.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.position = Vector2(POLAROID.x - BADGE_R * 1.4, POLAROID_PAD + BADGE_R * 1.6)
	badge.size = Vector2(BADGE_R, BADGE_R) * 2.0
	badge.pivot_offset = badge.size * 0.5
	badge.rotation_degrees = BADGE_TILT
	var tint: Color = BHqLook.class_color(o.cls)
	badge.draw.connect(func() -> void:
		var pts := PackedVector2Array()
		for i in 7:
			pts.append(Vector2(BADGE_R, BADGE_R) + Vector2.from_angle(PI / 6.0 + TAU * i / 6.0) * BADGE_R)
		badge.draw_colored_polygon(pts, Palette.STICKER_DIE_CUT)
		var inner := PackedVector2Array()
		for i in 7:
			inner.append(Vector2(BADGE_R, BADGE_R) + Vector2.from_angle(PI / 6.0 + TAU * i / 6.0) * (BADGE_R - 3.0))
		badge.draw_colored_polygon(inner, tint)
		StatIcon.draw(badge, Vector2(BADGE_R, BADGE_R), BADGE_R * 0.5, BHqLook.CLASS_ICON.get(o.cls.to_upper(), StatIcon.OPERATIVE), Palette.PAPER))
	b.add_child(badge)
	var name_row := HBoxContainer.new()
	name_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_row.position = Vector2(POLAROID_PAD, POLAROID_PAD + POLAROID_PHOTO.y + 2.0)
	name_row.size = Vector2(POLAROID_PHOTO.x, POLAROID_NAME_H)
	b.add_child(name_row)
	var nm := BHqLook.text(o.cs.to_upper(), Palette.display(), UiTheme.font_px(UiTheme.TITLE), Palette.INK)
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nm.clip_text = true
	name_row.add_child(nm)
	var lv := BHqLook.text(BHqWhy.tr_fmt(TextDb.mark("LV%d"), [o.lv]), Palette.display(), UiTheme.font_px(UiTheme.BODY), Palette.INK)
	lv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_row.add_child(lv)
	var tape := ColorRect.new()
	tape.name = "SelectedTape" if picked else "Tape"
	tape.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tape.color = Color(SELECTED, 0.92) if picked else Color(BHqLook.MANILA, TAPE_ALPHA * 0.8)
	tape.size = TAPE_SIZE if picked else TAPE_SIZE * Vector2(0.6, 0.8)
	tape.position = Vector2((POLAROID.x - tape.size.x) * 0.5, -tape.size.y * 0.5)
	tape.rotation_degrees = 2.0 if picked else -4.0
	b.add_child(tape)
	if picked:
		var tl := _centred(tr("SELECTED"), Palette.display(), UiTheme.font_px(UiTheme.CAPTION), Palette.INK)
		tl.size = TAPE_SIZE
		tape.add_child(tl)
	var trait_word: String = _talent_name(o.traits[0]) if not o.traits.is_empty() else ""
	var cls_line: String = _class_name(o.cls).to_upper() + ((" . " + trait_word.to_upper()) if trait_word != "" else "")
	# round 6: the class . trait line is printed on the card (inside its edge), fitted onto one line
	# (fitted once to the photo's width: a free label grows to its text, so it never refits to its own size)
	var cl := BHqLook.text(cls_line, Palette.display(), UiTheme.font_px(UiTheme.CAPTION), Palette.INK)
	cl.name = "Role"
	cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cl.autowrap_mode = TextServer.AUTOWRAP_OFF
	cl.clip_text = true
	_fit_name(cl, POLAROID_PHOTO.x)
	cl.position = Vector2(POLAROID_PAD, POLAROID_PAD + POLAROID_PHOTO.y + 2.0 + POLAROID_NAME_H)
	cl.size = Vector2(POLAROID_PHOTO.x, POLAROID_ROLE_H)
	b.add_child(cl)
	var lo := _loadout(o)
	holder.add_child(lo)
	if picked:
		lo.add_child(_slot_chip(o))
	return holder


## The loadout chips under a polaroid: each weapon the operative carries (its sticker, its stars).
func _loadout(o: BOperativeState) -> HFlowContainer:
	var f := HFlowContainer.new()
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.custom_minimum_size.x = POLAROID.x
	f.add_theme_constant_override("h_separation", 2)
	f.add_theme_constant_override("v_separation", 2)
	var ws: Array = []
	for k in o.starters:
		ws.append([String(k), 1])
	for kp in o.keep:
		ws.append([String(kp["k"]), int(kp.get("st", 1))])
	for w in ws:
		var h := HBoxContainer.new()
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_theme_constant_override("separation", 1)
		UiTip.note(h, _weapon_name(String(w[0])))
		var ic: Control = BHqLook.icon(gs.RK, String(w[0]), false, Vector2(LOADOUT_CHIP.y - 6.0, LOADOUT_CHIP.y - 6.0), Palette.PAPER)
		h.add_child(_sticker(Vector2(LOADOUT_CHIP.y + 4.0, LOADOUT_CHIP.y), _weapon_tint(String(w[0])), ic))
		h.add_child(_stars(int(w[1]), int(w[1]), STAR_PX * 0.8))
		f.add_child(h)
	return f


## A-197: the picked operative's weapon slot buy as a chip at the end of their loadout ("SLOT +1" and the price;
## outlined, locked when the cell is short; the shortfall and the slots bought are its tooltip).
func _slot_chip(o: BOperativeState) -> Button:
	var slots: int = int((gs.c.up["slots"] as Dictionary).get(o.id, 0))
	var why: Dictionary = gs.ws_why("slot", str(o.id))
	var b := _bare("ws:slot:%d" % o.id, BHqWhy.tr_fmt(TextDb.mark("WEAPON SLOT +1  (bought %d)"), [slots]), Vector2.ZERO)
	b.name = "SlotBuy"
	UiTip.note(b, BHqWhy.tr_fmt(TextDb.mark("weapon slot +1 for %s . %d bought"), [o.cs.to_upper(), slots]))
	var pill := _pill(gs.ws_slot_cost(), why, false)
	pill.custom_minimum_size.y = LOADOUT_CHIP.y
	var pl: Label = pill.find_child("Price", true, false)
	if pl != null:
		pl.text = BHqWhy.tr_fmt(TextDb.mark("SLOT +1  $%d"), [gs.ws_slot_cost()])
		pl.add_theme_font_size_override(&"font_size", UiTheme.font_px(UiTheme.CAPTION))
	b.add_child(pill)
	b.custom_minimum_size = pill.get_combined_minimum_size()
	_grey_if(b, why)
	return b


## The crew file in words (the polaroid's tooltip): callsign, level, class, traits, talents, weapons.
func crew_file_text(o: BOperativeState) -> String:
	var lines: PackedStringArray = PackedStringArray()
	lines.append("%s  %s" % [o.cs.to_upper(), BHqWhy.tr_fmt(TextDb.mark("LV%d"), [o.lv])])
	lines.append(_class_name(o.cls).to_upper())
	var tr_words: PackedStringArray = PackedStringArray()
	for k in o.traits:
		tr_words.append(_talent_name(String(k)))
	var tal_words: PackedStringArray = PackedStringArray()
	for k in o.tal:
		tal_words.append(_talent_name(String(k)))
	var ws: PackedStringArray = PackedStringArray()
	for k in o.starters:
		ws.append(_weapon_name(String(k)))
	for kp in o.keep:
		ws.append("%s %s" % [_weapon_name(String(kp["k"])), BHqLook.stars(int(kp.get("st", 1)))])
	var none: String = tr("none")
	lines.append(BHqWhy.tr_fmt(TextDb.mark("Traits: %s"), [", ".join(tr_words) if not tr_words.is_empty() else none]))
	lines.append(BHqWhy.tr_fmt(TextDb.mark("Talents: %s"), [", ".join(tal_words) if not tal_words.is_empty() else none]))
	lines.append(BHqWhy.tr_fmt(TextDb.mark("Weapons: %s"), [", ".join(ws) if not ws.is_empty() else none]))
	return "\n".join(lines)


func _build_talents(col: VBoxContainer, o: BOperativeState) -> void:
	if o.offers.is_empty():
		return
	var first: Array = o.offers[0]
	if gs.c.screen != BCampaignState.SCREEN_AFTER:
		col.add_child(BHqLook.text(BHqWhy.tr_fmt(TextDb.mark("%d talent offers wait for the next raid's aftermath."), [o.offers.size()]),
			Palette.body(), UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_MID, true))
		return
	col.add_child(BHqLook.text(tr("Pick a talent:"), Palette.display(), UiTheme.font_px(UiTheme.BODY), PICKED))
	if gs.wheel_on():  # PTT2b: the pick is made on the wheel
		var rec: Dictionary = gs.raid.op_record(o)
		var pb := Button.new()
		pb.text = tr("PICK TALENT")
		pb.name = "PickTalent_%d" % o.id
		pb.add_theme_stylebox_override("normal", _slab(false))
		pb.add_theme_stylebox_override("hover", _slab(true))
		_bevel_on(pb)
		pb.add_theme_font_override("font", Palette.display())
		pb.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.CAPTION))
		pb.pressed.connect(func() -> void:
			TalentPickPanel.open(self, gs.RK, rec, func(id: String) -> bool: return gs.cell != null and not gs.cell.bench_of(id).is_empty(), TalentWheel.sheet_full_of(gs.cc),
				func(m: String) -> void: intent.emit(m)))
		col.add_child(pb)
		return
	for i in first.size():
		var x: Dictionary = first[i]
		col.add_child(_row_button(_talent_name(String(x["k"])), "talent:%d@%d" % [o.id, i]))


## The picked operative's legal restation moves (`station:OP@DEST:free|heat|cr`), one button each so the Heat price has a
## control too (they sat on the map's safehouse panel; the map only navigates now).
## PRS2: the picked operative's bench / active switch and SELL (with its price), as rows of the crew file; a refused one is shown
## greyed (the rules' own check). Moves `bench:ID`, `field:ID`, `sell:ID`.
func _build_bench_rows(col: VBoxContainer, o: BOperativeState) -> void:
	var benched: bool = gs.is_benched(o.id)
	col.add_child(BHqLook.text("%s: %s" % [o.cs, tr("ON THE BENCH") if benched else tr("ACTIVE IN RAIDS")], Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), PICKED))
	var cm: String = "field" if benched else "bench"
	var sw: Button = _row_button(tr("BRING INTO THE RAID CREW") if benched else tr("SIT OUT (BENCH)"), "%s:%d" % [cm, o.id])
	sw.disabled = not gs.crew_why(cm, str(o.id)).is_empty()
	col.add_child(sw)
	var sl: Button = _row_button("%s %s (+%d)" % [tr("SELL"), o.cs, gs.sell_price(o)], "sell:%d" % o.id)
	sl.disabled = not gs.crew_why("sell", str(o.id)).is_empty()
	col.add_child(sl)


func _build_restation(col: VBoxContainer, o: BOperativeState) -> void:
	if not gs.stationing():
		return
	var dests: Array = [BCampaignState.HQ]
	dests.append_array(gs.claimed_ids())
	var any: bool = false
	for d in dests:
		for pi in STATION_PAYS.size():
			var pay: String = STATION_PAYS[pi]
			if not gs.station_why(o, String(d), pay).is_empty():
				continue
			var price: String = tr("free")
			if pi == 1:
				price = BHqWhy.tr_fmt(TextDb.mark("Heat +%d"), [gs.K.lv("restationHeat")])
			elif pi == 2:
				price = BHqWhy.tr_fmt(TextDb.mark("%d credits"), [gs.restation_credits()])
			if not any:
				any = true
				col.add_child(BHqLook.text(BHqWhy.tr_fmt(TextDb.mark("RESTATION %s"), [o.cs]), Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), PICKED))
			col.add_child(_row_button(BHqWhy.tr_fmt(TextDb.mark("TO %s (%s)"), [String(d), price]), "station:%d@%s:%s" % [o.id, String(d), pay]))


## A plain row button of the crew file (restation, a talent pick) in the frame's glass.
func _row_button(words: String, move: String) -> Button:
	var b := Button.new()
	b.text = words
	b.set_meta("words", words)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.clip_text = true
	b.add_theme_stylebox_override("normal", _slab(false))
	b.add_theme_stylebox_override("hover", _slab(true))
	_bevel_on(b)
	b.add_theme_font_override("font", Palette.display())
	b.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.CAPTION))
	b.pressed.connect(func() -> void: intent.emit(move))
	buttons[move] = b
	return b


func _move_words(move: String) -> String:
	var b: Button = buttons.get(move)
	if b == null:
		return move
	return String(b.get_meta("words")) if b.has_meta("words") else b.text
