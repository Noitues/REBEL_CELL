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

## The right column's share of the view width (card, final target note, route key), its margin and the gap between panels.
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
const EDGE_PX := 2.0
## The final target note's tint (the street's end, in the threat red).
const FINAL := Palette.HARM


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


## A glass panel style: navy fill, `edge` edge.
static func panel(edge: Color) -> StyleBoxFlat:
	var sb: StyleBoxFlat = BHqLook.box(GLASS, edge, EDGE_PX, 3)
	sb.set_content_margin_all(UiTheme.SP_S)
	return sb


## A flat-glass control style (no physical-button look): faint fill, `edge` edge.
static func flat(edge: Color, fill_a: float = 0.14) -> StyleBoxFlat:
	# opaque: the edge tint is mixed into the glass, never left see-through (a footprint outline must not show through)
	var sb: StyleBoxFlat = BHqLook.box(Color(GLASS.lerp(Color(edge, 1.0), fill_a), 1.0), edge, EDGE_PX, 3)
	sb.set_content_margin_all(UiTheme.SP_S)
	return sb
