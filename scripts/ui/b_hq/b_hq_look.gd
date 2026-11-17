class_name BHqLook
extends RefCounted
## SC1 (B-107 plates `hq_recruit` / `hq_weapons` / `hq_talents` / `advance_choice`): the placeholder look tokens of the
## HQ workshop screens and the map's STAY / GO stickers, in one place art can replace. Colors come from Palette; the
## class busts reuse the old pass's bust sets (art's plates draw the old-pass busts too) until art gives the Campaign B
## classes their own. View only.

## Class -> the old-pass bust set its portrait borrows (art question: Campaign B class busts).
const CLASS_BUST: Dictionary = {"GUNNER": &"breaker", "SAPPER": &"wrecker", "HACKER": &"ghost", "FIXER": &"rigger"}
## Class -> its badge / band color on the cards (the plates: Gunner orange, Sapper violet, Hacker blue, Fixer green).
const CLASS_COLOR: Dictionary = {"GUNNER": Palette.ROUTE_ELITE, "SAPPER": Palette.NEON_VIOLET, "HACKER": Palette.THREAT_ROUTE,
	"FIXER": Palette.ROUTE_EVENT}
## The glass the roster and the cards sit on, and the card body.
const GLASS := Color(Palette.NET_BG_INNER, 0.92)
const CARD := Palette.DESK_DARK
const CARD_EDGE := Palette.PAPER
const ACTIVE := Palette.CELL_ACID
const MANILA := Palette.NOTE_PAPER
const MANILA_INK := Palette.INK
## Die-cut edge, the selected ring and the card corner (px at text 1.0).
const EDGE_PX := 3.0
const RING_PX := 4.0
const CORNER_PX := 8
## The dim over the map behind the workshop (alpha of the blur's tint).
const BACKDROP_DIM := 0.72


## The class's band color (a class with no color gets the net cyan).
static func class_color(cls: String) -> Color:
	return CLASS_COLOR.get(cls.to_upper(), PaletteSkins.chrome(Palette.NET_CYAN))


## A portrait of an operative of class `cls` (callsign `cs` picks the bust's variant, never game RNG), filling `size`.
static func bust(cls: String, cs: String, size: Vector2) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = size
	holder.size = size
	holder.clip_contents = true
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := ColorRect.new()
	bg.color = class_color(cls).darkened(0.55)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(bg)
	var set_id: StringName = CLASS_BUST.get(cls.to_upper(), &"")
	if set_id != &"" and PortraitBust.has_class(set_id):
		var tr := TextureRect.new()
		tr.texture = PortraitBust.texture(set_id, PortraitBust.variant_for(set_id, StringName(cs)), PortraitBust.Frame.IDLE)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.set_anchors_preset(Control.PRESET_FULL_RECT)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(tr)
	return holder


## A label in the given face, size and color (the screens' lettering).
static func text(t: String, font: Font, px: int, color: Color, wrap: bool = false) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
	return l


## A flat box style (the cards, the glass, the manila file).
static func box(fill: Color, edge: Color, border: float, corner: int = CORNER_PX) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = edge
	sb.set_border_width_all(int(border))
	sb.set_corner_radius_all(corner)
	return sb


## Stars as text (the raid screens' asterisk stars: one per star).
static func stars(st: int) -> String:
	return "*".repeat(maxi(1, st))


## HQ chrome cyan, re-valued by the active skin.
static func cyan() -> Color:
	return PaletteSkins.chrome(Palette.NET_CYAN)


## HQ hover glass, re-valued by the active skin.
static func bg_hot() -> Color:
	return PaletteSkins.chrome(Palette.TERMINAL_BG_HOT)
