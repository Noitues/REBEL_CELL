class_name BStreetLook
extends RefCounted
## SC5a (art's netrun street look B4, D:/rc_tmp/critic/alts/netrun_street/alt_B4.png): the HUD tokens of the netrun street
## screen in one place art can replace: the route-state colors (walked / next / hovered / ahead / cut off, one named field
## each, to be pointed at lane A's overlay marks), the column's share of the width and the glass. Sizes are px at text 1.0
## in the 1280 x 720 frame (the plate at 1920 x 1080 scaled 2/3). View only.

## The route states, one color each: art's NetrunStreetInk tokens (the street's own marks use the same), aliased here so the
## route key and the minimap read only these names.
const ROUTE_WALKED := NetrunStreetInk.WALKED
const ROUTE_NEXT := NetrunStreetInk.NEXT
const ROUTE_HOVERED := NetrunStreetInk.HOVERED
const ROUTE_AHEAD := NetrunStreetInk.AHEAD
const ROUTE_CUT_OFF := NetrunStreetInk.CUT
## The cut-off swatch: hatch color, hatch alpha (also the dimmed alpha of a cut-off mark) and fill.
const CUT_HATCH := NetrunStreetInk.CUT_HATCH
const CUT_OFF_ALPHA := NetrunStreetInk.CUT_HATCH_ALPHA
const CUT_FILL := NetrunStreetInk.CUT_FILL

## The right column's share of the view width (the hover card), its margin and the gap between panels.
const COLUMN_FRAC := 0.26
const MARGIN := 14.0
const GAP := 8.0
## The header strip's height (px); the controls' height; the minimap's size.
const HEADER_H := 62.0
const CONTROLS_H := 64.0
const MINI := Vector2(240.0, 84.0)
## The inset room picture's height on the card (px).
const PICTURE_H := 72.0
## The run health bar: size (px) and the share of the cells drawn.
const BAR := Vector2(150.0, 12.0)
## The glass of every panel and the thin rule color.
const GLASS := Color(Palette.NET_BG_INNER, 1.0)
const RULE_A := 0.5
## The padding inside a framed panel and at the sides of a key (px).
const PANEL_PAD := 10.0
const KEY_PAD := 14.0
const EDGE_PX := 2.0
## E5 (red reserved): the final target line's tint (the target's cool cyan) and its Heat (heat orange).
const FINAL := NetrunStreetInk.TARGET_E
const HEAT := Palette.HEAT_FLAGGED
## E5: the state legend strip under the street map: swatch size (px) and the strip height.
const LEGEND_SWATCH := Vector2(16.0, 8.0)
const LEGEND_H := 18.0


## The color of ring state `ring` (BStreetStage.Ring: YOU / WALKED lime, NEXT, AHEAD, CUT).
static func ring_color(ring: int) -> Color:
	match ring:
		BStreetStage.Ring.YOU, BStreetStage.Ring.WALKED:
			return ROUTE_WALKED
		BStreetStage.Ring.NEXT:
			return ROUTE_NEXT
		BStreetStage.Ring.AHEAD:
			return ROUTE_AHEAD
	return ROUTE_CUT_OFF


## The width (px) of the right column in a view `vs` px wide.
static func column_w(vs: Vector2) -> float:
	return roundf(vs.x * COLUMN_FRAC)


## A framed glass panel (BStreetFrame: cut corners, header tab, inner glow): navy fill, `edge` edge.
static func panel(edge: Color) -> StyleBox:
	var sb := BStreetFrame.new(GLASS, edge)
	sb.set_content_margin_all(PANEL_PAD)
	return sb


## A framed key: the glass mixed with the accent `edge`, bevelled (a lit top edge, a dark foot), padded at the sides.
static func flat(edge: Color, fill_a: float = 0.14) -> StyleBox:
	# opaque: the edge tint is mixed into the glass, never left see-through (a footprint outline must not show through)
	var sb := BStreetFrame.new(Color(GLASS.lerp(Color(edge, 1.0), fill_a), 1.0), edge, true, false)
	sb.set_content_margin(SIDE_LEFT, KEY_PAD)
	sb.set_content_margin(SIDE_RIGHT, KEY_PAD)
	sb.set_content_margin(SIDE_TOP, UiTheme.SP_XS)
	sb.set_content_margin(SIDE_BOTTOM, UiTheme.SP_XS)
	return sb
