class_name KraftTagLook
extends Resource
## The kraft price tag's look (`KraftTag`; STYLE_GUIDE 4A: shop items hang on the pegboard with kraft price tags, a
## card's tag hangs from its foot; ART_BIBLE "pegboard with kraft price tags"). A shipping tag cut from kraft stock:
## the hole end's two corners clipped, a punched hole with its paler reinforcing ring, a string from the hole up to
## where it is tied, the price stamped (or hand lettered) in kraft ink. Sizes in px at 1280x720 and text scale 1.0.
## Read-only content (`content/config/kraft_tag_look.tres`): a view never writes it.

const PATH := "res://content/config/kraft_tag_look.tres"

## The price's face: the rubber stamp (corp paper type, bold) or the hand (ballpoint).
enum Face { STAMP, HAND }

@export_group("Stock")
## The tag's padding round the price (left / right, top / bottom) and the room the hole end takes (left).
@export var pad: Vector2 = Vector2(9, 5)
@export var hole_room: float = 20.0
## The clipped corners at the hole end (px along each edge).
@export var corner_cut: float = 9.0
## Fibres: one per this many px² of stock, their length range (px) and alpha range; blotches per fibre count.
@export var fibre_area: float = 130.0
@export var fibre_len: Vector2 = Vector2(3, 9)
@export var fibre_alpha: Vector2 = Vector2(0.12, 0.3)
@export var blotch_share: int = 6
@export var blotch_r: Vector2 = Vector2(3, 8)
@export var blotch_alpha: float = 0.08
## The cut edge: a darker line round the stock and its soft drop shadow (offset, alpha).
@export var edge_px: float = 1.0
@export var edge_alpha: float = 0.6
@export var shadow_offset: Vector2 = Vector2(2, 3)
@export var shadow_alpha: float = 0.35

@export_group("Hole and string")
## The punched hole's radius and the reinforcing ring's width (px); the ring is the stock lightened by `ring_lighten`.
@export var hole_r: float = 3.5
@export var ring_w: float = 3.0
@export var ring_lighten: float = 0.28
## The hole shows the board behind it: kraft ink at this alpha.
@export var hole_alpha: float = 0.85
## The string: its length above the tag (px), width and colour (waxed cotton).
@export var string_len: float = 16.0
@export var string_w: float = 1.5
@export var string_color: Color = Palette.PAPER

@export_group("Price")
@export var face: Face = Face.STAMP
@export var price_px: int = 16
## The stamp's ink: kraft ink at this alpha (a stamp never reads solid black), and its letter spacing (px).
@export var ink_alpha: float = 0.9
@export var letter_spacing: float = 1.0

@export_group("Hang")
## The tag's tilt as it hangs (degrees; the caller's seed picks a sign and a share of it).
@export var tilt_deg: float = 4.0
## The drawn object's largest growth with the text size (STYLE 5.6: x1.3); the price keeps growing (it is words).
@export var scale_max: float = 1.3

@export_group("States")
## Out of reach (the Cell can't pay): the whole tag at this alpha. Sold: the stamp word in the price's place, its box
## line and its turn.
@export var short_alpha: float = 0.45
## The word of a tag that is a button, out of reach.
@export var short_word_alpha: float = 0.66
@export var sold_word: String = "SOLD"
@export var sold_box_px: float = 2.0
@export var sold_turn_deg: float = -5.0
## PTC1 RW13: the price is circled grease pen, not stamped: the loop is at least this share of the price line's height round, and this many px past the number's half width.
@export var pen_loop_k: float = 0.75
@export var pen_loop_pad: float = 8.0

static var _shared: KraftTagLook = null


## The shared look (loaded once; read-only).
static func shared() -> KraftTagLook:
	if _shared == null:
		_shared = load(PATH) as KraftTagLook
	if _shared == null:
		_shared = KraftTagLook.new()
	return _shared


## The price's font for `face`.
func font() -> Font:
	return Palette.paper_bold() if face == Face.STAMP else Palette.hand()
