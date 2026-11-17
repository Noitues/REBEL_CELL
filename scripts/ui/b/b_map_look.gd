class_name BMapLook
extends RefCounted
## SC4d (art's city look C3 "Beacon city", D:/rc_tmp/critic/alts/city/alt_C3.png): the HUD tokens and plain-shape painters
## of the campaign map screen in one place art can replace: the top Heat rail, the hover card, the bottom dock and the
## JACK IN key. Colors come from Palette / BHqLook; sizes are px at text 1.0 in the 1280 x 720 frame (the plate at
## 1920 x 1080 scaled 2/3). View only.

## The top bar's height, the dock's height, the gap between the dock and the map, the screen margin.
const TOP_H := 56.0
const DOCK_H := 124.0
const DOCK_GAP := 8.0
const MARGIN := 14.0
## The JACK IN key: width and the room it takes right of the dock.
const JACK_W := 190.0
## The crew card (dock): size, the portrait's edge.
const CARD := Vector2(104.0, 96.0)
const BUST := 48.0
## The tabs column of the dock: width.
const TABS_W := 150.0
## The hover card: width, its distance from the site's box, the edge.
const HOVER_W := 330.0
const HOVER_OFFSET := Vector2(24.0, -12.0)
const EDGE_PX := 2.0
## The Heat rail: left edge of the numeral, the rail's span (share of the width), the diamond's half size, the marks' tick.
const RAIL_X := 120.0
const RAIL_RIGHT_W := 330.0
const DIAMOND := 6.0
const RAIL_Y := 24.0
const RAIL_W := 3.0
## The safehouse panel (restation, the three shop moves): width.
const SAFE_W := 250.0
## The raid order panel and its banner: widths.
const ORDER_W := 300.0
const BANNER_H := 34.0
## The dock's glass and the disabled alpha.
const GLASS := Color(Palette.NET_BG_INNER, 0.94)
const DISABLED_ALPHA := 0.5
const SELECT := Palette.CELL_ACID
const OPEN := Palette.ROUTE_ELITE
const CLAIMED := Palette.CELL_ACID
const LOCKED := Palette.TEXT_LO
const HOME := Palette.CELL_PINK


## The chrome cyan of the panel edges.
static func edge() -> Color:
	return BHqLook.cyan()


## A glass panel style: navy fill, `edge_col` edge.
static func panel(edge_col: Color = Color(), border: float = EDGE_PX) -> StyleBoxFlat:
	var sb: StyleBoxFlat = BHqLook.box(GLASS, edge_col if edge_col.a > 0.0 else edge(), border, 4)
	sb.set_content_margin_all(UiTheme.SP_S)
	return sb


## The color of the state word's chips (open / claimed / taken / locked).
static func state_color(st: String) -> Color:
	match st:
		"open":
			return OPEN
		"claimed":
			return CLAIMED
		"taken":
			return Palette.HARM
	return LOCKED


## A chip: `word` in a small outlined box of `col`.
static func chip(word: String, col: Color) -> Control:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb: StyleBoxFlat = BHqLook.box(Color(col, 0.14), col, 1.5, 3)
	sb.content_margin_left = UiTheme.SP_S
	sb.content_margin_right = UiTheme.SP_S
	sb.content_margin_top = 1.0
	sb.content_margin_bottom = 1.0
	p.add_theme_stylebox_override("panel", sb)
	p.add_child(BHqLook.text(word, Palette.display(), UiTheme.font_px(UiTheme.BODY), col))
	return p
