class_name PanelNotebookLook
extends Resource
## Look of the cell's composition notebook, the panels HQ and CREW (docs/storyboards/briefs/notebook.md, plates/notebook_*.jpg). A STAND-IN:
## the real pieces come with the art kit. Every picture, colour, size and place of the book is here and nowhere else: a texture that is set
## takes the place of what NotebookKit draws by itself. Pixels are those of a 1280 x 720 screen.

@export_group("Pictures")
## The marbled cover, tiled; the ruled page (left page, mirrored for the right); a strip of tape; a post-it. Null: drawn.
@export var marble: Texture2D
@export var page: Texture2D
@export var tape_strip: Texture2D
@export var post_it: Texture2D
## The grain of spray paint, tiled, light grey.
@export var spray: Texture2D
## Stencils and stickers by id: /root stickers, talents, implants. One that is missing is drawn or lettered.
@export var root_pictures: Dictionary[StringName, Texture2D] = {}
@export var talent_pictures: Dictionary[StringName, Texture2D] = {}
@export var implant_pictures: Dictionary[StringName, Texture2D] = {}

@export_group("Book")
## The open book, its gutter, and how far the cover shows round the pages.
@export var book := Rect2(76, 60, 1128, 644)
@export var gutter := 14.0
@export var cover_edge := 10.0
## The rules of a page: from one line to the next, the first one, and the red line's distance from the gutter.
@export var rule_step := 27.0
@export var rule_first := 45.0
@export var margin_line := 34.0
@export var gutter_shade := 34.0
@export var marble_scale := 0.5

@export_group("Colours")
@export var paper := Palette.PAPER
@export var line := Palette.PAPER_INK_SOFT
@export var margin := Palette.HARM
@export var pen := Palette.END_BALLPOINT
## Words to read, in type.
@export var ink := Palette.INK
@export var pen_red := Palette.HARM_INK
@export var highlighter := Palette.CELL_ACID
@export var post_its: Array[Color] = [Palette.NOTE_YELLOW, Palette.STICKER_PINK, Palette.CELL_ACID, Palette.NOTE_PAPER]
## A card without its picture yet: the space for it stands in one of these.
@export var card_tones: Array[Color] = [Palette.STICKER_PINK]
@export var tape := Palette.NOTE_TAPE
@export var chip := Palette.GAIN
@export var stencil := Palette.TOON_INK
@export var printed := Palette.PAPER
## Spray colours of the talents' families, and of the /root stickers.
@export var families: Dictionary[StringName, Color] = {}
@export var root_tones: Dictionary[StringName, Color] = {}

## The spray halo behind a sticker, by its rarity (docs/CURRENT.md); a common one has none. Its reach against the sticker's half size.
@export var halos: Dictionary[StringName, Color] = {}
@export var halo_reach := 1.32

@export_group("Families of the talents")
## Talent id -> attack, defend, heal or status. From the art session's table (plate notebook_talent_wheel.jpg) ...
@export var family_of: Dictionary[StringName, StringName] = {}
## ... and PROPOSED here for those the table does not have.
@export var family_proposed: Dictionary[StringName, StringName] = {}

@export_group("Opening, turning, shutting")
## Where the shut book comes from, against its place on the right half; how much larger and how far turned (degrees) it is there.
@export var throw_from := Vector2(240, 520)
@export var throw_loom := 0.24
@export var throw_turn := 16.0
## Shares of the opening: it lands, the knock is over, it lies open (then the index stickers are there). The knock in px.
@export_range(0.0, 1.0) var lands_at := 0.36
@export_range(0.0, 1.0) var knock_by := 0.45
@export_range(0.0, 1.0) var open_by := 0.77
@export var knock := 3.0
## The share of the closing by which it is shut, and from which it fades as it goes.
@export_range(0.0, 1.0) var shut_by := 0.36
@export_range(0.0, 1.0) var fades_from := 0.75
## A page that stands on edge is this much taller, and this dark.
@export var page_lift := 0.07
@export_range(0.0, 1.0) var page_shade := 0.55
## A leaf inside a panel turns in this share of the time from panel to panel.
@export_range(0.0, 1.0) var leaf_share := 0.62
## How large the name under a photo is, as a share of the photo's width: the same as on the map (`CityViewLookData.text_name` on `card_size`).
@export_range(0.0, 0.5) var name_share := 0.17
## Two photos change places in this share of it, when another person is looked at.
@export_range(0.0, 1.0) var swap_share := 0.87


## The family of talent `id` (attack when nobody has said).
func family(id: StringName) -> StringName:
	return family_of.get(id, family_proposed.get(id, &"attack"))


## The spray colour of talent `id`.
func talent_tone(id: StringName) -> Color:
	return families.get(family(id), highlighter)


## The middle of the gutter.
func spine() -> float:
	return book.get_center().x


## The paper of the left or the right page.
func sheet(left: bool) -> Rect2:
	var r := book.grow(-cover_edge)
	var half := (r.size.x - gutter) * 0.5
	return Rect2(r.position if left else Vector2(spine() + gutter * 0.5, r.position.y), Vector2(half, r.size.y))


## A page or the cover, turned about its pivot: 1 lies flat, 0 stands on edge.
func put_on_edge(c: Control, share: float) -> void:
	c.scale = Vector2(maxf(share, 0.01), 1.0 + page_lift * (1.0 - share))
	c.modulate.v = lerpf(page_shade, 1.0, share)
