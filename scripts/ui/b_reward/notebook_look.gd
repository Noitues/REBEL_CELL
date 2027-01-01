class_name NotebookLook
extends Resource
## Reward A2 "one page at a time" (designer pick 2026-11-17; critic/alts/reward_n alt_A2*.png, ALTS.md A2): the look of
## the loot notebook the room rewards are laid in, as one config resource (content/config/notebook_look.tres; a view
## never writes it). Art owns the material and the light; build's SC5b owns the layout (which page holds what, where
## the stickers and controls stand), reading the book's geometry from here. Sizes are game px in the 1280 x 720 frame
## (the concept's 1920 x 1080 x 2/3). Colours are the concept's inks (alt_d2nb.py).
## Fonts (assets/fonts/): marker lettering is Permanent Marker (`Palette.hand()`, FONT_HAND: names, costs, controls,
## stamps, the pocket's count); rules text is IBM Plex Sans Condensed Regular / Medium (`Palette.body()` /
## `Palette.body_medium()`, the [bracketed] numbers in Medium on a highlighter swipe); the small print-hand labels
## (rarity, "#n", "next page", partners) are Permanent Marker at `label_px`: RC Wax is grease pencil only (fonts
## README, ART_BIBLE v2 §2.9).

const PATH := "res://content/config/notebook_look.tres"

@export_group("Book")
## The open book (cover included) in the frame, the gutter's x in the book, the pages' inset from the cover's edge,
## and the corner radius of the boards.
@export var book_rect: Rect2 = Rect2(-40, 67, 1080, 686)
@export var gutter_x: float = 467.0
## Each page stops this far short of the gutter (the spine's cloth shows between them).
@export var gutter_gap: float = 9.3
@export var page_inset: Vector2 = Vector2(12, 11)
@export var corner_r: float = 8.0
## The fore-edge's stack of pages under each page (layers, px apart, the lightest colour, the step darker per layer).
@export var stack_layers: int = 5
@export var stack_step: float = 0.6
@export var stack_color: Color = Palette.NO_TINT
@export var stack_darken: float = 0.04
## The book's drop shadow on the desk.
@export var shadow_color: Color = Palette.NO_TINT
@export var shadow_offset: Vector2 = Vector2(7, 16)
@export var shadow_blur: float = 17.0

@export_group("Cover")
@export var marble_path: String = "res://assets/ui/notebook/marble.png"
@export var marble_px: float = 340.0
@export var marble_k: float = 0.92
@export var cloth_path: String = "res://assets/ui/notebook/cloth.png"
@export var cloth_px: float = 64.0
@export var spine_color: Color = Palette.NO_TINT
@export var spine_w: float = 35.0
@export var edge_burn: float = 0.35
@export var edge_reach: float = 10.0

@export_group("Page")
@export var paper: Color = Palette.NO_TINT
@export var grain_path: String = "res://assets/ui/notebook/paper_grain.png"
@export var grain_px: float = 256.0
@export var grain_k: float = 0.35
## r3: a second, coarser grain octave (the fibres; the same texture turned and scaled) and its strength.
@export var grain2_px: float = 610.0
@export var grain2_k: float = 0.18
## r3: the outer corners (top and foot at the fore-edge) lift in a small curl: the fold's run along each edge (px),
## the flap's shade, the next page's shade under it, and the soft shadow the flap casts (px, strength).
@export var curl_px: float = 26.0
@export var curl_flap_shade: float = 0.07
@export var curl_under_shade: float = 0.10
@export var curl_shadow_px: float = 7.0
@export var curl_shadow_k: float = 0.16
@export var rule_color: Color = Palette.NO_TINT
@export var rule_first: float = 64.0
@export var rule_pitch: float = 21.333
@export var rule_px: float = 1.0
@export var margin_color: Color = Palette.NO_TINT
@export var margin_x: float = 38.7
@export var margin_gap: float = 2.7
@export var margin_px: float = 1.2

@export_group("Light")
## The concept's light2: the gutter's shade and its reach (px), the far shade, the page's bulge and fore-edge fall-off,
## the warm lamp (centre and radii in book px, strength, tint) and the vignette (centre, radii, strength).
@export var gutter_shade: float = 0.30
@export var gutter_reach: float = 31.0
@export var gutter_far: float = 113.0
@export var bulge_k: float = 0.045
@export var edge_k: float = 0.07
@export var lamp: Vector2 = Vector2(507, 27)
@export var lamp_radius: Vector2 = Vector2(733, 600)
@export var lamp_k: float = 0.06
@export var lamp_tint: Color = Palette.NO_TINT
@export var vignette_center: Vector2 = Vector2(687, 317)
@export var vignette_radius: Vector2 = Vector2(547, 347)
@export var vignette_k: float = 0.10

@export_group("Inks")
## The pen (marker black-blue), the red pen, the green pen, the grey pen (print-hand labels), the yellow highlighter,
## the acid selection, the cyan control (FLIP), and the rarity inks (common / uncommon / rare).
@export var pen: Color = Palette.NO_TINT
## CO2 batch 2: the red pen is for HARM marks only (a threat, an enemy); notes, stamps and the deck total use `pen`.
@export var red_pen: Color = Palette.NO_TINT
@export var green_pen: Color = Palette.NO_TINT
@export var grey_pen: Color = Palette.NO_TINT
@export var highlight: Color = Palette.NO_TINT
@export var acid: Color = Palette.NO_TINT
## CO2 (red is reserved; the claim is cell_turf): the paper ink of the Cell's turf, Palette.CELL_TURF at a lower value
## (same hue) so a stamp on cream paper reads (cell_turf itself is ~1:1 on the paper).
@export var turf_paper_ink: Color = Palette.NO_TINT
@export var cyan: Color = Palette.NO_TINT
@export var rarity_inks: Dictionary = {}

@export_group("Lettering")
## Marker px for a page head, a sticker caption name, a control; the print-hand label px; the body rules px.
@export var head_px: int = 23
@export var name_px: int = 20
@export var control_px: int = 17
@export var label_px: int = 11
## r4 (readability): the floor for a print-hand label's px on a page (frame px; 11 is about 16 at 1080p), and the marker weight added to it (an outline
## in its own ink, px) so the thin hand reads.
@export var label_min_px: int = 11
## r4: the soft grey print-hand ink is drawn this darker ink on a page (contrast).
@export var label_ink: Color = Palette.NO_TINT
@export var label_weight_px: int = 1
@export var body_px: int = 14

@export_group("Marks")
## Felt-tip marks (hand box, underline, circle): stroke px, the wobble (px) and the corners' overshoot (px).
@export var mark_px: float = 2.6
@export var mark_wobble: float = 1.7
@export var mark_overshoot: float = 4.0
## The circle round "unbanked until a rack": its pad round the words and how far round it goes (turns).
@export var circle_pad: Vector2 = Vector2(13, 9)
@export var circle_turns: float = 1.12

@export_group("Stamps")
## Hand-lettered stamps: px, tilt (degrees), the box stroke, the ink breakup (grunge texture, px, strength, pooling),
## and each stamp word's ink ("ink" = the pen, "green", "turf" = turf_paper_ink, the Cell's claimed mark in cell_turf's hue; "red" only
## for HARM. CO2 batch 1: red is reserved, so no stamp word is red).
@export var stamp_px: int = 20
@export var stamp_tilt: float = -6.0
@export var stamp_box_px: float = 2.4
@export var stamp_pad: Vector2 = Vector2(10, 5)
@export var grunge_path: String = "res://assets/ui/notebook/stamp_grunge.png"
@export var grunge_px: float = 120.0
@export var grunge_k: float = 0.55
@export var pool_k: float = 0.18
@export var stamp_inks: Dictionary = {}
## r3: how far the page head's stamp runs past the page's outer edge (px; the stamp was struck over the edge).
@export var stamp_overhang: float = 22.0
## r3: a long stamp word (ROUTER CLEARED) is lettered smaller to keep within this width (px of lettering), down to
## `stamp_min_px`, so the stamp clears the page head's title.
@export var stamp_max_w: float = 215.0
@export var stamp_min_px: int = 18
## r4: the stamp's ink pulled toward grey (0: full red) so the page's pick reads first.
@export var stamp_mute: float = 0.0
## r3: the stamp's inner rule (a second, thinner box this far inside the first; 0: none).
@export var stamp_inner_px: float = 4.0

@export_group("Halo")
## The one selection halo: its pad round the target, the core line, the glow's reach and alpha, the corner radius,
## and the Motion entry it breathes with.
@export var halo_pad: float = 14.0
@export var halo_core_px: float = 2.5
@export var halo_glow_px: float = 10.0
@export var halo_glow_a: float = 0.75
@export var halo_corner_r: float = 10.0
@export var halo_motion: StringName = &"select_ring_pulse"

@export_group("Sticker")
## r3 (critic reward_ig2): a program sticker on the page as vinyl: its die-cut white border (a multiple of the hand's),
## the soft shadow it lays on the paper (ink, offset, blur px, passes), its resting tilt and the deterministic jitter
## round it (degrees, from the card key), and how far the selected one lifts (px; its shadow grows with it). The
## selected sticker carries the acid halo on its own die-cut outline (halo core / glow / alpha above), no box.
@export var sticker_border_k: float = 1.7
@export var sticker_shadow: Color = Palette.NO_TINT
@export var sticker_shadow_offset: Vector2 = Vector2(3, 6)
@export var sticker_shadow_blur: float = 8.0
@export var sticker_shadow_passes: int = 5
@export var sticker_tilt: float = -2.0
@export var sticker_tilt_jitter: float = 3.5
@export var sticker_lift_px: float = 8.0
## r4 (pick first read): the selected sticker drawn this much larger and turned this much more (degrees).
@export var sticker_pick_scale: float = 1.15
@export var sticker_pick_tilt: float = -4.0
## r4: the vinyl's thickness (the die-cut edge's side, px below it, its shade) and the bevel's light on its top rim.
@export var sticker_thick_px: float = 3.0
@export var sticker_side_shade: float = 0.28
@export var sticker_bevel: Color = Palette.NO_TINT

@export_group("Deck pocket")
## The kraft library pocket glued into the log page: its stock (texture, px, the light and dark kraft), its size, the
## mouth's notch shade, the deck stickers' backs peeking out (count, their two stocks, their edge), the count's marker
## px (DECK, the sum, the new total).
@export var kraft_path: String = "res://assets/ui/notebook/kraft.png"
@export var kraft_px: float = 170.0
@export var kraft_light: Color = Palette.NO_TINT
@export var kraft_dark: Color = Palette.NO_TINT
@export var pocket_size: Vector2 = Vector2(153, 113)
@export var pocket_shoulder: float = 9.0
@export var notch_shade: Color = Palette.NO_TINT
@export var peek_count: int = 7
@export var peek_size: Vector2 = Vector2(45, 40)
@export var peek_rise: Vector2 = Vector2(24, 17)
@export var peek_stock: Color = Palette.NO_TINT
@export var peek_stock_alt: Color = Palette.NO_TINT
@export var peek_edge: Color = Palette.NO_TINT
@export var pocket_head_px: int = 29
@export var pocket_sum_px: int = 24
@export var pocket_total_px: int = 35
@export var pocket_tilt: float = -1.0
## r3: the pocket as a prop: the deck stickers standing in it are die-cut vinyl (their inks in turn, the white border
## px, the turn jitter in degrees), the pocket's shadow on the page (ink, offset), the stitching down its sides and
## foot (ink, dash, gap, inset px), and the lip's light and the mouth's dark under it.
@export var peek_inks: Array[Color] = []
@export var peek_border_px: float = 3.0
@export var peek_turn: float = 7.0
@export var pocket_shadow: Color = Palette.NO_TINT
@export var pocket_shadow_offset: Vector2 = Vector2(3, 5)
@export var stitch_ink: Color = Palette.NO_TINT
@export var stitch_dash: float = 6.0
@export var stitch_gap: float = 4.0
@export var stitch_inset: float = 7.0
@export var lip_light: Color = Palette.NO_TINT
@export var mouth_dark: Color = Palette.NO_TINT
## r4: the pocket card's thickness (its edge's side, px) and the tab stickers' pictogram (share of a tab's height,
## and how far up from its centre it sits as a share).
@export var pocket_thick_px: float = 3.0
@export var peek_art_share: float = 0.5
@export var peek_art_up: float = 0.17

@export_group("Peel")
## The pick: the sticker lifts and its corner folds back (VinylSticker's fold / lift at `peel_fold` / `peel_lift`,
## Motion `peel_motion`), then flies along a curve into the pocket (Motion `fly_motion`); the pocket pulses
## (`land_motion`). `tether_bend`: the flight curve's bend as a share of the run (A-219.1: nothing is drawn along it;
## the name is kept, b_reward_screen reads it).
@export var peel_fold: float = 0.34
@export var peel_lift: float = 1.0
@export var peel_motion: StringName = &"loot_peel"
@export var fly_motion: StringName = &"bits_flight"
## The page waits for that flight after every fight: there it runs so much faster than its two motions say.
@export var pick_pace: float = 3.0
@export var land_motion: StringName = &"flight_land_pulse"
@export var tether_bend: float = 0.18

@export_group("Implant chip")
## The implant on its tab / page: the die (MainframeArt firmware die part, lit when selected), its px, the rarity tag
## (px, tilt), and the pencil ring left where a lifted chip sat.
@export var chip_part: String = "chip_power_cell"
@export var chip_px: float = 62.0
@export var chip_tag_px: int = 10
@export var chip_tag_tilt: float = 8.0
## The soft paper shadow under a chip (NotebookChip.paint).
@export var chip_shadow: Color = Palette.NO_TINT

@export_group("Hand page")
## r5 (fight A4, alt_A4.png): the fight's half page: the notebook's drop shadow on the desk (ink, reach px, passes),
## the cool room light falling off down the page (its ink, the strength at the page's foot), the ink's tilts
## (degrees: the heading and count, the pile counters), and the flip's paper back (its ink, the shade at the fold,
## the curl's reach px), the shadow the fold lays on the new page and the lifted flap's shadow (offset px, alpha).
@export var hand_shadow: Color = Palette.NO_TINT
@export var hand_shadow_px: float = 16.0
@export var hand_shadow_passes: int = 6
@export var hand_light: Color = Palette.NO_TINT
@export var hand_light_k: float = 0.3
@export var hand_ink_tilt: float = -1.0
@export var hand_piles_tilt: float = 1.0
@export var flip_back: Color = Palette.NO_TINT
@export var flip_fold_shade: float = 0.74
@export var flip_curl_px: float = 220.0
@export var flip_fold_shadow_a: float = 0.16
@export var flip_flap_shadow_offset: Vector2 = Vector2(-9, 12)
@export var flip_flap_shadow_a: float = 0.22

@export_group("Over-cap token")
## r3: a held segment over the cap, as a small die-cut amber token: its fill, the white border px, the corner radius,
## the keyline, and the segment wedge marked on it.
@export var token_fill: Color = Palette.NO_TINT
@export var token_border_px: float = 2.5
@export var token_corner_r: float = 4.0
@export var token_keyline: Color = Palette.NO_TINT
@export var token_mark: Color = Palette.NO_TINT

@export_group("Index card")
## r4: SC5g's next-page index card as taped paper on the book: its stock, the red head rule and the blue rules (the
## first's y, the pitch), the dog-ear at its foot corner (px), its soft shadow (ink, offset, blur, passes), and the
## tape (its ink, the torn ends' teeth px).
@export var card_paper: Color = Palette.NO_TINT
@export var card_rule_red: Color = Palette.NO_TINT
@export var card_rule_blue: Color = Palette.NO_TINT
@export var card_rule_first: float = 70.0
@export var card_rule_pitch: float = 18.0
@export var dog_ear_px: float = 18.0
@export var card_shadow: Color = Palette.NO_TINT
@export var card_shadow_offset: Vector2 = Vector2(4, 7)
@export var card_shadow_blur: float = 9.0
@export var card_shadow_passes: int = 5
@export var tape_ink: Color = Palette.NO_TINT
@export var tape_teeth_px: float = 3.0
@export_group("Dog-ear tab")
## PTH1: a page corner's dog-ear tab (DogEarTab: Slap Stack, Deleted #, back): the fold's side at rest and when the mouse is on
## it (it opens a little: anticipation), the flap's shade (a share darker than the paper), the written word's gap from the
## fold (px) and the sheet's sticker rows (StickerSheet: the sticker's box, the gap round it, the rules text's tilt).
@export var tab_fold_rest: float = 16.0
@export var tab_fold_hot: float = 28.0
@export var tab_flap_shade: float = 0.14
@export var tab_word_gap: float = 8.0
@export var sheet_sticker_box: Vector2 = Vector2(104, 76)
@export var sheet_cell_gap: float = 10.0

@export_group("Closed notebook")
## PTN1 CY8: the closed composition notebook (ClosedNotebook): its size, tilt on the desk, the lift under the mouse, the shadow's
## offset, the marbled cover's dark base and tint, the cloth spine's width and colour, the label's share of the cover and the
## title's type step.
@export var closed_size: Vector2 = Vector2(92, 112)
@export var closed_tilt_deg: float = 3.0
@export var closed_lift_px: float = 4.0
@export var closed_shadow_offset: Vector2 = Vector2(4, 5)
@export var closed_cover: Color = Palette.NO_TINT
@export var closed_cover_tint: Color = Palette.NO_TINT
@export var closed_spine: Color = Palette.NO_TINT
@export var closed_spine_w: float = 14.0
@export var closed_label_share: Vector2 = Vector2(0.92, 0.5)
@export var closed_word_step: int = 20

@export_group("Sticker cover")
## PNA1 NB1 / NB2: the sticker-bombed cover (NotebookCoverArt): the marble's share under the bombing, the neon inks (pink, cyan,
## lime, violet), a scrawl's height as a share of the cover's, the stickers' size as a multiple of that, the scrawl cells per
## 100 px of cover (columns, rows), the share of cells that hold a die-cut sticker, the drip share, the label's glow (colour,
## reach px), its corner radius, its share of the cover when the bombing is on, the cover height (px) under which the typed
## lines are left off, their type step, and the cover edge's wear.
@export var cover_marble_k: float = 0.12
@export var cover_inks: Array[Color] = [Palette.CELL_PINK, Palette.NET_CYAN, Palette.CELL_ACID, Palette.NEON_VIOLET]
@export var cover_scrawl_share: float = 0.05
@export var cover_sticker_k: float = 1.7
@export var cover_cell_cols: float = 1.0
@export var cover_cell_rows: float = 1.0
@export var cover_sticker_share: float = 0.4
@export var cover_drip_share: float = 0.5
@export var cover_glow: Color = Palette.NET_CYAN
@export var cover_glow_px: float = 9.0
@export var cover_label_radius: float = 9.0
@export var cover_label_share: Vector2 = Vector2(0.78, 0.3)
@export var cover_lines_min_h: float = 150.0
@export var cover_line_step: int = 13
@export var cover_edge_wear: float = 0.35
## The label glow's outer colour and the cover's outer corner radius (px).
@export var cover_glow_b: Color = Palette.CELL_PINK
@export var cover_corner: float = 12.0
## ART-PASS SLOTS (PNA1; empty = the built-in look): the graffiti font used for every notebook title and name, a texture laid over
## the cover body in place of the generated sticker-bomb, a texture for an implant chip's die, a texture for a photo's frame.
@export var graffiti_font_path: String = ""
@export var cover_art_path: String = ""
@export var chip_art_path: String = ""
@export var photo_frame_path: String = ""

@export_group("Notebook pieces")
## PNA1 NB3-NB6: the pieces taped and stuck on a book's pages (NotebookPieces): the post-its' pastels, the highlighter swipes, the
## photo's white frame and the strip of tape over it (colour, size as shares of the photo's width), the pen's size on a page,
## a post-it's text size and tilt (degrees), the graffiti name's share of the photo's width, the circuit's trace width and the
## taken-talent highlighter's width (px).
@export var post_inks: Array[Color] = [Palette.NOTE_YELLOW, Palette.CELL_PINK.lightened(0.55), Palette.CELL_ACID.lightened(0.45), Palette.NET_CYAN.lightened(0.5)]
@export var highlight_inks: Array[Color] = [Color(Palette.CELL_ACID, 0.55), Color(Palette.CELL_PINK, 0.5), Color(Palette.NET_CYAN, 0.5)]
@export var photo_frame: Color = Palette.PAPER
@export var photo_tape: Color = Palette.NOTE_TAPE
@export var photo_tape_size: Vector2 = Vector2(0.42, 0.11)
@export var photo_tilt_deg: float = 2.2
@export var photo_pad: float = 0.07
@export var note_px: int = 15
@export var post_it_tilt_deg: float = 2.2
@export var trace_px: float = 2.6
@export var trace_glow_px: float = 7.0
## The pencil in the empty places of a talent wheel: how dark a stencil and a word are, the letters, and in the kit's px how much room the
## middle and a large place give, what share of it one of several takes there, how far out the choice mark stands.
@export_range(0.0, 1.0) var pencil := 0.3
@export_range(0.0, 1.0) var pencil_word := 0.5
@export var pencil_px := 20
@export var pencil_middle := 96.0
@export var pencil_large := 88.0
@export_range(0.0, 1.0) var pencil_share_middle := 0.44
@export_range(0.0, 1.0) var pencil_share_large := 0.62
@export var pencil_mark_out := 50.0
## The same on a wheel in small: how dark the stencils, how hard the pen, how large the choice mark, and what a free place and the next one lie on.
@export_range(0.0, 1.0) var pencil_small := 0.75
@export var pencil_small_press := 2.6
@export var pencil_small_grow := 1.35
@export var pencil_small_mark := 0.8
@export var highlight_free: Color
@export var highlight_next: Color

## The ticket of a place we took (TakenTicket): its size, the room between two, its letters, how askew they lie; the paper and the stub.
@export var ticket := Vector2(214, 50)
@export var ticket_gap := Vector2(14, 12)
@export var ticket_px := 18
@export var ticket_small := 15
@export var ticket_more := 22
@export var ticket_tilts: Array[float] = [-1.6, 1.2, -0.7, 1.9, -2.1, 0.6]
@export var ticket_paper: Color
@export var ticket_stub: Color

static var _shared: NotebookLook = null


## The shared look (loaded once).
static func shared() -> NotebookLook:
	if _shared == null:
		_shared = load(PATH) as NotebookLook
	return _shared


## The ink of stamp word `word` (its key, e.g. "BANKED"): the look's named ink (`stamp_inks`), the pen when it names
## none (CO2 batch 1: red is reserved, so an unnamed stamp is never red).
func stamp_ink(word: String) -> Color:
	match String(stamp_inks.get(word, "ink")):
		"green":
			return green_pen
		"turf":
			return turf_paper_ink
		"red":
			return red_pen
	return pen


## The rarity ink of `rarity` ("common" / "uncommon" / "rare"; the common ink when unknown).
func rarity_ink(rarity: String) -> Color:
	return rarity_inks.get(rarity.to_lower(), rarity_inks.get("common", grey_pen))
