class_name BOpsLook
extends Resource
## OP1: the look numbers and colors of the operative pick screen (art's A4: die-cut operative cards, the tray, START).
## View-side only: read-only content at `content/config/b_ops_look.tres`; a view never writes it.

const PATH := "res://content/config/b_ops_look.tres"
static var _shared: BOpsLook = null

## The night laid over the screen behind the cards.
@export var backdrop_dim: Color = Palette.CLEAR
## OP2: the blurred, vignetted safehouse plate behind the cards (assets/b_ops/op_pick_bg.jpg, art's A4).
@export var backdrop_texture: Texture2D = null
## Card size, the gap between cards, the portrait's height and the card's corner radius.
@export var card_size: Vector2 = Vector2(276, 436)
@export var card_gap: int = 14
@export var bust_height: float = 168.0
@export var card_radius: int = 18
@export var edge_px: float = 3.0
## OP2: how far the card body takes its role (class) color (0 = ink, 1 = the class color).
@export_range(0.0, 1.0) var body_tint: float = 0.3
## Card colors: the die-cut edge, the ink body, the footer strip.
@export var edge: Color = Palette.CLEAR
@export var body: Color = Palette.CLEAR
@export var footer: Color = Palette.CLEAR
## Picked: the frame, its glow, the lift (scale) and the tilt (degrees).
@export var picked_edge: Color = Palette.CLEAR
@export var picked_glow_px: int = 14
@export var picked_scale: float = 1.04
@export var picked_tilt_deg: float = -0.8
## The CREW n tab and the PICKED mark: size.
@export var tab_size: Vector2 = Vector2(78, 26)
@export var tab_cut: float = 8.0
@export var picked_mark_px: int = 13
## The class badge on the card's corner.
@export var badge_px: float = 52.0
## Chips: the class chip's ink and the perk chips' outline width and corner.
@export var chip_ink: Color = Palette.CLEAR
@export var chip_outline_px: float = 2.0
@export var chip_corner: int = 4
## Weapon plate.
@export var weapon_fill: Color = Palette.CLEAR
@export var weapon_ink: Color = Palette.CLEAR
## Payload stickers: diameter and the icon's share of it.
@export var sticker_px: float = 54.0
@export var sticker_icon_share: float = 0.62
@export var sticker_ring_px: float = 2.0
@export var tray_sticker_px: float = 30.0
## PICK / DROP buttons: idle (dim yellow), hovered (bright lime), the DROP (grey) and their text.
@export var pick_idle_fill: Color = Palette.CLEAR
@export var pick_idle_edge: Color = Palette.CLEAR
@export var pick_idle_ink: Color = Palette.CLEAR
@export var pick_hot_fill: Color = Palette.CLEAR
@export var pick_hot_ink: Color = Palette.CLEAR
@export var drop_fill: Color = Palette.CLEAR
@export var drop_edge: Color = Palette.CLEAR
@export var button_size: Vector2 = Vector2(150, 34)
## START: armed (lime) and locked (glass).
@export var start_size: Vector2 = Vector2(300, 44)
@export var start_locked_fill: Color = Palette.CLEAR
@export var start_locked_ink: Color = Palette.CLEAR
## The tray and its pick slots.
@export var tray_fill: Color = Palette.CLEAR
@export var tray_edge: Color = Palette.CLEAR
@export var slot_px: float = 44.0

@export_group("Start in the notebook")
## Left page: the head, the rows of people (photo, class, the pictures of both jobs); the picked one's class lies on the marker and a
## ring is round them.
@export var start_head := Vector2(24, 18)
@export var start_head_px := 26
@export var start_top := 66.0
@export var start_row := 190.0
@export var start_photo := 116.0
@export var start_photo_at := Vector2(20, 8)
@export var start_tilts: Array[float] = [-1.8, 1.4, -0.8, 2.2]
@export var start_class_at := Vector2(156, 2)
@export var start_class_px := 22
## The ring round the picked one's photo and name, its pen and how long it is drawn; the sign that the others can be picked.
@export var start_ring := Rect2(6, 0, 142, 178)
@export var start_ring_px := 4.0
@export var start_ring_s := 0.35
@export var start_mark_at := Vector2(134, 18)
@export var start_mark := 1.1
@export var start_jobs := Rect2(156, 38, 158, 112)
@export var start_job_px := 17
@export var start_jobs_gap := 12.0
@export var start_photo_over := 1.05
## Right page: the large photo, class and implant beside it, the cards, START.
@export var start_big := 270.0
@export var start_big_at := Vector2(24, 26)
@export var start_words_at := Vector2(322, 40)
@export var start_chip := 88.0
## How tall the post-it of the implant is, in chips.
@export var start_note := 2.3
@export var start_chip_at := Vector2(316, 82)
@export var start_brings_at := Vector2(56, 412)
@export var start_cards_at := Vector2(34, 450)
@export var start_card := Vector2(88, 100)
@export var start_go := Rect2(318, 566, 170, 66)
@export var start_go_px := 38.0
@export var start_note_px := 20


## The shared look (loaded once).
static func shared() -> BOpsLook:
	if _shared == null:
		_shared = load(PATH) as BOpsLook
	return _shared
