class_name ShopC2Look
extends Resource
## r5 (designer pick C2, the street stall: critic/alts/shop/alt_C2.png): the art look of the MAINFRAME stall's pieces on
## SC6a's seams, as one config resource (content/config/shop_c2_look.tres; a view never writes it). Screen-specific: the
## shared panel kit waits for the cohesion pass, and the clerk's glass panel keeps build's look until then (A-181).
## The sign stays BLUE (A-177; MainframeFacade, untouched here); red is reserved, so nothing here is red. Sizes are game
## px in the 1280 x 720 frame. View only.

const PATH := "res://content/config/shop_c2_look.tres"

@export_group("Counter")
## The counter under the deck roll (SeamCounter): its face (top and foot inks), the steel lip along its top (px, ink,
## the light on its edge), the rivets along the lip (px, pitch, ink, their light), and the faint brushed lines on the
## face (count, ink).
@export var counter_top: Color = Palette.NO_TINT
@export var counter_foot: Color = Palette.NO_TINT
@export var lip_px: float = 10.0
@export var lip_ink: Color = Palette.NO_TINT
@export var lip_light: Color = Palette.NO_TINT
@export var rivet_px: float = 2.5
@export var rivet_pitch: float = 96.0
@export var rivet_ink: Color = Palette.NO_TINT
@export var rivet_light: Color = Palette.NO_TINT
@export var brush_lines: int = 18
@export var brush_ink: Color = Palette.NO_TINT

## How far the counter goes on past its own rect, right and down (px): to the window's edges, whatever the page leaves free. And the light that lies on
## it: per pool x, y and half width of the counter's own (shares of its width; y of its height), and its colour (alpha = strength).
@export var counter_past: Vector2 = Vector2.ZERO
@export var pools: Array[Vector3] = []
@export var pool_inks: PackedColorArray = PackedColorArray()

@export_group("Roll")
## The deck's sticker roll (DeckRoll): the backing paper, the curl's shade at its top and foot (px, ink), the
## perforation between its two rows (dash, gap px, ink), and the roll's core shade at its left end (px, ink).
@export var roll_paper: Color = Palette.NO_TINT
@export var roll_curl_px: float = 8.0
@export var roll_curl: Color = Palette.NO_TINT
@export var perf_dash: float = 5.0
@export var perf_gap: float = 4.0
@export var perf_ink: Color = Palette.NO_TINT
@export var core_px: float = 14.0
@export var core_shade: Color = Palette.NO_TINT
## The selected sticker's cell: a soft wash (no box line; CO2 batch 1: alpha 0, the sticker's pencil loop is the one selection mark).
@export var pick_wash: Color = Palette.NO_TINT

@export_group("Hangers")
## A sample card hung on the pegboard: the peg (px, ink, light), the string's ink and px and how far above the card the
## peg stands (px), and the punched hole (px, its grommet's ink and px, how far below the card's top).
@export var peg_px: float = 5.0
@export var peg_ink: Color = Palette.NO_TINT
@export var peg_light: Color = Palette.NO_TINT
@export var string_ink: Color = Palette.NO_TINT
@export var string_px: float = 1.5
@export var string_drop: float = 18.0
@export var hole_px: float = 5.0
@export var hole_ink: Color = Palette.NO_TINT
@export var grommet_ink: Color = Palette.NO_TINT
@export var grommet_px: float = 2.0
@export var hole_below: float = 10.0

@export_group("Action strip")
## The selected sticker's action strip: a paper strip laid on the counter (its stock, edge, shadow offset and ink) with
## a strip of tape at each end (size, ink, tilt in degrees).
@export var strip_paper: Color = Palette.NO_TINT
@export var strip_edge: Color = Palette.NO_TINT
@export var strip_shadow: Color = Palette.NO_TINT
@export var strip_shadow_offset: Vector2 = Vector2(3, 4)
@export var strip_tape: Vector2 = Vector2(34, 14)
@export var strip_tape_ink: Color = Palette.NO_TINT
@export var strip_tape_tilt: float = 8.0

static var _shared: ShopC2Look = null


## The shared look (loaded once).
static func shared() -> ShopC2Look:
	if _shared == null:
		_shared = load(PATH) as ShopC2Look
	return _shared
