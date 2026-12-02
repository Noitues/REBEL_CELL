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
## PTC1 CY2: the runner's deck sheet over the map: its width, its margin to the bars (px), and the scrim's alpha behind it.
const STACK_W := 700.0
const STACK_MARGIN := 12.0
const STACK_SCRIM_A := 0.7
const MARGIN := 14.0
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
static func panel(edge_col: Color = Color()) -> GlassPanel:
	return BHqLook.glass(edge_col if edge_col.a > 0.0 else edge(), GLASS, UiTheme.SP_S)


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
	var sb: GlassPanel = GlassPanel.new(GLASS.lerp(col, 0.14), col, false, false)
	sb.set_content_margin(SIDE_LEFT, UiTheme.SP_S)
	sb.set_content_margin(SIDE_RIGHT, UiTheme.SP_S)
	sb.set_content_margin(SIDE_TOP, 1.0)
	sb.set_content_margin(SIDE_BOTTOM, 1.0)
	p.add_theme_stylebox_override("panel", sb)
	p.add_child(BHqLook.text(word, Palette.display(), UiTheme.font_px(UiTheme.BODY), col))
	return p


## Critic r1 city / C3 beacons (BMapBeacon, on the site marker kit): the ground ring's share of the kit ring and its
## squash on the iso ground, the line width's share of the kit's, the ink backing's extra width, the hover's growth; the
## open ring's outer pulse (gap, alpha), its core dot; the locked ring's alpha; the Corp HQ's outer ring (share of the
## inner); the claimed / HQ hex plate's lip (px, how much darker); the beams (base height, per tier, the short beam of
## claimed and HQ, widths, the foot alpha, the white core's width and alpha); our HQ's heart; the chip (text size, pad,
## gap under the ring, the pips' gap); the pick box's pad and its lift over the ground; the ellipse's points.
const BEACON_RING_K := 0.9
const BEACON_SQUASH := 0.45
const BEACON_LINE_K := 0.5
const BEACON_BACK_W := 2.0
const BEACON_HOT_K := 1.25
const BEACON_PULSE_GAP := 7.0
const BEACON_PULSE_ALPHA := 0.45
const BEACON_CORE_R := 3.5
const BEACON_LOCKED_ALPHA := 0.6
const BEACON_CORP_OUTER := 1.6
const BEACON_HEX_LIP := 4.0
const BEACON_LIP_DARK := 0.45
const BEACON_BEAM_BASE := 40.0
const BEACON_BEAM_PER_TIER := 34.0
const BEACON_SHORT_BEAM := 22.0
const BEACON_BEAM_W := 9.0
const BEACON_BEAM_W_SHORT := 14.0
const BEACON_BEAM_ALPHA := 0.75
const BEACON_CORE_W := 2.5
const BEACON_CORE_ALPHA := 0.8
const BEACON_HEART_R := 9.0
const BEACON_CHIP_PX := UiTheme.CAPTION
const BEACON_CHIP_PAD := Vector2(5.0, 1.0)
const BEACON_CHIP_GAP := 4.0
const BEACON_PIP_GAP := 5.0
const BEACON_PICK_PAD := 6.0
const BEACON_PICK_LIFT := 30.0
const BEACON_ARC_POINTS := 32
## The camera keeps this much room (px) above the sites (the beams) and below them (the chips) inside the frame.
const BEACON_TOP_ROOM := 48.0
const BEACON_FOOT_ROOM := 26.0
## The hovered lot's wash alpha, its edge width and how far the wash grows past the lot (px).
const HOVER_WASH_ALPHA := 0.32
const HOVER_EDGE_W := 2.5
const HOVER_WASH_GROW := 6.0
## The off-graph grade (shaders/city/city_map_grade.gdshader): the lit radius round each site and its falloff (px), the
## value and saturation off the graph, the cool wash (Palette token) and its share, the local light's lift; at most
## GRADE_SPOTS blobs (the shader's array).
const GRADE_R := 70.0
const GRADE_SOFT := 90.0
const GRADE_OFF_VALUE := 1.0
## PTC1 CY1: the map's exposure before the grade (1.0 = untouched): the city read "way too dark".
const GRADE_EXPOSURE := 4.35
## PTC1 CY1: the gamma before the grade (below 1.0 lifts the darks).
const GRADE_GAMMA := 0.75
## PTN2 CY6: the contrast round mid grey after the lift (1.0 = none) and the picture's softening (px, 0 = raw): lit, not hazed, no grain.
const GRADE_CONTRAST := 0.925
const GRADE_SOFTEN_PX := 1.15
## CY9: the unsharp mask on the picture (0 = none) and the black point after the grade (share of the range, 0 = none).
const GRADE_SHARPEN_K := 0.4
const GRADE_BLACK_PT := 0.025
const GRADE_OFF_SAT := 0.6
const GRADE_WASH := Palette.NET_BG_INNER
const GRADE_WASH_K := 0.15
const GRADE_ON_LIFT := 0.1
const GRADE_SPOTS := 64
## The grade's shader (the city picture's material).
const GRADE_SHADER := preload("res://shaders/city/city_map_grade.gdshader")

## Critic r1 C3 links and outlines (CityMapMarks, the map's 3D light): ours lime and solid, open orange and solid, locked
## dim and dashed; the outlines in the beacons' state inks.
static func mark_inks() -> Dictionary:
	return {"claimed": CLAIMED, "open": OPEN, "taken": Palette.HARM, "locked": LOCKED, "home": HOME,
		"link_ours": CLAIMED, "link_open": OPEN, "link_locked": LOCKED}

## Critic r1 C3: the kind pictogram over a lit beacon (the kit's glyph atlas, GlyphIcon): the site kind -> its glyph, the
## Corp HQ's stamp; the box (px) and its lift over the ground point (px).
const GLYPH_OF := {"TURRET": &"fw_tracer", "RELAY": &"fw_shunt", "NODE": &"hub_hive_core", "SPAWNER": &"hub_swarm_core",
	"CACHE": &"fw_skimmer", "FIREWALL": &"slice_defrag"}
const GLYPH_CORP := &"hub_compliance_lock"
const BEACON_GLYPH_PX := 18.0
const BEACON_GLYPH_LIFT := 30.0
