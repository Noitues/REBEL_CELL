class_name CardIconLook
extends Resource
## Card pictograms (art/card-icons): one 256 px white pictogram per Campaign B card on the card face, the B-107 reward
## plates' card art (a bold white pictogram with a soft dark drop on the kind-colour band). View-side only, like
## DefaceLook: read-only content at `content/config/card_icon_look.tres`; a view never writes it. The card -> icon map
## lives here, not in the generated card .tres files (no schema change). A card with no icon (or a missing file) keeps
## its kind's die-cut silhouette (DefaceLook.kind_shape), so new content still draws.

const PATH := "res://content/config/card_icon_look.tres"

static var _shared: CardIconLook = null

## Folder of the icon PNGs (`assets/cards/icons/`, manifest.json there names the generator).
@export var icon_dir: String = "res://assets/cards/icons/"
## Card proto id (BCardData.proto_id, the TakeoverContent key) -> icon file name in `icon_dir` without ".png".
@export var icons: Dictionary = {}

@export_group("Ink")
## The pictogram's fill, its drop's ink and the drop's alpha.
@export var fill: Color = Palette.NO_TINT
@export var drop_ink: Color = Palette.NO_TINT
@export var drop_alpha: float = 0.5
## The drop's offset (share of the icon box; the plate: 4 px right, 6 px down at a 100 px glyph).
@export var drop_offset: Vector2 = Vector2(0.04, 0.06)
## The dark keyline round the pictogram (share of the icon box; 0 = none), drawn this many times round the centre.
@export var keyline_share: float = 0.0
@export var keyline_steps: int = 12

@export_group("Card face")
## Reward card art field: the icon box is min(field width x `face_share.x`, field height x `face_share.y`)
## (the plate's net_card: 0.5 and 0.74).
@export var face_share: Vector2 = Vector2(0.5, 0.74)
## Critic reward r1: a card name too long for its title row shrinks to fit, never under this many px.
@export var name_min_px: int = 11

@export_group("Fight hand")
## The program sticker's pictogram: its box (share of the sticker body's height) and its centre (share of the body,
## from the body's centre; the name and plate keep their place under it).
@export var hand_share: float = 0.46
@export var hand_at: Vector2 = Vector2(0.0, -0.5)
## The keyline round the hand pictogram (share of its box): it sits on the sticker's die-cut edge.
@export var hand_keyline_share: float = 0.07


## The shipped look, loaded on first use.
static func shared() -> CardIconLook:
	if _shared == null:
		_shared = load(PATH) as CardIconLook
	return _shared


## The icon file name of card `proto` ("" when it has none).
func icon_of(proto: String) -> String:
	return String(icons.get(proto, ""))


## The icon box of a card art field of size `field` (px).
func face_box(field: Vector2) -> float:
	return minf(field.x * face_share.x, field.y * face_share.y)
