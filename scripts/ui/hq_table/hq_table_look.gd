class_name HqTableLook
extends Resource
## Look of HQ as a table of notebooks (docs/storyboards/HQ_TABLE.md). Pixels are those of a 1280 x 720 screen, turns are degrees. The four
## books stand in one order everywhere: /root, ROSTER, ARCHIVE, WAR CHEST.

## The screen the numbers are for.
@export var area := Vector2(1280, 720)

@export_group("Books")
@export var titles := PackedStringArray(["/root", "ROSTER", "ARCHIVE", "WAR CHEST"])
## Where the middle of each closed book lies, how far it is turned and how large it is.
@export var places := PackedVector2Array([Vector2(640, 494), Vector2(362, 431), Vector2(640, 270), Vector2(918, 431)])
@export var turns := PackedFloat32Array([0.0, -37.0, 0.0, 37.0])
@export var sizes := PackedVector2Array([Vector2(310, 432), Vector2(292, 408), Vector2(292, 408), Vector2(292, 408)])
## The books from left to right, for the keys 1 to 4.
@export var reading := PackedInt32Array([1, 2, 0, 3])
## The order in which they are laid down, the lowest first.
@export var stack := PackedInt32Array([2, 1, 3, 0])

## BACK: free of the books, open and closed; the size of its letters.
@export var back_at := Rect2(18, 650, 82, 40)
@export var back_px := 20.0

@export_group("Title box")
## One box for all: its size, how far under the cover's top edge it sits, and the size of the letters.
@export var box := Vector2(204, 84)
@export var box_down := 26.0
@export var title_px := 46
## How steeply each title climbs; a climbing title is lettered this much smaller.
@export var climbs := PackedFloat32Array([0.0, 0.0, 0.0, 12.0])
@export_range(0.0, 1.0) var climb_letters := 0.78
## The "/" of /root: how far it leans to the right from foot to head, how high and how thick it is (shares of the letters' size).
@export var slash := Vector3(0.5, 1.5, 0.17)

@export_group("Wheel on /root")
## The middle of the wheel down the cover, its radius and its hub (shares of the cover's height, width and of the radius).
@export_range(0.0, 1.0) var wheel_down := 0.605
@export_range(0.0, 0.5) var wheel_radius := 0.44
@export_range(0.0, 1.0) var hub := 0.37
@export var hub_px := 21
## The hub radius `hub_px` is meant for: the letters grow with the wheel.
@export var hub_at := 45.0
## The stencil on a wedge: its size and how far out it sits (shares of the radius).
@export_range(0.0, 1.0) var stencil := 0.33
@export_range(0.0, 1.0) var stencil_out := 0.69
## The paint of each doctrine: six colours, two doctrines each, the stencil tells them apart.
@export var paint_of := {"discipline": "blue", "ghost": "violet", "hardline": "amber", "leak": "teal", "open_source": "lime", "scorched": "orange",
	"entrench": "blue", "early_warning": "violet", "supply_lines": "amber", "black_budget": "teal", "deep_bench": "lime", "safehouse": "orange"}
## What a free place glows in under the pointer while a piece is held: the colour of its paint, and how strongly.
@export var paint_glow: Dictionary[String, Color] = {}
@export_range(0.0, 1.0) var glow := 0.62
## How many places the painted wheel has.
@export var wheel_places := 8
## The painted wedges (tools/hq_table/bake_wedges.gd): where the wheel's middle lies in each picture, and the wheel's radius there.
@export var wedge_middle := Vector2(170, 420)
@export var wedge_radius := 372.0
@export var wheel_ink: Color
@export var wheel_paper: Color
## The chalk between two places; it is thick where the two do not touch on the rules' wheel.
@export var wheel_line: Color
@export var wheel_marble: Color
## What is left of the light on a cracked wedge: its doctrine is off until it is mended.
@export_range(0.0, 1.0) var cracked_light := 0.45
## REPAIR: its size, and how far its middle lies from the cover's lower right corner.
@export var repair := Vector2(112, 38)
@export var repair_in := Vector2(62, 27)

## How near the pointer must be to a thick line to be told why it is thick (px).
@export var line_near := 9.0

@export_group("Open /root")
## The open wheel's radius and its middle on the left page (shares of the page's width and height).
@export_range(0.0, 0.5) var open_wheel := 0.45
@export_range(0.0, 1.0) var open_wheel_down := 0.425
## REPAIR on the open page: its middle down the page, and where the price stands from there.
@export_range(0.0, 1.0) var open_repair_down := 0.885
@export var open_repair := Vector2(210, 58)
@export var open_repair_px := 42.0
@export var price_from := Vector2(130, 0)
## The rows on the right page: where they start, how far apart they are, the piece, and the words beside it.
@export var rows_at := Vector2(34, 92)
@export var row_offer := 158.0
## Those on the wheel share the page: a row is at least and at most so high, its piece so much of it.
@export var row_ours := 84.0
@export var row_ours_most := 150.0
@export_range(0.0, 1.0) var piece_ours := 0.86
@export var piece := Vector2(140, 140)
## What brings the next one: under them, from the foot of the page up.
@export var next_px := 18
@export var next_row := 30.0
@export var next_foot := 24.0
## The doctrines still to be won, in pencil: the room of one, its sign, its letters, how dark, the space above them.
@export var sketch := Vector2(146, 76)
## And how high one may grow where there is room.
@export var sketch_most := 104.0
@export var sketch_sign := 46.0
@export var sketch_px := 15
@export_range(0.0, 1.0) var sketch_ink := 0.9
@export var sketch_gap := 10.0
@export var piece_turns := PackedFloat32Array([-5.0, 3.0, -2.0, 4.0, -4.0, 2.0])
@export var words_gap := 18.0
@export var name_px := 22
@export var rule_px := 16
@export var head_px := 26
@export var head_at := Vector2(34, 30)

@export_group("Open WAR CHEST")
## The stickers that turn the leaves, at the head of the right page beside its spine: the room they share, clear of the signs of PAUSE, HQ and CREW.
@export var leaf_tabs_wide := 262.0
@export var leaf_tab := Vector2(130, 40)
@export var leaf_tab_y := 24.0
@export var chest_head := Vector2(34, 66)
## Where the rows start, how far apart they are, and where the middle of their sticker stands.
@export var chest_top := 104.0
@export var chest_row_device := 76.0
@export var chest_row_hq := 104.0
@export var crew_row := 96.0
## Our people on POSTS: how wide a photo is with one, two and three beside each other, how high somebody is with name and place in photo widths, and the
## room under that.
@export var post_photos := PackedFloat32Array([232.0, 164.0, 114.0])
@export var post_high := 1.66
@export var post_under := 24.0
## The places on POSTS: a ticket's left end and width, how high it is at most, the room under it; so many rows are filled with places to take next.
@export var post_card_x := 26.0
@export var post_card_wide := 478.0
@export var post_card := 94.0
@export var post_gap := 9.0
@export var post_rows := 5
## In a ticket: the stub with the sign, the room beside words, where the photos of those there start, how wide, how high in widths, as a share of the
## ticket, how many at most and from one to the next; the size of a small sign.
@export var post_stub := 62.0
@export var post_pad := 10.0
@export var post_face_x := 296.0
@export var post_face_low_x := 264.0
@export var post_face := 58.0
@export var post_face_tall := 1.14
@export var post_face_high := 0.74
@export var post_faces := 4
@export var post_face_step := 16.0
## In a ticket: the middle of its stickers, how far HEAT and GO stand apart in ticket heights, and, in one lower than `post_low`, beside each other in px;
## what it costs, or why nobody can go, from the middle of GO.
@export var post_buy_x := 422.0
@export var post_buy_apart := 0.46
@export var post_low := 70.0
@export var post_beside := Vector2(-58, 10)
@export var post_price := 50.0
## What a place does in a raid with somebody there, by its kind (the raid's own rules, `docs/GDD.md` 7.3), and what is said of our HQ.
@export var post_says: Dictionary[String, String] = {}
@export var post_turns := PackedFloat32Array([-2.0, 1.4, -0.8, 2.2])
@export var chest_buy_x := 360.0
@export var chest_icon := Vector2(44, 44)
@export var buy := Vector2(124, 42)
@export var buy_px := 21.0
@export var buy_price := Vector2(84, 0)
## The weapons on post-its.
@export var notes_at := Vector2(24, 104)
@export var notes_across := 4
@export var note := Vector2(108, 52)
@export var note_step := Vector2(117, 60)
@export var note_px := 15
@export var note_mark := 6.0
@export var big_note := Vector2(300, 190)
@export var star_box := Vector2(100, 46)
@export var offers_at := Vector2(34, 152)
@export var offers_across := 3
@export var offer := Vector2(136, 104)
@export var offer_price := Vector2(0.72, 0.8)
@export var offer_step := Vector2(152, 122)
@export_range(0.0, 1.0) var sold_ink := 0.45
## The pieces for one raid: how much larger than in the raid's hand, how far apart the cards lie, where the price stands from a card's corner.
@export var piece_grow := 1.45
@export var piece_step := Vector2(148, 194)
@export var piece_price := Vector2(46, 150)
## What is bought lies in its place on the right page: where the places start, from the roadblocks to the traps, and the word over a row from its places.
@export var places_at := Vector2(56, 140)
@export var places_row := 224.0
@export var places_word := -32.0
## Why something cannot be bought, once for its whole sort, under the offers; a price nobody can pay now is in grey pen, so large.
@export var why_at := Vector2(34, 556)
@export var why_row := 28.0
@export var price_grey_px := 26
## The raid upgrades we carry as patches of cloth: where they start, how far apart, how large, how askew.
@export var patches_at := Vector2(40, 116)
@export var patches_across := 2
@export var patch_step := Vector2(214, 246)
@export var patch := Vector2(176, 152)
@export var patch_turns := PackedFloat32Array([-2.0, 1.6, 1.2, -1.8])
@export var patch_seam := 9.0
@export_range(0.0, 1.0) var patch_weave := 0.3
@export var patch_sign := 44.0
@export_range(0.0, 1.0) var patch_sign_down := 0.41
## A stitch for a rank: how long and thick, the gap between two, how far over the lower edge.
@export var patch_stitch := Vector2(38, 11)
@export var patch_stitch_gap := 12.0
@export var patch_stitch_up := 28.0
## What each raid upgrade does, in a handful of words under its patch; the whole rule is on the note under the mouse.
@export var patch_says: Dictionary[String, String] = {}
@export var patch_says_px := 16
## Every patch but the newest is this much quieter.
@export_range(0.0, 1.0) var patch_quiet := 0.38
## What the city does for HQ, each on a card: where the first starts, to the next, the card, the free paper in it, its tape.
@export var services_at := Vector2(62, 146)
@export var service_row := 262.0
@export var service := Vector2(376, 104)
@export var service_pad := Vector2(20, 18)
@export var service_tape := 84.0
## Under the strokes, for the words of the raid line; a stroke's thickness in its room.
@export var service_foot := 16.0
@export var service_stroke := 0.66

@export_group("Desk")
## The table is old wood. The light on it, and while a book is open; how much darker its corners are; how much finer than the layout it is drawn.
@export var top_level: Vector2 = Vector2(1.0, 0.65)
@export_range(0.0, 1.0) var top_corners := 0.35
@export var top_fine := 1.5
## From the darkest tone to the lightest, the ink, the two tones of a burn, what a glass left.
@export var wood_tones: PackedColorArray
@export var wood_ink: Color
@export var wood_burn: PackedColorArray
@export var wood_stain: Color
## Where a few of our words and stickers are on it, and how many at each place.
@export var tags_at: PackedVector2Array
@export var tags_each := 4
## A book's shadow on it: how wide, how strong, how far off.
@export var top_shade_px := 30
@export_range(0.0, 1.0) var top_shade := 0.55
@export var top_shade_at := Vector2(6, 14)

@export_group("Carvings")
## Our signs as straight cuts: two points for each, from -1 to 1, y down. Redraw one here; a curve cannot be cut.
@export var carved_shapes: Dictionary[String, PackedVector2Array] = {}
## Where each is: the middle, half its height, its turn in degrees, and how fresh it is (0 worn and full of dirt, 1 cut today).
@export var carved: Array[Dictionary] = []
## A cut: its width at the deepest, how far beside it its lit edge lies, where that edge is (the light comes from the upper left, as for the books'
## shadows, and reaches the far wall), the wood under the surface.
@export var cut_wide := 6.4
@export var cut_edge := 2.0
@export var cut_light := Vector2(0.45, 0.9)
@export var cut_pale: Color
## What makes one cut different from the next, taken in turn: how far the knife ran on (shares of its length), how deep it went, and where along it the
## wood splintered (0: nowhere). Every so many cuts one is cut twice.
@export var cut_runs_on := PackedFloat32Array([0.09, 0.02, 0.13, 0.05, 0.0, 0.11, 0.04])
@export var cut_depths := PackedFloat32Array([1.0, 0.6, 0.85, 0.45, 0.95, 0.7, 0.35, 0.8])
@export var cut_splinters := PackedFloat32Array([0.3, 0.0, 0.82, 0.55, 0.0, 0.2, 0.68, 0.0, 0.42, 0.9, 0.0])
@export var cut_twice := 4
## A stroke for each raid held off: where they start, from one to the next, how high, how many at most.
@export var tally_at := Vector2(34, 560)
@export var tally_step := 11.0
@export var tally_high := 38.0
@export var tally_most := 15


## The light on the table.
func level(book_open: bool) -> float:
	return top_level.y if book_open else top_level.x


@export_group("Strips")
## The pieces of paper tape with the numbers: where the row starts, the gap, the height, the letters, and how askew each lies.
@export var strips_at := Vector2(18, 12)
@export var strip_gap := 14.0
## Beside an open book they stand one below the other: where, how far apart, and how large.
@export var strips_beside := Vector2(5, 96)
@export var strips_down := 46.0
@export_range(0.0, 1.0) var strips_small := 0.72
@export var strip_high := 38.0
@export var strip_px := 24
## How askew a new one lies when a number changes.
@export var strip_askew := 1.8
@export var strip_tape: Color
@export var strip_edge: Color
@export var strip_ink: Color
@export var strip_turns := PackedFloat32Array([-1.0, 0.8, -0.6, 1.0])

@export_group("Picking up")
## How far a book under the pointer lifts, and how much larger it is then.
@export var lift := 10.0
@export var lift_grow := 0.03
## Where a picked book comes to lie upright before it opens.
@export var open_at := Vector2(640, 372)
